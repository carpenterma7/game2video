"""
core_engine.services.agent - Agent 代码生成编排器 / Agent Code Generation Orchestrator

中文：编排 LLM 生成完整的 Godot 项目代码（Content Graph + GDScript 文件）。
     采用"模板优先"策略：在预置场景模板上填充细节，降低生成失败率。
     支持自动修复闭环：传入失败代码与错误日志，LLM 修复后返回。
English: Orchestrates LLM to generate complete Godot project code
         (Content Graph + GDScript files). Uses "template-first" strategy:
         fills details into preset scene templates to reduce failure rate.
         Supports auto-repair loop: passes failed code + error log, LLM repairs.

数据流 / Data flow:
    用户需求 → 构建系统提示词(含RAG+模板+Skill) → LLM 生成 →
    解析 Content Graph + 代码文件 → 模板合并 → 返回 {graph, files, tokens}
"""

import json
import logging
import re
from pathlib import Path
from typing import Any, Callable, Awaitable

from ..core.paths import get_prompts_dir
from ..schemas.content_graph import ContentGraph
from .llm.manager import get_provider
from .llm.provider import Message
from .llm.roles import ROLE_ENGINE_CODE, get_role_provider
from .skill_registry import SkillRegistry, get_skill_registry
from .asset_manager import AssetManager, get_asset_manager
from .template_manager import TemplateManager, get_template_manager

logger = logging.getLogger(__name__)


# ============================================================================
# Agent / 代码生成编排器
# ============================================================================

class Agent:
    """Agent 代码生成编排器 / Agent Code Generation Orchestrator

    中文：组合 LLM + Skill 库 + 资产库 + 模板库，生成可运行的 Godot 项目。
    English: Combines LLM + Skill registry + Asset library + Template library
             to generate runnable Godot projects.

    Usage:
        agent = Agent()
        result = await agent.generate("生成太阳系科普视频", "education/solar_system")
        # result = {content_graph, files, tokens}
        repaired = await agent.repair(result["files"], error_log, result["content_graph"])
    """

    def __init__(
        self,
        llm_provider: Any | None = None,
        skills: SkillRegistry | None = None,
        assets: AssetManager | None = None,
        templates: TemplateManager | None = None,
    ):
        """初始化 / Initialize

        Args:
            llm_provider: LLM Provider（None 用默认 get_provider()）/ LLM provider
            skills: Skill 注册表（None 用全局单例）/ Skill registry
            assets: 资产管理器（None 用全局单例）/ Asset manager
            templates: 模板管理器（None 用全局单例）/ Template manager
        """
        self.llm = llm_provider or get_provider()
        self.skills = skills or get_skill_registry()
        self.assets = assets or get_asset_manager()
        self.templates = templates or get_template_manager()

    # ===== 主入口 / Main Entry =====

    async def generate(
        self,
        prompt: str,
        template_id: str | None = None,
        output_modes: list[str] | None = None,
        code_prompt: str | None = None,
        project_roles: dict[str, str] | None = None,
        asset_refs: dict[str, str | None] | None = None,
        skill_config: dict[str, Any] | None = None,
        log_cb: Callable[[str, str], Awaitable[None]] | None = None,
        story_options: dict[str, Any] | None = None,
    ) -> dict[str, Any]:
        """生成完整项目代码 / Generate complete project code

        中文：根据用户需求，调用 LLM 生成 Content Graph 与 GDScript 代码文件。
             若指定模板，将 AI 内容合并到模板骨架中。
             支持两遍装配：code_prompt 由 Pass 1（故事→提示词）产出，替代原始需求直驱代码 LLM。
             支持多 LLM 角色：project_roles 注入 engine_code 角色的 provider。
             支持故事生成选项：story_options 传递场景数/时长/风格等参数，指导 Content Graph 生成。
        English: Calls LLM to generate Content Graph and GDScript files based on
                 user prompt. If template specified, merges AI content into template skeleton.
                 Supports two-pass assembly: code_prompt from Pass 1 (story→prompt) replaces
                 raw requirement to directly drive the code LLM.
                 Supports multi-LLM roles: project_roles injects engine_code role provider.
                 Supports story options: story_options passes scene count/duration/style to guide Content Graph.

        Args:
            prompt: 用户需求描述（code_prompt 为空时使用）/ User requirement description
            template_id: 场景模板 ID，None 则从零生成 / Scene template ID, None for from-scratch
            output_modes: 输出模式 ["video","game"] / Output modes
            code_prompt: Pass 2 直驱提示词（来自 PromptPipeline.build），None 走原始需求
                         Pass 2 direct prompt (from PromptPipeline.build), None for raw requirement
            project_roles: 项目级 LLM 角色映射，注入 engine_code 角色 provider
                           Project-level LLM role mapping, injects engine_code role provider
            asset_refs: @Name 资产解析表（{Name: asset_id_or_None}），注入用户消息上下文
                        @Name asset ref table, injected into user message context
            skill_config: 项目级技能启用/禁用 {enabled:[...], disabled:[...]}，
                          过滤注入 LLM 的 tools 与 summary / Project skill enable/disable
            log_cb: 日志回调（level, message），将 LLM 交互输出到前端 log shell
                    Log callback for frontend log shell visibility
            story_options: 故事生成选项（场景数/时长/风格等），注入用户消息指导 Content Graph 生成
                           Story generation options (scene count/duration/style), injected into user message

        Returns:
            {
                "content_graph": ContentGraph,   # 故事板 / storyboard
                "files": {res://path: code},     # 代码文件 / code files
                "tokens": {"input": int, "output": int},
                "cost_cny": float,
            }
        """
        if output_modes is None:
            output_modes = ["video", "game"]

        # 角色注入：若提供 project_roles，用 engine_code 角色的 provider 覆盖默认 LLM
        # Role injection: if project_roles provided, override default LLM with engine_code role provider
        llm = self.llm
        if project_roles:
            llm = get_role_provider(ROLE_ENGINE_CODE, project_roles)

        # 解析项目级技能启用/禁用 → enabled_only 名单 / Resolve project skill config → enabled list
        enabled_only = self._resolve_enabled_skills(skill_config)

        # 1. 构建系统提示词 / Build system prompt
        system = self._build_system_prompt(template_id, enabled_only=enabled_only)

        # 2. 检索相关资产，注入用户消息 / Search relevant assets, inject into user message
        # Pass 2 直驱时仍用原始需求检索资产（保持资产相关性）
        # When Pass 2 direct-drive, still use raw requirement for asset search (relevance)
        assets_hint = self.assets.search_hint(prompt, limit=20)

        # 3. 构建用户消息 / Build user message
        # Pass 2 直驱：code_prompt 替代原始需求段；否则用原始需求
        # Pass 2: code_prompt replaces raw requirement; otherwise use raw requirement
        user_parts: list[str] = []
        if code_prompt:
            user_parts.append(f"## 代码生成提示词 / Code Generation Prompt\n{code_prompt}")
        else:
            user_parts.append(f"## 用户需求 / User Requirement\n{prompt}")
        user_parts.append(f"\n## 可用资产 / Available Assets\n{assets_hint}")
        user_parts.append(f"\n## 输出模式 / Output Modes\n{', '.join(output_modes)}")
        # 注入故事生成选项（若提供）/ Inject story options if provided
        # 中文：将场景数/时长/风格等参数传递给 LLM，指导 Content Graph 的场景数与时长分配
        # English: Pass scene count/duration/style to LLM to guide Content Graph scene count & duration
        if story_options:
            opts_lines: list[str] = []
            scene_count = story_options.get("scene_count")
            total_duration = story_options.get("total_duration")
            style = story_options.get("style", "")
            tone = story_options.get("tone", "")
            perspective = story_options.get("perspective", "")
            if scene_count:
                opts_lines.append(f"- 场景数量 / Scene count: {scene_count}")
            if total_duration:
                opts_lines.append(f"- 目标总时长 / Target total duration: {total_duration} 秒 / seconds")
                opts_lines.append(f"  （各场景时长之和应接近此值 / Sum of scene durations should approximate this value）")
            if style:
                opts_lines.append(f"- 视觉风格 / Visual style: {style}")
            if tone:
                opts_lines.append(f"- 叙事基调 / Narrative tone: {tone}")
            if perspective:
                opts_lines.append(f"- 叙事视角 / Narrative perspective: {perspective}")
            if opts_lines:
                user_parts.append(
                    f"\n## 故事生成选项 / Story Generation Options\n"
                    f"（请在 Content Graph 中严格遵守以下参数 / Please strictly follow these params in Content Graph）\n"
                    + "\n".join(opts_lines)
                )
        # 注入 @Name 资产解析表（若提供）/ Inject @Name asset ref table if provided
        if asset_refs:
            refs_str = json.dumps(asset_refs, ensure_ascii=False, indent=2)
            user_parts.append(f"\n## @Name 资产解析表 / Asset Refs\n{refs_str}")
        if template_id:
            fill_points = self.templates.get_fill_points(template_id)
            if fill_points:
                user_parts.append(
                    f"\n## 模板填充点 / Template Fill Points\n"
                    f"{json.dumps(fill_points, ensure_ascii=False, indent=2)}"
                )
        user_msg = "\n".join(user_parts)

        # 4. 调用 LLM 生成代码 / Call LLM to generate code
        # 中文：不传 tools 参数——skills 摘要（含 GDScript 示例）已在 system prompt 中，
        #      足以指导 LLM 生成正确代码。传 tools 会导致 LLM 返回 tool_calls 而非
        #      文本内容（Content Graph JSON + GDScript 代码），而本流程不处理 tool_calls。
        # English: Don't pass tools param—skill summary (with GDScript examples) is already
        #          in the system prompt, sufficient to guide code generation. Passing tools
        #          causes LLM to return tool_calls instead of text content (Content Graph
        #          JSON + GDScript code), which this flow doesn't handle.
        logger.info(f"调用 LLM 生成代码，prompt 长度={len(user_msg)} / Calling LLM, prompt len={len(user_msg)}")

        # 中文：将系统提示词和用户消息输出到 log_cb（前端 log shell 可见）
        # English: Send system prompt and user message to log_cb (visible in frontend log shell)
        if log_cb:
            await log_cb("info", f"=== 系统提示词 / System Prompt (长度 {len(system)} chars) ===\n{system}")
            await log_cb("info", f"=== 用户消息 / User Message (长度 {len(user_msg)} chars) ===\n{user_msg}")

        resp = await llm.chat(
            messages=[
                Message(role="system", content=system),
                Message(role="user", content=user_msg),
            ],
            temperature=0.7,
            max_tokens=16384,
        )

        # 中文：将 LLM 完整响应输出到 log_cb / Send full LLM response to log_cb
        if log_cb:
            await log_cb("info",
                f"=== LLM 首次响应 / First LLM Response ===\n"
                f"模型 / Model: {llm.name}\n"
                f"输入 tokens / Input tokens: {resp.input_tokens}\n"
                f"输出 tokens / Output tokens: {resp.output_tokens}\n"
                f"响应长度 / Response length: {len(resp.content)} chars\n"
                f"tool_calls: {resp.tool_calls}\n"
                f"--- 响应内容 / Response Content ---\n{resp.content}"
            )

        # 中文：检查 LLM 响应为空的情况（某些模型可能返回空内容或仅 tool_calls）
        # English: Check for empty LLM response (some models may return empty content or only tool_calls)
        if not resp.content or not resp.content.strip():
            logger.warning(
                f"LLM 返回空内容，tool_calls={resp.tool_calls} / "
                f"LLM returned empty content, tool_calls={resp.tool_calls}"
            )
            if log_cb:
                await log_cb("warning",
                    f"LLM 返回空内容！/ LLM returned empty content!\n"
                    f"tool_calls: {resp.tool_calls}\n"
                    f"请检查模型是否支持纯文本输出 / Check if model supports text output"
                )

        # 5. 解析输出 / Parse output
        # 中文：若 LLM 返回了 tool_calls、内容不含 Content Graph、或代码文件为空，
        #      重试一次（强化格式提醒）。
        # English: If LLM returned tool_calls, content lacks Content Graph, or code files
        #          are empty, retry with stronger format reminder.
        need_retry = False
        used_fallback = False  # 是否使用了降级 Content Graph / Whether fallback graph was used
        try:
            graph = self._parse_content_graph(resp.content)
            files = self._parse_code_files(resp.content)
            # 中文：Content Graph 解析成功但代码文件为空——LLM 可能格式不符，需重试
            # English: Content Graph parsed OK but code files empty—LLM format mismatch, retry
            if not files:
                logger.warning(
                    "首次输出 Content Graph 已解析，但代码文件为空，重试 / "
                    "First output Content Graph parsed but code files empty, retrying"
                )
                need_retry = True
        except ValueError:
            logger.warning(
                "首次输出未含 Content Graph，重试（强化格式提醒）/ "
                "First output missing Content Graph, retrying (stronger format reminder)"
            )
            logger.warning(
                f"首次 LLM 输出前 1000 字符 / First LLM output first 1000 chars: {resp.content[:1000]}"
            )
            need_retry = True

        if need_retry:
            if log_cb:
                await log_cb("warning",
                    "首次解析失败，正在重试（强化格式提醒）/ "
                    "First parse failed, retrying with stronger format reminder"
                )
            retry_resp = await llm.chat(
                messages=[
                    Message(role="system", content=system),
                    Message(role="user", content=user_msg + (
                        "\n\n## 重要提醒 / Important Reminder\n"
                        "请务必在回复中包含以下两部分：\n"
                        "1. 一个 ```json 代码块，内含 Content Graph（必须有 scenes 数组）\n"
                        "2. GDScript 代码文件，每个文件用如下格式标注：\n"
                        "   === file: scripts/main.gd ===\n"
                        "   extends Node\n"
                        "   func _ready():\n"
                        "       pass\n"
                        "   （路径后直接跟代码，无需额外代码围栏）\n\n"
                        "You MUST include these two parts:\n"
                        "1. A ```json block with Content Graph (must have scenes array)\n"
                        "2. GDScript code files, each marked with:\n"
                        "   === file: scripts/main.gd ===\n"
                        "   extends Node\n"
                        "   func _ready():\n"
                        "       pass\n"
                        "   (code directly after path, no extra code fence needed)"
                    )),
                ],
                temperature=0.5,
                max_tokens=16384,
            )
            # 累加重试的 token 与成本 / Accumulate retry tokens & cost
            resp.input_tokens += retry_resp.input_tokens
            resp.output_tokens += retry_resp.output_tokens
            resp.cost_cny += retry_resp.cost_cny

            # 中文：将重试的 LLM 完整响应输出到 log_cb / Send full retry LLM response to log_cb
            if log_cb:
                await log_cb("info",
                    f"=== LLM 重试响应 / LLM Retry Response ===\n"
                    f"输入 tokens / Input tokens: {retry_resp.input_tokens}\n"
                    f"输出 tokens / Output tokens: {retry_resp.output_tokens}\n"
                    f"响应长度 / Response length: {len(retry_resp.content)} chars\n"
                    f"--- 响应内容 / Response Content ---\n{retry_resp.content}"
                )

            # 中文：重试后尝试解析，若仍失败则降级创建最小 Content Graph
            # English: Try parsing after retry; if still fails, fallback to minimal Content Graph
            try:
                graph = self._parse_content_graph(retry_resp.content)
                if log_cb:
                    await log_cb("info", "Content Graph 解析成功 / Content Graph parsed successfully")
            except ValueError:
                logger.error(
                    f"重试后仍无法解析 Content Graph / Still can't parse Content Graph after retry. "
                    f"Output preview (first 2000 chars): {retry_resp.content[:2000]}"
                )
                if log_cb:
                    await log_cb("error",
                        f"重试后仍无法解析 Content Graph / Still can't parse Content Graph after retry.\n"
                        f"响应长度 / Response length: {len(retry_resp.content)} chars\n"
                        f"响应前 2000 字符 / First 2000 chars:\n{retry_resp.content[:2000]}"
                    )
                # 降级：若能解析出代码文件，则创建最小 Content Graph
                # Fallback: if code files can be parsed, create minimal Content Graph
                files = self._parse_code_files(retry_resp.content)
                if files:
                    logger.warning(
                        "Content Graph 解析失败，但代码文件已解析，创建降级 Content Graph / "
                        "Content Graph parsing failed but code files parsed, creating fallback graph"
                    )
                    if log_cb:
                        await log_cb("warning",
                            f"Content Graph 解析失败，但解析到 {len(files)} 个代码文件，创建降级图谱 / "
                            f"Content Graph parsing failed but {len(files)} code files parsed, creating fallback graph"
                        )
                    graph = self._create_fallback_graph(prompt)
                    used_fallback = True
                else:
                    logger.error(
                        f"重试后代码文件也为空 / Code files also empty after retry. "
                        f"Output preview (first 500 chars): {retry_resp.content[:500]}"
                    )
                    if log_cb:
                        await log_cb("error",
                            "Content Graph 和代码文件均无法解析 / "
                            "Both Content Graph and code files could not be parsed"
                        )
                    raise ValueError(
                        "LLM 输出未包含 Content Graph JSON 代码块且无代码文件 / "
                        "LLM output missing Content Graph JSON block and no code files"
                    )
            files = self._parse_code_files(retry_resp.content)
            # 中文：重试后仍无代码文件——记录原始输出前 500 字符用于调试
            # English: Still no code files after retry—log first 500 chars for debugging
            if not files:
                logger.error(
                    f"重试后代码文件仍为空 / Code files still empty after retry. "
                    f"Output preview (first 500 chars): {retry_resp.content[:500]}"
                )
                if log_cb:
                    await log_cb("error",
                        f"重试后代码文件仍为空 / Code files still empty after retry.\n"
                        f"响应前 500 字符 / First 500 chars:\n{retry_resp.content[:500]}"
                    )

        # 6. 模板合并（若指定模板）/ Merge with template if specified
        if template_id and files:
            files = self._merge_with_template(template_id, files, graph)

        # 7. 校验资产引用 / Validate asset references
        self._validate_asset_references(files)

        result = {
            "content_graph": graph,
            "files": files,
            "tokens": {"input": resp.input_tokens, "output": resp.output_tokens},
            "cost_cny": resp.cost_cny,
            "used_fallback": used_fallback,
        }
        logger.info(
            f"生成完成 / Generation done: {len(files)} 个文件 / files, "
            f"{len(graph.scenes)} 个场景 / scenes, "
            f"cost=¥{resp.cost_cny:.4f}"
        )
        return result

    async def repair(
        self,
        files: dict[str, str],
        error_log: str,
        graph: ContentGraph | None = None,
    ) -> dict[str, str]:
        """自动修复：传入失败代码+错误日志，返回修复后代码

        Auto-repair: pass failed code + error log, returns repaired code.

        中文：修复 prompt 强调"只改问题部分，不要重写整个文件"，避免引入新错误。
        English: Repair prompt emphasizes "only fix the issue, don't rewrite the whole file".

        Args:
            files: 失败的代码文件 {res://path: code} / Failed code files
            error_log: 错误日志文本 / Error log text
            graph: 关联的 Content Graph（提供上下文）/ Associated Content Graph

        Returns:
            修复后的代码文件 / Repaired code files
        """
        system = (
            "你是 Godot 4.4 代码修复专家。根据错误日志修复代码。\n"
            "You are a Godot 4.4 code repair expert. Fix code based on error log.\n\n"
            "规则 / Rules:\n"
            "1. 只修改问题部分，不要重写整个文件 / Only fix the issue, don't rewrite the whole file\n"
            "2. 保持双输出骨架（_run_cinematic / _enable_gameplay）不变\n"
            "   Keep dual-output skeleton unchanged\n"
            "3. 输出修复后的完整文件，用 === file: path === 标注路径\n"
            "   Output complete fixed file, mark path with === file: path ===\n"
            "4. 使用 Godot 4.4 API（Node3D/Camera3D/create_tween 等）\n"
            "   Use Godot 4.4 API (Node3D/Camera3D/create_tween etc.)"
        )

        # 拼接代码与错误日志 / Concatenate code and error log
        code_str = "\n\n".join(f"=== file: {p} ===\n{c}" for p, c in files.items())
        user_parts = [f"## 错误日志 / Error Log\n{error_log}", f"\n## 代码 / Code\n{code_str}"]
        if graph:
            user_parts.append(f"\n## Content Graph 摘要\n标题: {graph.title}, 场景数: {len(graph.scenes)}")
        user_msg = "\n".join(user_parts)

        resp = await self.llm.chat(
            messages=[
                Message(role="system", content=system),
                Message(role="user", content=user_msg),
            ],
            temperature=0.3,  # 低温保证稳定修复 / Low temperature for stable repair
            max_tokens=8192,
        )

        repaired = self._parse_code_files(resp.content)
        # 若 LLM 未返回完整文件，保留原文件 / Keep original files if LLM didn't return all
        merged = dict(files)
        merged.update(repaired)
        logger.info(f"修复完成 / Repair done: 修复 {len(repaired)} 个文件 / files fixed")
        return merged

    # ===== 辅助方法 / Helper Methods =====

    def _resolve_enabled_skills(
        self, skill_config: dict[str, Any] | None,
    ) -> list[str] | None:
        """解析项目级技能配置为启用名单 / Resolve project skill config to enabled list

        中文：skill_config 支持 {enabled:[...], disabled:[...]}。
             - 若 enabled 非空：取 enabled 与（非 disabled）的交集作为白名单；
             - 否则若 disabled 非空：全部技能减去 disabled；
             - 否则返回 None（全部启用，兼容旧行为）。
        English: skill_config supports {enabled:[...], disabled:[...]}.
             - If enabled non-empty: intersection of enabled and (not disabled);
             - Else if disabled non-empty: all skills minus disabled;
             - Else return None (all enabled, backward compatible).
        """
        if not skill_config:
            return None
        disabled = set(skill_config.get("disabled") or [])
        enabled = skill_config.get("enabled")
        all_names = [s["name"] for s in self.skills.list_skills()]
        if enabled:  # 显式白名单 / Explicit whitelist
            enabled_set = set(enabled)
            return [n for n in all_names if n in enabled_set and n not in disabled]
        if disabled:  # opt-out 模式 / opt-out mode
            return [n for n in all_names if n not in disabled]
        return None

    def _build_system_prompt(
        self, template_id: str | None = None, enabled_only: list[str] | None = None,
    ) -> str:
        """组装系统提示词：主提示 + RAG + 模板说明 + Skill 摘要

        Assemble system prompt: main + RAG + template doc + skill summary.
        """
        prompts_dir = get_prompts_dir()

        # 主系统提示词 / Main system prompt
        system_path = prompts_dir / "system.md"
        base = system_path.read_text(encoding="utf-8") if system_path.exists() else ""

        # 注入 Godot API 参考（防幻觉）/ Inject Godot API ref (anti-hallucination)
        api_ref_path = prompts_dir / "godot_api_ref.md"
        api_ref = api_ref_path.read_text(encoding="utf-8") if api_ref_path.exists() else ""

        # 注入双输出规范 / Inject dual-output spec
        dual_path = prompts_dir / "dual_output.md"
        dual = dual_path.read_text(encoding="utf-8") if dual_path.exists() else ""

        prompt = f"{base}\n\n## Godot 4.4 API 参考 / API Reference\n{api_ref}\n\n## 双输出规范 / Dual-Output Spec\n{dual}"

        # 注入模板说明 / Inject template doc
        if template_id:
            readme = self.templates.get_readme(template_id)
            fill_points = self.templates.get_fill_points(template_id)
            if readme:
                prompt += f"\n\n## 当前模板：{template_id}\n{readme}\n"
            if fill_points:
                prompt += f"\n填充点定义 / Fill points: {json.dumps(fill_points, ensure_ascii=False)}\n"

        # 注入可用 Skill 摘要（含 GDScript 示例，按项目级启用名单过滤）/ Inject skill summary (with GDScript examples, filtered)
        skill_count = len(enabled_only) if enabled_only is not None else self.skills.count()
        prompt += f"\n\n## 可用 Skill（{skill_count}个 / skills）\n{self.skills.summary(enabled_only=enabled_only, with_examples=True)}"
        return prompt

    def _parse_content_graph(self, content: str) -> ContentGraph:
        """从 LLM 输出提取 Content Graph JSON 并校验

        Extract and validate Content Graph JSON from LLM output.

        中文：依次尝试提取 ```json``` 代码块、裸 JSON，并用宽容解析（修复尾逗号、
             raw_decode 处理嵌套大括号）提升对 LLM 不规范输出的兼容性。
        English: Tries ```json``` blocks then bare JSON, using lenient parsing
                 (trailing-comma fix, raw_decode for nested braces) for robustness.
        """
        data: dict | None = None

        # 1. 提取所有 ``` 代码块（不论语言标签），查找含 "scenes" 的 JSON
        #    Extract all ``` blocks (any language tag), look for JSON with "scenes"
        json_blocks = re.findall(r"```[a-zA-Z0-9]*\s*(.*?)\s*```", content, re.DOTALL)
        for block in json_blocks:
            parsed = self._load_json_lenient(block)
            if isinstance(parsed, dict) and "scenes" in parsed:
                data = parsed
                break

        # 2. 降级：尝试找未包裹代码块的 JSON / Fallback: try bare JSON
        #    用 raw_decode 正确处理嵌套大括号（正则 \{.*?\} 无法匹配嵌套）
        #    Use raw_decode to handle nested braces (regex \{.*?\} can't match nesting)
        if data is None:
            for match in re.finditer(r'\{"title"', content):
                parsed = self._load_json_lenient(content[match.start():])
                if isinstance(parsed, dict) and "scenes" in parsed:
                    data = parsed
                    break

        # 3. 进一步降级：直接搜索 "scenes" 关键词，尝试从该位置向前找 JSON 起始
        #    Further fallback: search for "scenes" keyword, try to find JSON start backwards
        if data is None:
            for match in re.finditer(r'"scenes"\s*:', content):
                # 从 "scenes" 位置向前搜索最近的 { 作为 JSON 起点
                # Search backwards from "scenes" for the nearest { as JSON start
                pos = match.start()
                brace_start = content.rfind('{', 0, pos)
                if brace_start >= 0:
                    parsed = self._load_json_lenient(content[brace_start:])
                    if isinstance(parsed, dict) and "scenes" in parsed:
                        data = parsed
                        break

        # 4. 最终降级：尝试解析任意代码块为 ContentGraph（即使没有 "scenes" 键）
        #    Final fallback: try to parse any code block as ContentGraph (even without "scenes")
        if data is None:
            for block in json_blocks:
                parsed = self._load_json_lenient(block)
                if isinstance(parsed, dict) and ("title" in parsed or "scenes" in parsed):
                    data = parsed
                    break

        if data is None:
            raise ValueError(
                "LLM 输出未包含 Content Graph JSON 代码块 / "
                "LLM output missing Content Graph JSON block"
            )

        graph = ContentGraph.model_validate(data)
        return graph

    def _create_fallback_graph(self, prompt: str) -> ContentGraph:
        """创建降级 Content Graph（当 LLM 输出无法解析时）/ Create fallback Content Graph

        中文：LLM 未输出可解析的 Content Graph 时，根据用户需求创建最小可用的图谱，
             确保代码生成流程不中断。包含单个场景，15 秒时长，默认摄像机。
        English: When LLM output can't be parsed, creates a minimal usable graph
                 from the user prompt, ensuring code generation pipeline isn't blocked.
                 Contains a single scene, 15s duration, default camera.
        """
        from ..schemas.content_graph import Scene, CameraSpec, ContentGraph

        # 从 prompt 提取标题（取前 50 字符或第一行）/ Extract title from prompt
        title = prompt.strip().split('\n')[0][:50] if prompt.strip() else "Generated Project"

        scene = Scene(
            id="scene_1",
            name="Main Scene",
            duration=15.0,
            camera=CameraSpec(mode="orbit"),
            narration=None,
        )
        graph = ContentGraph(
            title=title,
            description=prompt[:200] if prompt else "",
            template="",
            scenes=[scene],
            transitions=[],
            total_duration=15.0,
            output_modes=["video", "game"],
        )
        logger.warning(f"创建降级 Content Graph: title={title} / Created fallback Content Graph")
        return graph

    def _load_json_lenient(self, text: str) -> dict | list | None:
        """宽容地解析 JSON 文本 / Leniently parse JSON text

        中文：依次尝试直接解析、修复尾逗号后解析、raw_decode 解析文本起始处的
             JSON 值（忽略尾部多余内容），兼容 LLM 不规范输出。
        English: Tries direct parse, trailing-comma fix, then raw_decode to parse
                 the JSON value at the start (ignoring trailing content).
        """
        text = text.strip()
        if not text:
            return None
        # 1. 直接解析 / Direct parse
        try:
            return json.loads(text)
        except json.JSONDecodeError:
            pass
        # 2. 修复尾逗号（} 或 ] 前的多余逗号）/ Fix trailing commas before } or ]
        fixed = re.sub(r",\s*([}\]])", r"\1", text)
        try:
            return json.loads(fixed)
        except json.JSONDecodeError:
            pass
        # 3. raw_decode：解析文本起始处的 JSON 值，忽略尾部多余内容
        #    raw_decode: parse JSON value at start, ignoring trailing content
        try:
            parsed, _ = json.JSONDecoder().raw_decode(text)
            return parsed
        except json.JSONDecodeError:
            return None

    def _parse_code_files(self, content: str) -> dict[str, str]:
        """解析 LLM 输出的代码块，返回 {文件路径: 文件内容}

        Parse LLM output code blocks, returns {file_path: content}.

        中文：LLM 的输出格式不完全确定，本方法依次尝试多种模式：
             1. === file: path === 后跟 ```gdscript 代码块（标准格式）
             2. === file: path === 后直接跟代码（无代码围栏，系统提示词示例即此格式）
             3. ```gdscript/python 代码块内首行含 # file: path 注释
             4. 降级：提取所有代码块合并为 main.gd
        English: LLM output format is non-deterministic; this method tries multiple patterns:
                 1. === file: path === + ```gdscript block (standard format)
                 2. === file: path === + code directly (no fence, as shown in system prompt example)
                 3. ```gdscript/python block with # file: path comment on first line
                 4. Fallback: merge all code blocks into main.gd
        """
        files: dict[str, str] = {}

        def _normalize_path(path: str) -> str | None:
            """规范化文件路径为 res:// 格式，含路径遍历防护
            Normalize file path to res:// format, with path traversal guard.
            """
            path = path.strip().strip('"').strip("'")
            if not path:
                return None
            if not path.startswith("res://"):
                path = "res://" + path.lstrip("/")
            # 路径遍历防护：拒绝含 ".." 段的路径 / Path traversal guard
            rel = path[len("res://"):]
            if ".." in Path(rel).parts:
                logger.warning(
                    f"拒绝含路径遍历的文件路径 / Rejected path traversal: {path}"
                )
                return None
            return path

        # 模式 1：=== file: path === 后跟 ```gdscript 代码块
        # Pattern 1: === file: path === + ```gdscript block
        pattern1 = r"===\s*file:\s*(.+?)\s*===\s*```(?:gdscript)?\s*(.+?)\s*```"
        for m in re.finditer(pattern1, content, re.DOTALL):
            norm_path = _normalize_path(m.group(1))
            if norm_path:
                files[norm_path] = m.group(2).strip()

        # 模式 2：=== file: path === 后直接跟代码（无代码围栏）
        # 代码持续到下一个 === file: 或内容末尾
        # Pattern 2: === file: path === + code directly (no fence)
        # Code continues until next === file: or end of content
        if not files:
            pattern2 = r"===\s*file:\s*(.+?)\s*===\s*\n(.+?)(?====\s*file:|\Z)"
            for m in re.finditer(pattern2, content, re.DOTALL):
                norm_path = _normalize_path(m.group(1))
                if norm_path:
                    code = m.group(2).strip()
                    # 去除可能存在的残余代码围栏 / Strip residual code fences
                    code = re.sub(r"^\s*```(?:gdscript)?\s*\n?", "", code)
                    code = re.sub(r"\n?\s*```\s*$", "", code)
                    if code:
                        files[norm_path] = code.strip()

        # 模式 3：```gdscript 代码块内首行含 # file: path 注释
        # Pattern 3: ```gdscript block with # file: path comment on first line
        if not files:
            pattern3 = r"```(?:gdscript|python)?\s*\n\s*#\s*(?:file|path):\s*(.+?)\s*\n(.+?)\s*```"
            for m in re.finditer(pattern3, content, re.DOTALL):
                norm_path = _normalize_path(m.group(1))
                if norm_path:
                    files[norm_path] = m.group(2).strip()

        # 模式 4（降级）：提取所有代码块合并为 main.gd
        # Pattern 4 (fallback): merge all code blocks into main.gd
        if not files:
            # 匹配 ```gdscript、```python 或无语言标签的代码块
            # Match ```gdscript, ```python, or unlabeled code blocks
            blocks = re.findall(r"```(?:gdscript|python)?\s*\n(.+?)\s*```", content, re.DOTALL)
            # 过滤掉 JSON 代码块（Content Graph）/ Filter out JSON blocks (Content Graph)
            code_blocks = [b for b in blocks if not b.strip().startswith("{")]
            if code_blocks:
                files["res://scripts/main.gd"] = "\n\n".join(code_blocks)
                logger.info(
                    f"使用降级模式：提取 {len(code_blocks)} 个代码块合并为 main.gd / "
                    f"Fallback: extracted {len(code_blocks)} code blocks into main.gd"
                )

        return files

    def _merge_with_template(
        self,
        template_id: str,
        ai_files: dict[str, str],
        graph: ContentGraph,
    ) -> dict[str, str]:
        """将 AI 生成内容合并到模板骨架中

        Merge AI-generated content into template skeleton.

        中文：模板文件含 # AI_FILL: <key> 标记，用 AI 生成的对应 # BLOCK: key 内容替换。
             保留模板的双输出骨架与预置节点，仅填充 AI 部分。
        English: Template files contain # AI_FILL: <key> markers, replaced with AI's
                 corresponding # BLOCK: key content. Preserves template skeleton.
        """
        tpl_files = self.templates.load_project_files(template_id)
        if not tpl_files:
            # 模板无文件，直接用 AI 生成 / No template files, use AI output directly
            return ai_files

        merged = dict(tpl_files)  # 以模板为基础 / Start from template
        for path, code in ai_files.items():
            if path in merged:
                # 替换 AI_FILL 标记 / Replace AI_FILL markers
                for key in re.findall(r"#\s*AI_FILL:\s*(\w+)", merged[path]):
                    block = self._extract_block(code, key)
                    if block:
                        # 替换标记处为 AI 内容块 / Replace marker with AI content block
                        # 用 lambda 做替换，避免 replacement 字符串中的反斜杠被
                        # 解释为组引用（如 \1、\g<name>）从而破坏 GDScript 内容
                        # Use lambda to avoid backslash group references in replacement
                        # string (e.g. \1, \g<name>) corrupting GDScript content
                        merged[path] = re.sub(
                            r"#\s*AI_FILL:\s*" + re.escape(key) + r".*?(?=\n\s*\S|$)",
                            lambda m, _block=block: _block,
                            merged[path],
                            flags=re.DOTALL,
                        )
            else:
                # AI 新增文件直接加入 / AI-added files included directly
                merged[path] = code
        return merged

    def _extract_block(self, code: str, key: str) -> str | None:
        """从 AI 代码提取 # BLOCK: key 标记的内容块

        Extract content block marked with # BLOCK: key from AI code.
        """
        m = re.search(
            rf"#\s*BLOCK:\s*{re.escape(key)}\s*\n(.*?)(?=\n#\s*BLOCK:|$)",
            code,
            re.DOTALL,
        )
        return m.group(1).strip() if m else None

    def _validate_asset_references(self, files: dict[str, str]) -> None:
        """校验代码引用的资产 ID 是否存在（仅警告，不阻断）

        Validate that asset IDs referenced in code exist (warning only, non-blocking).
        """
        # 提取代码中所有 asset_id 引用 / Extract asset_id references
        all_code = "\n".join(files.values())
        # 匹配 preload("res://assets/...") / Match preload paths
        asset_paths = re.findall(r'preload\("res://assets/([^"]+)"\)', all_code)
        if not asset_paths:
            return
        # 检查文件是否存在（仅程序化资产与 manifest 中的）/ Check existence
        from ..core.paths import ASSETS_DIR
        missing = []
        for ap in asset_paths:
            full = ASSETS_DIR / ap
            if not full.exists():
                missing.append(ap)
        if missing:
            logger.warning(
                f"代码引用的资产文件不存在（可能为运行时下载）/ "
                f"Referenced asset files missing: {missing[:5]}..."
            )

    def validate_output(self, graph: ContentGraph, files: dict[str, str]) -> list[str]:
        """Review Gate 2：校验生成输出 / Validate generated output (returns issue list)

        中文：返回问题清单（warning 级，不阻断管线）。检查：
             - 代码文件非空
             - 场景数 ≥ 1
             - 代码含 Godot 节点定义（extends Node）或函数（func ）
        English: Returns issue list (warning level, non-blocking). Checks:
                 - code files non-empty
                 - scene count >= 1
                 - code contains Godot node definition (extends Node) or function (func )

        Args:
            graph: 生成的内容图谱 / Generated content graph
            files: 生成的代码文件 / Generated code files

        Returns:
            问题清单（空列表表示无问题）/ Issue list (empty = no issues)
        """
        issues: list[str] = []
        if not files:
            issues.append("生成的代码文件为空 / Generated code files empty")
        if len(graph.scenes) < 1:
            issues.append("场景数为 0 / Scene count is 0")
        all_code = "\n".join(files.values())
        if files and "extends Node" not in all_code and "func " not in all_code:
            issues.append(
                "代码未包含 Godot 节点定义或函数 / "
                "Code lacks Node extends or func"
            )
        return issues


# ============================================================================
# 模块级单例 / Module-level Singleton
# ============================================================================

_agent: Agent | None = None


def get_agent() -> Agent:
    """获取全局 Agent 单例 / Get global Agent singleton"""
    global _agent
    if _agent is None:
        _agent = Agent()
    return _agent
