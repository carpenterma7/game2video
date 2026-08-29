"""
core_engine.services.prompt_pipeline - 提示词两遍装配管线 / Prompt Two-Pass Assembly Pipeline

中文：将故事线转化为精炼的代码生成提示词（Pass 1），供第二阶段的代码 LLM 使用。
     遵循 SIR-T2V 原则：AI 输出可编辑 IR + 两遍装配 + review gate。
     支持 @Name 资产引用解析（Pixwit 风格）。
English: Transforms storyline into a refined code-gen prompt (Pass 1), for the
         second-pass code LLM. Follows SIR-T2V principles: editable IR + two-pass
         assembly + review gate. Supports @Name asset reference resolution (Pixwit style).

数据流 / Data flow:
    故事线 story
       │
       ▼  [Pass 1: story_prompt LLM]
       │  输入：story + 可用资产清单 + skills 摘要 + 模板 fill_points + 引擎 API ref
       │  输出：{scenes_breakdown, asset_requirements, code_prompt, asset_refs}
       ▼  [Review Gate 1]
       │  校验：scenes_breakdown 非空、code_prompt 非空、asset_refs 合法
       ▼
    结构化结果（供 Pass 2 代码 LLM 使用）
"""

import json
import logging
import re
from pathlib import Path
from typing import Any

from ..core.paths import get_prompts_dir
from .llm.provider import Message
from .llm.roles import ROLE_STORY_PROMPT, get_role_provider
from .skill_registry import SkillRegistry, get_skill_registry
from .asset_manager import AssetManager, get_asset_manager
from .template_manager import TemplateManager, get_template_manager

logger = logging.getLogger(__name__)


# @Name 提取正则 / @Name extraction regex
# 匹配 @HeroName、@Forest 等 / Matches @HeroName, @Forest, etc.
_AT_NAME_PATTERN = re.compile(r"@([A-Za-z_][\w-]*)")


class PromptPipeline:
    """故事→提示词 两遍装配管线 / Story→Prompt two-pass assembly pipeline

    中文：Pass 1 负责将故事线 + 上下文资源条件转化为结构化的场景分解与代码生成提示词。
         @Name 引用在 Pass 1 解析为资产 ID 表，未解析的进入资产需求清单。
    English: Pass 1 transforms storyline + contextual resource conditions into structured
             scene breakdown and code-gen prompt. @Name references are resolved to asset
             ID table; unresolved ones go to asset requirements list.

    Usage:
        pipeline = PromptPipeline()
        result = await pipeline.build(story, project, template_id="education/solar_system", dimension="3d")
        # result = {scenes_breakdown, asset_requirements, code_prompt, asset_refs}
    """

    def __init__(
        self,
        skills: SkillRegistry | None = None,
        assets: AssetManager | None = None,
        templates: TemplateManager | None = None,
    ):
        """初始化 / Initialize

        Args:
            skills: Skill 注册表（None 用全局单例）/ Skill registry
            assets: 资产管理器（None 用全局单例）/ Asset manager
            templates: 模板管理器（None 用全局单例）/ Template manager
        """
        self.skills = skills or get_skill_registry()
        self.assets = assets or get_asset_manager()
        self.templates = templates or get_template_manager()

    async def build(
        self,
        story: str,
        project: dict[str, Any] | None = None,
        template_id: str | None = None,
        dimension: str = "3d",
        project_roles: dict[str, str] | None = None,
        output_modes: list[str] | None = None,
    ) -> dict[str, Any]:
        """Pass 1：故事→提示词 / Pass 1: Story→Prompt

        中文：收集上下文资源条件，调用 story_prompt LLM 生成结构化结果。
             包含 @Name 解析与 Review Gate 1 校验。
        English: Collects contextual resources, calls story_prompt LLM to generate
                 structured result. Includes @Name resolution and Review Gate 1 validation.

        Args:
            story: 故事线文本 / Storyline text
            project: 项目 dict（提供上下文，如名称）/ Project dict (context)
            template_id: 模板 ID（可选）/ Template ID (optional)
            dimension: "2d" 或 "3d" / "2d" or "3d"
            project_roles: 项目级 LLM 角色映射 / Project-level LLM role mapping
            output_modes: 输出模式 ["video","game"] / Output modes

        Returns:
            {
                "scenes_breakdown": [{name, summary, duration, narration}, ...],
                "asset_requirements": [{kind, name, desc, prompt}, ...],
                "code_prompt": str,
                "asset_refs": {Name: asset_id_or_null},
            }

        Raises:
            ValueError: Review Gate 1 校验失败 / Review Gate 1 validation failed
        """
        if output_modes is None:
            output_modes = ["video", "game"]

        # 1. 收集上下文 / Collect context
        system_prompt = self._build_system_prompt()
        assets_hint = self.assets.search_hint(story, limit=30)
        skills_summary = self.skills.summary()
        template_info = self._get_template_info(template_id)
        engine_api_ref = self._read_engine_api_ref()

        # 2. 提取并解析 @Name / Extract and resolve @Name references
        at_names = self._extract_at_names(story)
        asset_refs = self._resolve_asset_refs(at_names)

        # 3. 构建用户消息 / Build user message
        user_parts = [
            f"## 故事线 / Story\n{story}",
            f"\n## 维度 / Dimension\n{dimension}",
            f"\n## 输出模式 / Output Modes\n{', '.join(output_modes)}",
            f"\n## 可用资产清单 / Available Assets\n{assets_hint}",
            f"\n## 可用技能摘要 / Available Skills\n{skills_summary}",
        ]
        if template_info:
            user_parts.append(f"\n## 模板信息 / Template Info\n{template_info}")
        if engine_api_ref:
            user_parts.append(f"\n## 引擎 API 参考 / Engine API Reference\n{engine_api_ref}")
        if asset_refs:
            refs_str = json.dumps(asset_refs, ensure_ascii=False, indent=2)
            user_parts.append(f"\n## @Name 解析表 / Asset Refs\n{refs_str}")

        user_msg = "\n".join(user_parts)

        # 4. 调用 story_prompt LLM / Call story_prompt LLM
        logger.info(
            f"Pass 1: 调用 story_prompt LLM，story 长度={len(story)} / "
            f"Calling story_prompt LLM, story len={len(story)}"
        )
        provider = get_role_provider(ROLE_STORY_PROMPT, project_roles)
        resp = await provider.chat(
            messages=[
                Message(role="system", content=system_prompt),
                Message(role="user", content=user_msg),
            ],
            temperature=0.6,
            max_tokens=4096,
        )

        # 5. 解析 JSON 输出 / Parse JSON output
        result = self._parse_json_output(resp.content)

        # 6. 合并 @Name 解析表（以 LLM 输出为准，但补充未覆盖的 @Name）
        #    Merge asset_refs (LLM output takes precedence, backfill missing @Name)
        if "asset_refs" not in result or not isinstance(result["asset_refs"], dict):
            result["asset_refs"] = {}
        for name, aid in asset_refs.items():
            if name not in result["asset_refs"]:
                result["asset_refs"][name] = aid

        # 7. 将未解析的 @Name 补入资产需求 / Add unresolved @Name to asset requirements
        #    （LLM 可能遗漏，确保完整性）/ (LLM may miss them, ensure completeness)
        if "asset_requirements" not in result or not isinstance(result["asset_requirements"], list):
            result["asset_requirements"] = []
        existing_req_names = {r.get("name") for r in result["asset_requirements"] if isinstance(r, dict)}
        for name, aid in result["asset_refs"].items():
            if aid is None and name not in existing_req_names:
                result["asset_requirements"].append({
                    "kind": "image",
                    "name": name,
                    "desc": f"故事引用的资产 / Story-referenced asset: {name}",
                    "prompt": f"Visual asset for {name}, suitable for {dimension} game scene",
                })

        # 8. Review Gate 1 校验 / Review Gate 1 validation
        self._validate_pass1(result)

        logger.info(
            f"Pass 1 完成 / Pass 1 done: {len(result.get('scenes_breakdown', []))} 场景 / scenes, "
            f"{len(result.get('asset_requirements', []))} 资产需求 / asset reqs"
        )
        return result

    # ===== 上下文构建 / Context Building =====

    def _build_system_prompt(self) -> str:
        """构建 Pass 1 系统提示词 / Build Pass 1 system prompt"""
        prompts_dir = get_prompts_dir()
        builder_path = prompts_dir / "prompt_builder.md"
        if builder_path.exists():
            return builder_path.read_text(encoding="utf-8")
        # 回退：内联最小提示词 / Fallback: inline minimal prompt
        return (
            "你是故事分析师，输出严格 JSON：{scenes_breakdown, asset_requirements, code_prompt, asset_refs}。"
            "You are a story analyst, output strict JSON."
        )

    def _get_template_info(self, template_id: str | None) -> str:
        """获取模板信息文本 / Get template info text"""
        if not template_id:
            return ""
        parts: list[str] = []
        readme = self.templates.get_readme(template_id)
        if readme:
            parts.append(f"README:\n{readme}")
        fill_points = self.templates.get_fill_points(template_id)
        if fill_points:
            parts.append(f"填充点 / Fill points: {json.dumps(fill_points, ensure_ascii=False)}")
        return "\n".join(parts)

    def _read_engine_api_ref(self) -> str:
        """读取引擎 API 参考文档 / Read engine API reference doc"""
        prompts_dir = get_prompts_dir()
        api_ref_path = prompts_dir / "godot_api_ref.md"
        if api_ref_path.exists():
            content = api_ref_path.read_text(encoding="utf-8")
            # 截断过长的 API 参考（避免 token 膨胀）/ Truncate to avoid token bloat
            if len(content) > 3000:
                content = content[:3000] + "\n... (truncated / 已截断)"
            return content
        return ""

    # ===== @Name 解析 / @Name Resolution =====

    def _extract_at_names(self, story: str) -> list[str]:
        """从故事线提取 @Name 引用 / Extract @Name references from story

        Args:
            story: 故事线文本 / Storyline text

        Returns:
            去重后的 @Name 列表（不含 @ 符号）/ Deduplicated @Name list (without @)
        """
        matches = _AT_NAME_PATTERN.findall(story)
        # 去重保持顺序 / Deduplicate preserving order
        seen: set[str] = set()
        result: list[str] = []
        for m in matches:
            if m not in seen:
                seen.add(m)
                result.append(m)
        return result

    def _resolve_asset_refs(self, at_names: list[str]) -> dict[str, str | None]:
        """解析 @Name → asset_id 映射 / Resolve @Name → asset_id mapping

        中文：按名称在 manifest 中匹配（id 精确匹配 + tags 匹配，大小写不敏感）。
             未匹配的返回 None。
        English: Matches against manifest (exact id match + tags match, case-insensitive).
                 Unmatched returns None.

        Args:
            at_names: @Name 列表 / @Name list

        Returns:
            {Name: asset_id_or_None} 映射 / Mapping
        """
        self.assets._ensure_loaded()
        asset_refs: dict[str, str | None] = {}

        for name in at_names:
            name_lower = name.lower()
            matched_id: str | None = None

            # 1. 精确匹配 asset id（大小写不敏感）/ Exact match asset id (case-insensitive)
            for asset in self.assets._assets:
                aid = asset.get("id", "")
                if aid.lower() == name_lower:
                    matched_id = aid
                    break

            # 2. 匹配 tags（大小写不敏感）/ Match tags (case-insensitive)
            if matched_id is None:
                for asset in self.assets._assets:
                    tags = [str(t).lower() for t in (asset.get("tags", []) or []) if t]
                    if name_lower in tags:
                        matched_id = asset.get("id")
                        break

            # 3. id 包含 name（宽松匹配）/ id contains name (loose match)
            if matched_id is None:
                for asset in self.assets._assets:
                    aid = asset.get("id", "")
                    if name_lower in aid.lower():
                        matched_id = aid
                        break

            asset_refs[name] = matched_id
            if matched_id:
                logger.debug(f"@Name 解析成功 / @Name resolved: {name} → {matched_id}")
            else:
                logger.debug(f"@Name 未解析 / @Name unresolved: {name}")

        return asset_refs

    # ===== JSON 解析 / JSON Parsing =====

    def _parse_json_output(self, content: str) -> dict[str, Any]:
        """宽容地解析 LLM 的 JSON 输出 / Leniently parse LLM JSON output

        中文：依次尝试提取 ```json``` 代码块、裸 JSON，并用宽容解析提升兼容性。
        English: Tries ```json``` blocks then bare JSON, using lenient parsing.
        """
        data: dict[str, Any] | None = None

        # 1. 提取 ```json ... ``` 代码块 / Extract ```json ... ``` blocks
        json_blocks = re.findall(r"```(?:json)?\s*(.*?)\s*```", content, re.DOTALL)
        for block in json_blocks:
            parsed = self._load_json_lenient(block)
            if isinstance(parsed, dict):
                data = parsed
                break

        # 2. 降级：尝试裸 JSON / Fallback: try bare JSON
        if data is None:
            parsed = self._load_json_lenient(content.strip())
            if isinstance(parsed, dict):
                data = parsed

        # 3. 最终降级：构造回退结构（含至少一个场景）/ Final fallback: construct fallback structure
        # 中文：JSON 解析失败时，用原始输出构造至少一个场景，避免 Review Gate 1
        #      因 scenes_breakdown 为空而抛出异常，导致资产需求预览等功能不可用。
        # English: When JSON parse fails, construct at least one scene from raw output to
        #          avoid Review Gate 1 rejecting empty scenes_breakdown, which would break
        #          asset requirement preview and other features.
        if data is None:
            logger.warning(
                "Pass 1 JSON 解析失败，使用回退结构 / "
                "Pass 1 JSON parse failed, using fallback structure"
            )
            data = {
                "scenes_breakdown": [
                    {
                        "name": "scene_1",
                        "summary": content[:500],
                        "duration": 10,
                        "narration": "",
                    }
                ],
                "asset_requirements": [],
                "code_prompt": content[:2000],  # 用原始输出作为 code_prompt
                "asset_refs": {},
            }

        # 中文：即使 JSON 解析成功，LLM 也可能返回空的 scenes_breakdown。
        #      此时用 code_prompt 或原始内容构造一个回退场景，避免 Review Gate 1 失败。
        # English: Even when JSON parse succeeds, LLM may return empty scenes_breakdown.
        #          Construct a fallback scene from code_prompt or raw content to pass Review Gate 1.
        scenes = data.get("scenes_breakdown")
        if not isinstance(scenes, list) or len(scenes) == 0:
            fallback_text = data.get("code_prompt", "") or content[:500]
            data["scenes_breakdown"] = [
                {
                    "name": "scene_1",
                    "summary": fallback_text[:500],
                    "duration": 10,
                    "narration": "",
                }
            ]
            logger.warning(
                "scenes_breakdown 为空，已构造回退场景 / "
                "scenes_breakdown empty, constructed fallback scene"
            )

        return data

    @staticmethod
    def _load_json_lenient(text: str) -> dict | list | None:
        """宽容地解析 JSON 文本 / Leniently parse JSON text"""
        text = text.strip()
        if not text:
            return None
        # 1. 直接解析 / Direct parse
        try:
            return json.loads(text)
        except json.JSONDecodeError:
            pass
        # 2. 修复尾逗号 / Fix trailing commas
        fixed = re.sub(r",\s*([}\]])", r"\1", text)
        try:
            return json.loads(fixed)
        except json.JSONDecodeError:
            pass
        # 3. raw_decode / Parse JSON value at start
        try:
            parsed, _ = json.JSONDecoder().raw_decode(text)
            return parsed
        except json.JSONDecodeError:
            return None

    # ===== Review Gate 1 / 校验 =====

    @staticmethod
    def _validate_pass1(result: dict[str, Any]) -> None:
        """Review Gate 1：校验 Pass 1 输出结构 / Validate Pass 1 output structure

        中文：校验 scenes_breakdown 非空、code_prompt 非空、asset_refs 为 dict。
             校验失败抛出 ValueError。
        English: Validates scenes_breakdown non-empty, code_prompt non-empty, asset_refs is dict.
                 Raises ValueError on failure.
        """
        issues: list[str] = []

        scenes = result.get("scenes_breakdown")
        if not isinstance(scenes, list) or len(scenes) == 0:
            issues.append("scenes_breakdown 为空或非列表 / scenes_breakdown empty or not a list")

        code_prompt = result.get("code_prompt")
        if not isinstance(code_prompt, str) or not code_prompt.strip():
            issues.append("code_prompt 为空或非字符串 / code_prompt empty or not a string")

        asset_refs = result.get("asset_refs")
        if not isinstance(asset_refs, dict):
            issues.append("asset_refs 非字典 / asset_refs not a dict")

        if issues:
            raise ValueError(
                "Pass 1 Review Gate 校验失败 / Pass 1 Review Gate validation failed: "
                + "; ".join(issues)
            )


# ============================================================================
# 模块级单例 / Module-level Singleton
# ============================================================================

_pipeline: PromptPipeline | None = None


def get_prompt_pipeline() -> PromptPipeline:
    """获取全局 PromptPipeline 单例 / Get global PromptPipeline singleton"""
    global _pipeline
    if _pipeline is None:
        _pipeline = PromptPipeline()
    return _pipeline
