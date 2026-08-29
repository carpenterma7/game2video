"""
game2video.client - SDK 客户端 / SDK Client

提供统一的客户端接口，支持两种形态 / Provides unified client interface with two forms:
    1. embedded: 嵌入式，同进程直接调核心引擎（默认，最快）
       Embedded, in-process direct call to core engine (default, fastest)
    2. remote:   远程，通过 HTTP 调用运行中的 game2video 服务
       Remote, via HTTP to a running game2video service

设计模式 / Design pattern:
    工厂模式 + 抽象基类 / Factory pattern + Abstract base class
    - BaseClient:    抽象接口，定义所有客户端必须实现的方法
                     Abstract interface, defines all methods clients must implement
    - EmbeddedClient: 嵌入式实现，直接调 core_engine.services
                      Embedded implementation, calls core_engine.services directly
    - RemoteClient:   远程实现，通过 httpx 调 HTTP API
                      Remote implementation, calls HTTP API via httpx
    - Client:         工厂入口，根据参数创建对应客户端
                      Factory entry, creates corresponding client based on params

用法 / Usage:
    # 异步嵌入式 / Async embedded
    async with Client.embedded() as client:
        result = await client.generate(GenerateRequest(prompt="太阳系"))

    # 异步远程 / Async remote
    async with Client.remote("http://localhost:7878") as client:
        result = await client.generate(req)

    # 同步包装（CLI 用）/ Sync wrapper (for CLI)
    client = ClientSync.embedded()
    result = client.generate(req)
"""

import asyncio
import logging
from abc import ABC, abstractmethod
from pathlib import Path
from typing import AsyncIterator

import httpx

from .models import (
    GenerateRequest,
    GenerateResult,
    ProgressEvent,
    RenderStatus,
    Project,
    Asset,
    Template,
)
from .exceptions import NetworkError, Game2VideoError, from_exception

logger = logging.getLogger(__name__)


# ============================================================================
# 抽象基类 / Abstract Base Class
# ============================================================================

class BaseClient(ABC):
    """客户端抽象基类 / Abstract base client

    所有客户端（Embedded/Remote）均实现此接口。
    All clients (Embedded/Remote) implement this interface.

    生命周期 / Lifecycle:
        - 推荐用 async context manager: async with Client.embedded() as c:
        - 或手动调 aclose() 释放资源 / Or manually call aclose() to release resources
    """

    # ===== 生成（核心）/ Generate (core) =====

    @abstractmethod
    async def generate(self, request: GenerateRequest) -> GenerateResult:
        """同步生成（阻塞直到完成）/ Synchronous generation (blocks until done)

        Args:
            request: 生成请求 / Generation request

        Returns:
            生成结果 / Generation result
        """
        ...

    @abstractmethod
    def generate_stream(self, request: GenerateRequest) -> AsyncIterator[ProgressEvent]:
        """流式生成（yield 进度事件，最后 yield done）/ Streaming generation

        Args:
            request: 生成请求 / Generation request

        Yields:
            ProgressEvent 进度事件，最后一个 stage="done" 或 "failed"
            ProgressEvent, last one has stage="done" or "failed"
        """
        ...

    @abstractmethod
    async def generate_async(self, request: GenerateRequest) -> str:
        """异步生成（立即返回 job_id）/ Async generation (returns job_id immediately)

        Args:
            request: 生成请求 / Generation request

        Returns:
            渲染任务 ID（用于后续查询状态）/ Render task ID (for status query)
        """
        ...

    # ===== 渲染任务管理 / Render task management =====

    @abstractmethod
    async def render_status(self, job_id: str) -> RenderStatus:
        """查询渲染任务状态 / Query render task status"""
        ...

    @abstractmethod
    async def render_cancel(self, job_id: str) -> bool:
        """取消渲染任务 / Cancel render task

        Returns:
            True 表示取消成功 / True if cancelled successfully
        """
        ...

    # ===== 项目管理 / Project management =====

    @abstractmethod
    async def list_projects(self, limit: int = 20) -> list[Project]:
        """列出项目 / List projects"""
        ...

    # ===== 资产库 / Asset library =====

    @abstractmethod
    async def search_assets(self, query: str, asset_type: str | None = None) -> list[Asset]:
        """搜索资产 / Search assets"""
        ...

    # ===== 模板 / Templates =====

    @abstractmethod
    async def list_templates(self, category: str | None = None) -> list[Template]:
        """列出模板 / List templates"""
        ...

    # ===== 诊断 / Diagnostics =====

    @abstractmethod
    async def health_check(self) -> dict:
        """健康检查 / Health check

        Returns:
            {"status": "ok", "version": "0.1.0", ...}
        """
        ...

    # ===== 渲染管理（扩展）/ Render management (extended) =====

    @abstractmethod
    async def list_renders(
        self,
        project_id: str | None = None,
        status: str | None = None,
        limit: int = 20,
    ) -> list[RenderStatus]:
        """列出渲染任务 / List renders

        Args:
            project_id: 可选项目 ID 过滤 / Optional project ID filter
            status: 可选状态过滤 / Optional status filter
            limit: 返回条数上限 / Max number of items

        Returns:
            渲染任务列表 / Render task list
        """
        ...

    @abstractmethod
    async def get_render_result(self, render_id: str) -> dict:
        """获取渲染结果（含成本、token、content_graph）/ Get render result

        Args:
            render_id: 渲染任务 ID / Render task ID

        Returns:
            渲染结果详情字典 / Render result dict
        """
        ...

    @abstractmethod
    async def download_render(self, render_id: str, output_type: str = "video") -> str:
        """下载渲染产物（返回本地文件路径）/ Download render artifact

        Args:
            render_id: 渲染任务 ID / Render task ID
            output_type: 产物类型（"video" / "game"）/ Artifact type

        Returns:
            本地文件路径 / Local file path
        """
        ...

    # ===== 项目管理（扩展）/ Project management (extended) =====

    @abstractmethod
    async def get_project(self, project_id: str) -> Project:
        """获取项目详情 / Get project details

        Args:
            project_id: 项目 ID / Project ID

        Returns:
            项目信息 / Project info
        """
        ...

    @abstractmethod
    async def delete_project(self, project_id: str) -> bool:
        """删除项目 / Delete project

        Args:
            project_id: 项目 ID / Project ID

        Returns:
            是否删除成功 / Whether deleted
        """
        ...

    @abstractmethod
    async def copy_project(self, project_id: str) -> Project:
        """复制项目 / Copy project

        Args:
            project_id: 源项目 ID / Source project ID

        Returns:
            新项目信息 / New project info
        """
        ...

    # ===== TTS 管理 / TTS management =====

    @abstractmethod
    async def list_tts_engines(self) -> list[dict]:
        """列出 TTS 引擎 / List TTS engines

        Returns:
            引擎信息列表 / Engine info list
        """
        ...

    @abstractmethod
    async def list_tts_voices(self, engine: str, lang: str | None = None) -> list[dict]:
        """列出 TTS 语音 / List TTS voices

        Args:
            engine: 引擎名 / Engine name
            lang: 可选语言过滤 / Optional language filter

        Returns:
            语音信息列表 / Voice info list
        """
        ...

    @abstractmethod
    async def tts_preview(
        self,
        text: str,
        engine: str | None = None,
        voice: str | None = None,
    ) -> dict:
        """TTS 预览 / TTS preview（返回音频路径或 URL）

        Args:
            text: 预览文本 / Preview text
            engine: 引擎名，None 用默认 / Engine name, None for default
            voice: 语音名，None 用默认 / Voice name, None for default

        Returns:
            预览结果（含音频路径）/ Preview result (with audio path)
        """
        ...

    # ===== BGM 管理 / BGM management =====

    @abstractmethod
    async def list_bgm(
        self,
        source: str = "all",
        category: str | None = None,
    ) -> list[dict]:
        """列出 BGM / List BGM tracks

        Args:
            source: 来源过滤 "all"/"builtin"/"custom" / Source filter
            category: 可选分类过滤 / Optional category filter

        Returns:
            BGM 条目列表 / BGM entry list
        """
        ...

    @abstractmethod
    async def import_bgm(
        self,
        file_path: str,
        name: str,
        category: str = "",
    ) -> dict:
        """导入自定义 BGM / Import custom BGM

        Args:
            file_path: 源音频文件路径 / Source audio file path
            name: BGM 显示名称 / Display name
            category: 分类 / Category

        Returns:
            新建的 BGM 条目 / New BGM entry
        """
        ...

    @abstractmethod
    async def delete_bgm(self, bgm_id: str) -> bool:
        """删除 BGM / Delete BGM

        Args:
            bgm_id: BGM ID

        Returns:
            是否删除成功 / Whether deleted
        """
        ...

    # ===== Skill 管理 / Skill management =====

    @abstractmethod
    async def list_skills(self, category: str | None = None) -> list[dict]:
        """列出 Skills / List skills

        Args:
            category: 可选分类过滤 / Optional category filter

        Returns:
            Skill 定义列表 / Skill definition list
        """
        ...

    @abstractmethod
    async def delete_skill(self, name: str) -> bool:
        """删除 Skill / Delete skill

        Args:
            name: Skill 名称 / Skill name

        Returns:
            是否删除成功 / Whether deleted
        """
        ...

    # ===== 资源下载 / Resource download =====

    @abstractmethod
    async def download_runtime(self, target: str = "all", force: bool = False) -> str:
        """下载运行时（Godot/FFmpeg）/ Download runtime. Returns task_id.

        Args:
            target: 下载目标 "all"/"godot"/"ffmpeg" / Download target
            force: 是否强制重新下载 / Whether to force re-download

        Returns:
            任务 ID / Task ID
        """
        ...

    @abstractmethod
    async def download_bgm_library(
        self,
        source: str = "all",
        category: str = "all",
        dry_run: bool = False,
    ) -> str:
        """下载 BGM 库 / Download BGM library. Returns task_id.

        Args:
            source: 来源 / Source
            category: 分类 / Category
            dry_run: 试运行模式 / Dry-run mode

        Returns:
            任务 ID / Task ID
        """
        ...

    @abstractmethod
    async def list_asset_sources(self) -> dict:
        """列出可下载资产源 / List downloadable asset sources

        Returns:
            资产源信息字典 / Asset source info dict
        """
        ...

    # ===== 分发 / Distribution =====

    @abstractmethod
    async def export_jianying_draft(
        self,
        render_id: str,
        title: str | None = None,
    ) -> dict:
        """导出剪映草稿 / Export JianYing draft

        Args:
            render_id: 渲染任务 ID / Render task ID
            title: 草稿标题，None 用默认 / Draft title, None for default

        Returns:
            导出结果（含草稿目录路径）/ Export result (with draft directory path)
        """
        ...

    @abstractmethod
    async def list_publish_platforms(self) -> list[dict]:
        """列出发布平台 / List publishing platforms

        Returns:
            平台信息列表 / Platform info list
        """
        ...

    @abstractmethod
    async def build_publish_url(
        self,
        platform: str,
        render_id: str,
        title: str | None = None,
        description: str | None = None,
        tags: list[str] | None = None,
    ) -> dict:
        """构建发布 URL / Build publish URL

        Args:
            platform: 平台 ID / Platform ID
            render_id: 渲染任务 ID（用于查询视频信息）/ Render task ID
            title: 可选标题 / Optional title
            description: 可选描述 / Optional description
            tags: 可选标签列表 / Optional tag list

        Returns:
            发布 URL 信息字典 / Publish URL info dict
        """
        ...

    # ===== 语音克隆 / Voice cloning =====

    @abstractmethod
    async def get_voice_clone_status(self) -> dict:
        """获取语音克隆后端状态 / Get voice clone backend status

        Returns:
            后端状态信息 / Backend status info
        """
        ...

    @abstractmethod
    async def list_cloned_voices(self) -> list[dict]:
        """列出克隆音色 / List cloned voices

        Returns:
            克隆音色列表 / Cloned voice list
        """
        ...

    @abstractmethod
    async def upload_reference_audio(
        self,
        file_path: str,
        voice_name: str,
        description: str = "",
    ) -> dict:
        """上传参考音频 / Upload reference audio

        Args:
            file_path: 参考音频路径 / Reference audio path
            voice_name: 音色名称 / Voice name
            description: 描述 / Description

        Returns:
            新建的克隆音色信息 / New cloned voice info
        """
        ...

    @abstractmethod
    async def delete_cloned_voice(self, voice_id: str) -> bool:
        """删除克隆音色 / Delete cloned voice

        Args:
            voice_id: 克隆音色 ID / Cloned voice ID

        Returns:
            是否删除成功 / Whether deleted
        """
        ...

    # ===== LLM 配置（扩展）/ LLM configuration (extended) =====

    @abstractmethod
    async def list_llm_catalog(self) -> list[dict]:
        """列出 LLM Provider 目录 / List LLM provider catalog

        Returns:
            Provider 目录列表 / Provider catalog list
        """
        ...

    @abstractmethod
    async def get_llm_roles(self) -> dict:
        """获取 LLM 角色映射 / Get LLM role mapping

        Returns:
            角色映射字典 / Role mapping dict
        """
        ...

    @abstractmethod
    async def set_llm_roles(self, roles: dict[str, str]) -> dict:
        """设置 LLM 角色映射 / Set LLM role mapping

        Args:
            roles: 角色映射 / Role mapping

        Returns:
            更新后的角色映射 / Updated role mapping
        """
        ...

    # ===== 模板（扩展）/ Templates (extended) =====

    @abstractmethod
    async def get_template(self, template_id: str) -> dict:
        """获取模板详情 / Get template details

        Args:
            template_id: 模板 ID / Template ID

        Returns:
            模板详情字典 / Template detail dict
        """
        ...

    @abstractmethod
    async def list_template_categories(self) -> list[str]:
        """列出模板分类 / List template categories

        Returns:
            分类名称列表 / Category name list
        """
        ...

    # ===== 生命周期管理 / Lifecycle management =====

    async def aclose(self) -> None:
        """释放资源 / Release resources

        子类如有资源（如 httpx client）需覆盖此方法。
        Subclasses with resources (e.g. httpx client) should override this.
        """
        pass

    async def __aenter__(self) -> "BaseClient":
        return self

    async def __aexit__(self, exc_type, exc_val, exc_tb) -> None:
        await self.aclose()


# ============================================================================
# 嵌入式客户端 / Embedded Client
# ============================================================================

class EmbeddedClient(BaseClient):
    """嵌入式客户端 / Embedded client

    同进程直接调用 core_engine.services，无需启动 HTTP 服务。
    Calls core_engine.services directly in-process, no HTTP service needed.

    特点 / Characteristics:
        - 最快（无网络开销）/ Fastest (no network overhead)
        - 直接访问核心引擎所有服务 / Direct access to all core engine services
        - 适合本地开发、批处理、单机使用 / For local dev, batch, single-machine use
    """

    def __init__(self, config_path: str | None = None):
        """初始化嵌入式客户端 / Initialize embedded client

        Args:
            config_path: 配置文件路径，None 用默认 / Config file path, None = default

        Note:
            核心服务（Agent/GodotRunner 等）采用懒加载，首次调用时才初始化。
            Core services use lazy loading, initialized on first call.
            这避免导入时失败（部分服务尚未实现时仍可 import 本模块）。
            This avoids import-time failure (module importable even if some services
            are not yet implemented).
        """
        self._config_path = config_path
        self._config = None
        self._agent = None
        self._runner = None
        self._recorder = None
        self._exporter = None
        self._initialized = False

    def _ensure_services(self) -> None:
        """懒加载核心服务 / Lazy-load core services

        首次调用时初始化所有核心服务（Agent/GodotRunner/Recorder/Exporter）。
        Initializes all core services on first call.
        同时初始化数据库并注册 LLM 成本回调。
        Also initializes database and registers LLM cost callback.
        """
        if self._initialized:
            return

        # 加载配置 / Load config
        from core_engine.core.config import load_config
        from core_engine.core.paths import ensure_dirs
        self._config = load_config(self._config_path)
        ensure_dirs()

        # 初始化数据库与成本回调 / Initialize database & cost callback
        try:
            from core_engine.db.repositories import log_llm_call
            from core_engine.services.llm.manager import set_cost_log_callback
            # 注册成本回调，数据库在首次查询时自动建表 / Register cost callback;
            # DB auto-creates tables on first query
            set_cost_log_callback(log_llm_call)
        except Exception as e:
            logger.warning(f"成本回调注册失败（非致命）/ Cost callback init failed (non-fatal): {e}")

        # 懒加载核心服务 / Lazy-load core services
        from core_engine.services.agent import get_agent
        from core_engine.services.godot_runner import get_godot_runner
        from core_engine.services.video_recorder import VideoRecorder
        from core_engine.services.game_exporter import GameExporter

        # 中文：LLM Agent 初始化容错——未配置 LLM 时（如 Ex_IDE 纯手写模式）
        #      Agent 置为 None，仅在手写代码模式下工作；若后续请求需要 LLM
        #      代码生成，会在 generate() 中给出明确报错。
        # English: Fault-tolerant LLM agent init — when no LLM is configured
        #          (e.g. Ex_IDE hand-written-only mode), the agent stays None
        #          and only hand-written mode works; any later request that
        #          needs LLM codegen fails with a clear error in generate().
        try:
            self._agent = get_agent()
        except Exception as e:  # noqa: BLE001 - 无 LLM 配置非致命 / no-LLM config is non-fatal
            logger.info(
                f"LLM Agent 未初始化（无 LLM 配置，仅手写代码模式可用）/ "
                f"LLM agent unavailable (no LLM config, hand-written mode only): {e}"
            )
            self._agent = None
        self._runner = get_godot_runner()
        self._recorder = VideoRecorder(self._runner)
        self._exporter = GameExporter(self._runner)

        self._initialized = True

    async def generate(
        self,
        request: GenerateRequest,
        project_id: str | None = None,
        render_id: str | None = None,
        handwritten_files: dict[str, str] | None = None,
        handwritten_graph: dict | None = None,
    ) -> GenerateResult:
        """同步生成（嵌入式，阻塞直到完成）/ Synchronous generation (embedded, blocks until done)

        中文：执行完整渲染管线：Agent 生成 → 测试修复 → 录制/导出 → 后期合成。
             与 API 层的 _run_pipeline 等价，但同步执行。
             当 project_id/render_id 已提供时（如 generate_async 调用），复用已有记录。
             手写代码模式：传入 handwritten_files（{res://path: code}）与
             handwritten_graph（ContentGraph dict）时，完全跳过 LLM 代码生成与
             LLM 修复（仅做一次无修复测试），成本为 0。用于 Ex_IDE 手写故事代码。
        English: Runs full pipeline: Agent generate → test & repair → record/export → postprocess.
                 Equivalent to API's _run_pipeline but synchronous.
                 When project_id/render_id are provided (e.g. from generate_async), reuses existing records.
                 Hand-written mode: when handwritten_files ({res://path: code}) and
                 handwritten_graph (ContentGraph dict) are provided, skips LLM codegen
                 and LLM repair entirely (single no-repair test only) at zero cost.
                 Used by Ex_IDE hand-written story code.
        """
        self._ensure_services()
        import json
        import uuid
        from datetime import datetime
        from pathlib import Path

        from core_engine.core.paths import get_projects_dir, get_outputs_dir
        from core_engine.db import repositories as repo
        from core_engine.services.repair_loop import create_repair_loop
        from core_engine.services.video_recorder import get_resolution

        try:
            # 创建项目与渲染任务记录（若已有则复用）/ Create or reuse project & render records
            _is_reuse = project_id is not None and render_id is not None
            project_id = project_id or str(uuid.uuid4())
            render_id = render_id or str(uuid.uuid4())
            if not _is_reuse:
                project_name = request.name or request.prompt[:50]
                await repo.create_project(
                    project_id=project_id,
                    name=project_name,
                    prompt=request.prompt,
                    template_id=request.template_id,
                )
                await repo.create_render(
                    render_id=render_id,
                    project_id=project_id,
                    output_modes=",".join(request.output_modes),
                    resolution=request.resolution,
                    fps=request.fps,
                )

            # 0.5 故事线两遍装配（Pass 1）/ Story two-pass assembly (Pass 1)
            # 中文：若提供故事线，调用 PromptPipeline 生成精炼 code_prompt 与 @Name 资产解析表；
            #      失败时回退原始 prompt 直驱（与 API 管线 Stage 0 行为一致）。
            #      手写代码模式下跳过（无需 LLM 故事分析）。
            # English: If story provided, run PromptPipeline for refined code_prompt & asset refs;
            #          on failure fall back to raw prompt (same as API pipeline Stage 0).
            #          Skipped in hand-written mode (no LLM story analysis needed).
            code_prompt: str | None = None
            asset_refs: dict[str, str | None] | None = None
            p1_scenes: list[dict] = []  # Pass 1 场景分解 / Pass 1 scenes breakdown
            if request.story and not handwritten_files:
                try:
                    from core_engine.services.prompt_pipeline import get_prompt_pipeline
                    pipeline = get_prompt_pipeline()
                    p1 = await pipeline.build(
                        story=request.story,
                        project={"id": project_id, "name": project_name},
                        template_id=request.template_id,
                        dimension=request.dimension,
                        project_roles=request.llm_roles,
                        output_modes=request.output_modes,
                    )
                    code_prompt = p1.get("code_prompt")
                    asset_refs = p1.get("asset_refs")
                    p1_scenes = p1.get("scenes_breakdown", []) or []
                except Exception as e:
                    logger.warning(
                        f"故事分析失败，回退原始 prompt / Story analysis failed, fallback: {e}"
                    )

            # 目标时长 → story_options（指导场景数与时长分配）
            # duration → story_options (guides scene count & duration allocation)
            story_options: dict | None = None
            if request.duration:
                story_options = {"total_duration": request.duration}

            # 1. Agent 生成代码 / Agent generates code
            # 中文：手写代码模式（Ex_IDE）——直接采用调用方提供的手写 GDScript 与
            #      Content Graph，完全跳过 LLM 代码生成，token 与成本均为 0。
            # English: Hand-written code mode (Ex_IDE) — adopt caller-provided
            #          GDScript & Content Graph directly, skipping LLM codegen
            #          entirely; tokens & cost are both zero.
            gen_result: dict = {}
            if handwritten_files:
                from core_engine.schemas.content_graph import ContentGraph as _CG
                content_graph = _CG.model_validate(handwritten_graph or {})
                files = dict(handwritten_files)
                total_cost = 0.0
                gen_result = {"tokens": {"input": 0, "output": 0}}
                logger.info(
                    f"手写代码模式：{len(files)} 个文件，零 LLM 成本 / "
                    f"Hand-written mode: {len(files)} files, zero LLM cost"
                )
            else:
                # 中文：无手写代码且 LLM Agent 不可用（未配置 LLM）时给出明确报错，
                #      而非 AttributeError。
                # English: Raise a clear error when no hand-written code and the
                #          LLM agent is unavailable (no LLM configured), instead
                #          of a cryptic AttributeError.
                if self._agent is None:
                    raise ValueError(
                        "未配置 LLM 且未提供手写代码，无法生成 / "
                        "No LLM configured and no hand-written code provided"
                    )
                gen_result = await self._agent.generate(
                    prompt=request.prompt,
                    template_id=request.template_id,
                    output_modes=request.output_modes,
                    code_prompt=code_prompt,      # Pass 1 精炼提示词 / refined Pass 1 prompt
                    project_roles=request.llm_roles,
                    asset_refs=asset_refs,        # @Name 资产解析表 / asset refs table
                    story_options=story_options,  # 时长等生成选项 / duration & gen options
                )
                content_graph = gen_result["content_graph"]
                files = gen_result["files"]
                total_cost = gen_result.get("cost_cny", 0.0)

            # 1.2 降级 Content Graph 修复：用 Pass 1 场景分解重建 / Repair degraded graph
            # 中文：若 Agent 输出的 Content Graph 解析失败（弱模型常见），降级图仅含
            #      单场景无旁白，导致 TTS/字幕缺失。用 Pass 1 的场景分解重建图谱。
            # English: If agent's Content Graph parsing failed (common with weaker models),
            #          the fallback graph is a single scene without narration, losing TTS/
            #          subtitles. Rebuild it from Pass 1's scenes breakdown.
            if p1_scenes and len(content_graph.scenes) <= 1:
                has_narration = any(s.narration for s in content_graph.scenes)
                if not has_narration:
                    content_graph = self._rebuild_graph_from_scenes(
                        content_graph, p1_scenes, request.output_modes,
                    )
                    logger.info(
                        f"已用 Pass 1 场景分解重建 Content Graph（{len(content_graph.scenes)} 场景）/ "
                        f"Rebuilt Content Graph from Pass 1 scenes ({len(content_graph.scenes)} scenes)"
                    )

            # 更新项目的 content_graph / Update project content_graph
            await repo.update_project(
                project_id,
                content_graph=json.dumps(content_graph.model_dump(), ensure_ascii=False),
                status="generated",
            )

            # dry_run 模式：仅返回代码 / Dry run: code only
            if request.dry_run:
                await repo.update_render(render_id, status="done", progress=1.0,
                                         cost_cny=total_cost,
                                         completed_at=datetime.now().isoformat())
                return GenerateResult(
                    project_id=project_id, render_id=render_id,
                    content_graph=content_graph.model_dump(),
                    cost_cny=total_cost,
                    tokens=gen_result.get("tokens", {"input": 0, "output": 0}),
                )

            # 2. 创建 Godot 项目并测试修复 / Create Godot project & test/repair
            project_dir = str(get_projects_dir() / render_id)
            Path(project_dir).mkdir(parents=True, exist_ok=True)

            # 2.1 导出被引用的代码素材到 Godot 项目 / Export referenced code assets
            # 中文：LLM 代码会 preload("res://assets/characters/char_liubei.gd") 等
            #      代码素材，需要将素材真实写入项目目录，否则 preload 报错。
            # English: LLM code preloads code assets like
            #          res://assets/characters/char_liubei.gd; write them into the
            #          project directory or preload fails.
            exported = self._export_code_assets(project_dir, files)
            if exported:
                logger.info(f"已导出 {exported} 个代码素材到项目 / Exported {exported} code assets")

            res_w, res_h = get_resolution(request.resolution)
            await self._runner.create_project_godot(
                project_path=project_dir,
                name=f"g2v-{render_id[:8]}",
                resolution=(res_w, res_h),
                fps=request.fps,
            )

            # 中文：手写模式仅执行一轮"写入+测试"（max_attempts=1），任何错误只记
            #      日志、绝不触发 LLM 修复；常规模式走完整 3 轮修复闭环。
            # English: hand-written mode runs a single write+test round
            #          (max_attempts=1); errors are logged only, never triggering
            #          LLM repair. Normal mode runs the full 3-round repair loop.
            if handwritten_files:
                from core_engine.services.repair_loop import RepairLoop
                repair_loop = RepairLoop(self._agent, self._runner, max_attempts=1)
            else:
                repair_loop = create_repair_loop(agent=self._agent, runner=self._runner)
            repair_result = await repair_loop.run_with_repair(
                project_path=project_dir,
                files=files,
                test_scene="res://scenes/main.tscn",
                graph=content_graph,
            )
            await repo.update_render(render_id, status="testing", progress=0.5,
                                     repair_attempts=repair_result["attempts"])

            # 3. 双输出：视频 + 游戏 / Dual output: video + game
            video_path: str | None = None
            game_path: str | None = None
            play_url: str | None = None

            output_dir = get_outputs_dir() / render_id
            output_dir.mkdir(parents=True, exist_ok=True)

            if "video" in request.output_modes:
                await repo.update_render(render_id, status="rendering", progress=0.6)
                avi_path = str(output_dir / "raw.avi")
                # 中文：录制时长上限（优先 Content Graph 总时长，回退请求目标时长），
                #      截断 [10, 1800] 秒；用于 --quit-after 帧数上限，防脚本无退出
                #      逻辑导致无限录制。详见 VideoRecorder.record。
                # English: Recording duration cap (Content Graph total duration first,
                #          request target duration fallback), clamped to [10, 1800]s;
                #          drives the --quit-after frame cap against scripts without
                #          quit logic. See VideoRecorder.record.
                rec_cap = float(getattr(content_graph, "total_duration", 0) or 0)
                if rec_cap <= 0:
                    rec_cap = float(request.duration or 0)
                if rec_cap > 0:
                    rec_cap = min(max(rec_cap, 10.0), 1800.0)
                else:
                    rec_cap = None
                try:
                    await self._recorder.record(
                        project_path=project_dir,
                        output_path=avi_path,
                        resolution=request.resolution,
                        fps=request.fps,
                        max_duration=rec_cap,
                    )
                    video_path = avi_path
                except Exception as e:
                    logger.error(f"视频录制失败 / Video recording failed: {e}")

            if "game" in request.output_modes:
                try:
                    export_result = await self._exporter.export_web_to_outputs(
                        project_path=project_dir,
                        render_id=render_id,
                    )
                    game_path = export_result.get("output_dir")
                    play_url = export_result.get("play_url")
                except Exception as e:
                    logger.error(f"游戏导出失败 / Game export failed: {e}")

            # 4. 后期合成（视频）/ Post-process (video)
            await repo.update_render(render_id, status="postprocess", progress=0.85)
            if video_path and Path(video_path).exists():
                try:
                    video_path = await self._postprocess(
                        render_id, video_path, content_graph, request.lang or "zh",
                        render_options=request.render_options,
                    )
                except Exception as e:
                    logger.error(f"后期合成失败 / Post-process failed: {e}")

            # 5. 完成 / Done
            await repo.update_render(
                render_id, status="done", progress=1.0,
                video_path=video_path, game_path=game_path, play_url=play_url,
                cost_cny=total_cost,
                token_input=gen_result.get("tokens", {}).get("input", 0),
                token_output=gen_result.get("tokens", {}).get("output", 0),
                completed_at=datetime.now().isoformat(),
            )

            return GenerateResult(
                project_id=project_id, render_id=render_id,
                video_path=video_path, game_path=game_path, play_url=play_url,
                content_graph=content_graph.model_dump(),
                cost_cny=total_cost,
                tokens=gen_result.get("tokens", {"input": 0, "output": 0}),
            )
        except Game2VideoError:
            raise
        except Exception as e:
            raise from_exception(e) from e

    def _rebuild_graph_from_scenes(self, graph, scenes: list[dict], output_modes: list[str]):
        """用 Pass 1 场景分解重建 Content Graph / Rebuild Content Graph from Pass 1 scenes

        中文：Pass 1 的 scenes_breakdown 每项含 {name, summary, duration, narration}，
             据此重建含旁白的多场景图谱，保住 TTS 配音与字幕。
        English: Each Pass 1 scenes_breakdown item has {name, summary, duration, narration};
                 rebuilds a multi-scene graph with narration, preserving TTS & subtitles.
        """
        from core_engine.schemas.content_graph import Scene, CameraSpec

        new_scenes: list[Scene] = []
        for i, s in enumerate(scenes):
            new_scenes.append(Scene(
                id=f"scene_{i + 1}",
                name=str(s.get("name") or f"Scene {i + 1}")[:80],
                duration=float(s.get("duration") or 15.0),
                camera=CameraSpec(mode="follow"),
                narration=s.get("narration"),
            ))
        if not new_scenes:
            return graph
        graph.scenes = new_scenes
        graph.total_duration = sum(s.duration for s in new_scenes)
        graph.output_modes = list(output_modes)
        return graph

    def _export_code_assets(self, project_dir: str, files: dict[str, str]) -> int:
        """导出被引用的代码素材到 Godot 项目 / Export referenced code assets into project

        中文：扫描生成代码中 preload/load 的 res:// 路径，将 AssetManager 中
             匹配的代码素材（按文件名 = 素材 ID）写入项目对应位置；同时在
             assets/<id>.gd 规范位置写副本，兼容不同引用写法。
        English: Scans preload/load res:// paths in generated code and writes matching
                 AssetManager code assets (filename == asset id) into the project; also
                 writes canonical copies at assets/<id>.gd for varied reference styles.
        """
        import re
        from core_engine.services.asset_manager import get_asset_manager

        am = get_asset_manager()
        am._ensure_loaded()
        by_id = {a.get("id"): a for a in am._assets}

        # 收集代码中引用的 res://.../*.gd 路径 / Collect referenced res:// paths
        referenced: set[str] = set()
        pattern = re.compile(r'(?:preload|load)\("res://([^"]+\.gd)"\)')
        for code in files.values():
            for m in pattern.finditer(code):
                referenced.add(m.group(1))

        root = Path(project_dir)
        count = 0
        written: set[Path] = set()

        # 按引用路径精确导出 / Export at exact referenced paths
        for ref in referenced:
            stem = Path(ref).stem
            asset = by_id.get(stem)
            if not asset or asset.get("format") != "gdscript" or not asset.get("code"):
                continue
            target = root / ref
            if target in written or target.exists():
                continue  # LLM 已生成同路径文件则不覆盖 / Skip if LLM generated same path
            target.parent.mkdir(parents=True, exist_ok=True)
            target.write_text(asset["code"], encoding="utf-8")
            written.add(target)
            count += 1
            logger.info(f"导出代码素材 / Exported code asset: {stem} -> res://{ref}")

        # 规范位置副本 assets/<id>.gd / Canonical copies under assets/<id>.gd
        for aid, asset in by_id.items():
            if asset.get("format") != "gdscript" or not asset.get("code"):
                continue
            canon = root / "assets" / f"{aid}.gd"
            if canon in written or canon.exists():
                continue
            canon.parent.mkdir(parents=True, exist_ok=True)
            canon.write_text(asset["code"], encoding="utf-8")
            written.add(canon)
        return count

    async def _postprocess(
        self, render_id: str, avi_path: str, graph, lang: str = "zh",
        render_options: dict | None = None,
    ) -> str:
        """后期合成：TTS + 字幕 + BGM + 转码 / Post-process: TTS + subtitles + BGM + transcode

        中文：将原始 AVI 转为 MP4，合成 TTS 配音，烧录字幕（ASS 样式），
             可选叠加 BGM。若提供 render_options 则复用 API 管线的完整后期实现
        （TTS 引擎/语音/语速、字幕样式、BGM 混音、CRF 码率），否则走简化默认路径。
        English: Converts raw AVI to MP4, mixes TTS narration, burns subtitles (ASS style),
                 optional BGM. With render_options, reuses the API pipeline's full post-process
        (TTS engine/voice/rate, subtitle style, BGM mixing, CRF); otherwise simple defaults.
        """
        if render_options:
            # 复用 API 管线的完整后期实现 / Reuse API pipeline's full post-process
            from core_engine.api.renders import _postprocess_video
            return await _postprocess_video(
                render_id, avi_path, graph, lang=lang, render_options=render_options,
            )

        from core_engine.core.paths import get_outputs_dir
        from core_engine.services import postprocess, tts, subtitle

        output_dir = get_outputs_dir() / render_id
        output_dir.mkdir(parents=True, exist_ok=True)
        mp4_path = str(output_dir / "video.mp4")

        audio_path = None
        subtitle_path = None
        segments = []
        try:
            narration = await tts.generate_narration(graph, str(output_dir), lang=lang)
            audio_path = narration.get("audio_path")
            segments = narration.get("segments", [])
        except Exception as e:
            logger.warning(f"TTS 失败，跳过配音 / TTS failed, skip: {e}")

        if segments:
            try:
                subtitle_path = subtitle.generate_srt(
                    graph=graph, segments=segments,
                    output_path=str(output_dir / "subtitles.srt"),
                )
            except Exception as e:
                logger.warning(f"字幕失败，跳过 / Subtitle failed, skip: {e}")

        await postprocess.encode_video(
            avi_path=avi_path, output_mp4=mp4_path,
            audio_path=audio_path, subtitle_path=subtitle_path,
        )
        return mp4_path

    async def generate_stream(self, request: GenerateRequest) -> AsyncIterator[ProgressEvent]:
        """流式生成（嵌入式）/ Streaming generation (embedded)

        中文：yield 各阶段进度事件，最后 yield done/failed。
        English: Yields progress events per stage, last is done/failed.
        """
        self._ensure_services()
        yield ProgressEvent(stage="agent", progress=0.1, message="AI 生成代码中... / AI generating...")
        try:
            result = await self.generate(request)
            yield ProgressEvent(
                stage="done", progress=1.0,
                message="生成完成 / Generation complete",
                detail=f"video={result.video_path} game={result.game_path}",
            )
        except Exception as e:
            yield ProgressEvent(
                stage="failed", progress=0.0,
                message="生成失败 / Generation failed",
                detail=str(e),
            )

    async def generate_async(self, request: GenerateRequest) -> str:
        """异步生成（嵌入式）/ Async generation (embedded)

        中文：提交后台任务，立即返回 render_id。
        English: Submits background task, returns render_id immediately.
        """
        self._ensure_services()
        # 委托给 generate_stream 的后台执行 / Delegate to background execution of generate
        # 简化实现：直接调 generate 但不等待 / Simplified: call generate without awaiting
        import uuid
        from core_engine.db import repositories as repo

        project_id = str(uuid.uuid4())
        render_id = str(uuid.uuid4())
        await repo.create_project(
            project_id=project_id,
            name=request.name or request.prompt[:50],
            prompt=request.prompt,
            template_id=request.template_id,
        )
        await repo.create_render(
            render_id=render_id, project_id=project_id,
            output_modes=",".join(request.output_modes),
            resolution=request.resolution, fps=request.fps,
        )
        # 启动后台任务 / Start background task
        asyncio.create_task(self._run_in_background(render_id, request, project_id))
        return render_id

    async def _run_in_background(self, render_id: str, request: GenerateRequest, project_id: str) -> None:
        """后台执行生成任务 / Run generation in background

        中文：复用 generate_async 已创建的 project_id 和 render_id，确保客户端
             查询的 render_id 与实际任务一致。
        English: Reuses project_id and render_id created by generate_async, ensuring
                 the render_id returned to client matches the actual task.
        """
        try:
            # 传递已有的 project_id 和 render_id，避免 generate() 创建新记录
            # Pass existing IDs so generate() reuses them instead of creating new ones
            await self.generate(request, project_id=project_id, render_id=render_id)
        except Exception as e:
            logger.error(f"后台生成失败 / Background generation failed: {e}")
            from datetime import datetime
            from core_engine.db import repositories as repo
            await repo.update_render(
                render_id, status="failed", error_log=str(e),
                completed_at=datetime.now().isoformat(),
            )

    async def render_status(self, job_id: str) -> RenderStatus:
        """查询渲染状态（嵌入式）/ Query render status (embedded)"""
        from core_engine.db import repositories as repo
        render = await repo.get_render(job_id)
        if not render:
            from .exceptions import Game2VideoError
            raise Game2VideoError(detail=f"render not found: {job_id}")
        return RenderStatus(
            id=render["id"],
            status=render.get("status", "queued"),
            stage=render.get("stage"),
            progress=render.get("progress", 0.0),
            video_path=render.get("video_path"),
            game_path=render.get("game_path"),
            cost_cny=render.get("cost_cny"),
            error=render.get("error_log"),
            created_at=render.get("created_at", ""),
            completed_at=render.get("completed_at"),
        )

    async def render_cancel(self, job_id: str) -> bool:
        """取消渲染（嵌入式）/ Cancel render (embedded)"""
        from datetime import datetime
        from core_engine.db import repositories as repo
        await repo.update_render(
            job_id, status="failed", error_log="cancelled by user",
            completed_at=datetime.now().isoformat(),
        )
        return True

    async def list_projects(self, limit: int = 20) -> list[Project]:
        """列出项目（嵌入式）/ List projects (embedded)"""
        from core_engine.db import repositories as repo
        items, _ = await repo.list_projects(page=1, page_size=limit)
        return [Project.model_validate({
            "id": p["id"], "name": p.get("name", ""),
            "prompt": p.get("prompt", ""), "template_id": p.get("template_id"),
            "status": p.get("status", "active"),
            "created_at": p.get("created_at", ""),
        }) for p in items]

    async def search_assets(self, query: str, asset_type: str | None = None) -> list[Asset]:
        """搜索资产（嵌入式）/ Search assets (embedded)"""
        from core_engine.services.asset_manager import get_asset_manager
        am = get_asset_manager()
        results = am.search(query, asset_type=asset_type, limit=50)
        return [Asset.model_validate({
            "id": a.get("id", ""), "type": a.get("type", ""),
            "format": a.get("format", ""),
            "tags": a.get("tags", []),
            "license": a.get("license", "CC0"),
        }) for a in results]

    async def list_templates(self, category: str | None = None) -> list[Template]:
        """列出模板（嵌入式）/ List templates (embedded)"""
        from core_engine.services.template_manager import get_template_manager
        tm = get_template_manager()
        templates = tm.list_templates(category=category)
        return [Template.model_validate({
            "id": t.get("id", ""),
            "name": t.get("name", ""),
            "category": t.get("category", ""),
            "description": t.get("description", ""),
            "default_duration": t.get("default_duration", 30),
            "fill_points": t.get("fill_points", []),
        }) for t in templates]

    async def health_check(self) -> dict:
        """健康检查（嵌入式）/ Health check (embedded)"""
        from core_engine import __version__
        from core_engine.services.godot_runner import get_godot_runner
        from core_engine.core.paths import get_ffmpeg_bin
        import shutil

        runner = get_godot_runner()
        godot_ver = await runner.check_version()
        ffmpeg_ok = shutil.which(get_ffmpeg_bin()) is not None

        return {
            "status": "ok",
            "mode": "embedded",
            "version": __version__,
            "godot": {"available": godot_ver is not None, "version": godot_ver},
            "ffmpeg": {"available": ffmpeg_ok},
        }

    # ===== 渲染管理（扩展）/ Render management (extended) =====

    async def list_renders(
        self,
        project_id: str | None = None,
        status: str | None = None,
        limit: int = 20,
    ) -> list[RenderStatus]:
        """列出渲染任务（嵌入式）/ List renders (embedded)"""
        try:
            from core_engine.db import repositories as repo
            items, _ = await repo.list_renders(
                project_id=project_id,
                status=status,
                page=1,
                page_size=limit,
            )
            return [
                RenderStatus(
                    id=r.get("id", ""),
                    status=r.get("status", "queued"),
                    stage=r.get("stage"),
                    progress=r.get("progress", 0.0),
                    video_path=r.get("video_path"),
                    game_path=r.get("game_path"),
                    cost_cny=r.get("cost_cny"),
                    error=r.get("error_log"),
                    created_at=r.get("created_at", ""),
                    completed_at=r.get("completed_at"),
                )
                for r in items
            ]
        except Game2VideoError:
            raise
        except Exception as e:
            raise from_exception(e) from e

    async def get_render_result(self, render_id: str) -> dict:
        """获取渲染结果（嵌入式）/ Get render result (embedded)"""
        try:
            from core_engine.db import repositories as repo
            render = await repo.get_render(render_id)
            if not render:
                raise Game2VideoError(detail=f"render not found: {render_id}")
            project = await repo.get_project(render.get("project_id", ""))
            # content_graph 解析 / Parse content_graph JSON
            import json as _json
            graph = {}
            if project and project.get("content_graph"):
                try:
                    graph = _json.loads(project["content_graph"])
                except (ValueError, TypeError):
                    graph = {}
            return {
                "render_id": render_id,
                "project_id": render.get("project_id"),
                "status": render.get("status"),
                "video_path": render.get("video_path"),
                "game_path": render.get("game_path"),
                "play_url": render.get("play_url"),
                "cost_cny": render.get("cost_cny", 0.0),
                "token_input": render.get("token_input", 0),
                "token_output": render.get("token_output", 0),
                "content_graph": graph,
                "project": project or {},
            }
        except Game2VideoError:
            raise
        except Exception as e:
            raise from_exception(e) from e

    async def download_render(self, render_id: str, output_type: str = "video") -> str:
        """下载渲染产物（嵌入式）/ Download render artifact (embedded)

        中文：直接返回本地文件路径（嵌入式模式无需下载）。
        English: Returns the local file path directly (embedded mode needs no download).
        """
        try:
            import shutil
            from core_engine.core.paths import get_outputs_dir
            outputs_dir = get_outputs_dir() / render_id
            if output_type == "video":
                src = outputs_dir / "video.mp4"
            elif output_type == "game":
                src = outputs_dir / "game"
            else:
                src = outputs_dir / output_type
            if not src.exists():
                raise Game2VideoError(
                    detail=f"artifact not found: {src} (render_id={render_id}, type={output_type})"
                )
            # 复制到稳定的本地下载位置 / Copy to stable local download path
            dest = get_outputs_dir() / "downloads" / f"{render_id}_{src.name}"
            dest.parent.mkdir(parents=True, exist_ok=True)
            if src.is_file():
                shutil.copy2(src, dest)
            else:
                shutil.copytree(src, dest, dirs_exist_ok=True)
            return str(dest)
        except Game2VideoError:
            raise
        except Exception as e:
            raise from_exception(e) from e

    # ===== 项目管理（扩展）/ Project management (extended) =====

    async def get_project(self, project_id: str) -> Project:
        """获取项目详情（嵌入式）/ Get project details (embedded)"""
        try:
            from core_engine.db import repositories as repo
            p = await repo.get_project(project_id)
            if not p:
                raise Game2VideoError(detail=f"project not found: {project_id}")
            return Project.model_validate({
                "id": p.get("id", ""),
                "name": p.get("name", ""),
                "prompt": p.get("prompt", ""),
                "template_id": p.get("template_id"),
                "status": p.get("status", "active"),
                "created_at": p.get("created_at", ""),
            })
        except Game2VideoError:
            raise
        except Exception as e:
            raise from_exception(e) from e

    async def delete_project(self, project_id: str) -> bool:
        """删除项目（嵌入式）/ Delete project (embedded)"""
        try:
            from core_engine.db import repositories as repo
            return await repo.delete_project(project_id)
        except Game2VideoError:
            raise
        except Exception as e:
            raise from_exception(e) from e

    async def copy_project(self, project_id: str) -> Project:
        """复制项目（嵌入式）/ Copy project (embedded)"""
        try:
            import uuid
            from core_engine.db import repositories as repo
            new_id = str(uuid.uuid4())
            new_name = f"Copy of {project_id[:8]}"
            new_proj = await repo.copy_project(project_id, new_id, new_name)
            if not new_proj:
                raise Game2VideoError(detail=f"project not found: {project_id}")
            return Project.model_validate({
                "id": new_proj.get("id", ""),
                "name": new_proj.get("name", ""),
                "prompt": new_proj.get("prompt", ""),
                "template_id": new_proj.get("template_id"),
                "status": new_proj.get("status", "active"),
                "created_at": new_proj.get("created_at", ""),
            })
        except Game2VideoError:
            raise
        except Exception as e:
            raise from_exception(e) from e

    # ===== TTS 管理 / TTS management =====

    async def list_tts_engines(self) -> list[dict]:
        """列出 TTS 引擎（嵌入式）/ List TTS engines (embedded)"""
        try:
            from core_engine.services.tts.manager import list_engines
            return list_engines()
        except Exception as e:
            raise from_exception(e) from e

    async def list_tts_voices(self, engine: str, lang: str | None = None) -> list[dict]:
        """列出 TTS 语音（嵌入式）/ List TTS voices (embedded)"""
        try:
            from core_engine.services.tts.voices import get_voices_for_engine
            voices = await get_voices_for_engine(engine, lang=lang)
            return [
                {
                    "name": v.name,
                    "display_name": v.display_name,
                    "lang": v.lang,
                    "gender": v.gender,
                    "engine": v.engine,
                    "preview_url": v.preview_url,
                }
                for v in voices
            ]
        except Exception as e:
            raise from_exception(e) from e

    async def tts_preview(
        self,
        text: str,
        engine: str | None = None,
        voice: str | None = None,
    ) -> dict:
        """TTS 预览（嵌入式）/ TTS preview (embedded)"""
        try:
            import uuid
            from core_engine.core.paths import get_outputs_dir
            from core_engine.services.tts.manager import get_tts_engine
            eng = get_tts_engine(engine)
            out_path = str(get_outputs_dir() / "tts_preview" / f"{uuid.uuid4().hex}.mp3")
            from pathlib import Path
            Path(out_path).parent.mkdir(parents=True, exist_ok=True)
            result = await eng.synthesize(text=text, output_path=out_path, voice=voice)
            return {
                "path": result.path,
                "duration": result.duration,
                "engine": result.engine,
                "voice": result.voice,
                "sample_rate": result.sample_rate,
            }
        except Exception as e:
            raise from_exception(e) from e

    # ===== BGM 管理 / BGM management =====

    async def list_bgm(
        self,
        source: str = "all",
        category: str | None = None,
    ) -> list[dict]:
        """列出 BGM（嵌入式）/ List BGM (embedded)"""
        try:
            from core_engine.services.bgm_manager import get_bgm_manager
            return get_bgm_manager().list_bgm(source=source, category=category)
        except Exception as e:
            raise from_exception(e) from e

    async def import_bgm(
        self,
        file_path: str,
        name: str,
        category: str = "",
    ) -> dict:
        """导入自定义 BGM（嵌入式）/ Import custom BGM (embedded)"""
        try:
            from core_engine.services.bgm_manager import get_bgm_manager
            return get_bgm_manager().add_custom_bgm(
                source_path=file_path,
                name=name,
                category=category or "general",
            )
        except Exception as e:
            raise from_exception(e) from e

    async def delete_bgm(self, bgm_id: str) -> bool:
        """删除 BGM（嵌入式）/ Delete BGM (embedded)"""
        try:
            from core_engine.services.bgm_manager import get_bgm_manager
            return get_bgm_manager().remove_bgm(bgm_id)
        except Exception as e:
            raise from_exception(e) from e

    # ===== Skill 管理 / Skill management =====

    async def list_skills(self, category: str | None = None) -> list[dict]:
        """列出 Skills（嵌入式）/ List skills (embedded)"""
        try:
            from core_engine.services.skill_registry import get_skill_registry
            return get_skill_registry().list_skills(category=category)
        except Exception as e:
            raise from_exception(e) from e

    async def delete_skill(self, name: str) -> bool:
        """删除 Skill（嵌入式）/ Delete skill (embedded)"""
        try:
            from core_engine.services.skill_registry import get_skill_registry
            return get_skill_registry().delete_custom_skill(name)
        except Exception as e:
            raise from_exception(e) from e

    # ===== 资源下载 / Resource download =====

    async def download_runtime(self, target: str = "all", force: bool = False) -> str:
        """下载运行时（嵌入式）/ Download runtime (embedded)"""
        try:
            from core_engine.services.download_runner import create_download_task
            args: list[str] = []
            if target == "godot":
                args.append("--godot")
            elif target == "ffmpeg":
                args.append("--ffmpeg")
            elif target == "all":
                args.append("--all")
            if force:
                args.append("--force")
            return create_download_task("download_runtimes", args)
        except Exception as e:
            raise from_exception(e) from e

    async def download_bgm_library(
        self,
        source: str = "all",
        category: str = "all",
        dry_run: bool = False,
    ) -> str:
        """下载 BGM 库（嵌入式）/ Download BGM library (embedded)"""
        try:
            from core_engine.services.download_runner import create_download_task
            args: list[str] = []
            if source and source != "all":
                args.extend(["--source", source])
            if category and category != "all":
                args.extend(["--category", category])
            if dry_run:
                args.append("--dry-run")
            return create_download_task("download_bgm", args)
        except Exception as e:
            raise from_exception(e) from e

    async def list_asset_sources(self) -> dict:
        """列出可下载资产源（嵌入式）/ List downloadable asset sources (embedded)"""
        try:
            import json
            from core_engine.core.paths import get_assets_dir
            assets_dir = get_assets_dir()
            result: dict = {"assets": [], "bgm": []}
            asset_sources = assets_dir / "asset_sources.json"
            if asset_sources.exists():
                try:
                    result["assets"] = json.loads(asset_sources.read_text(encoding="utf-8"))
                except (ValueError, OSError):
                    result["assets"] = []
            bgm_sources = assets_dir / "bgm" / "bgm_sources.json"
            if bgm_sources.exists():
                try:
                    result["bgm"] = json.loads(bgm_sources.read_text(encoding="utf-8"))
                except (ValueError, OSError):
                    result["bgm"] = []
            return result
        except Exception as e:
            raise from_exception(e) from e

    # ===== 分发 / Distribution =====

    async def export_jianying_draft(
        self,
        render_id: str,
        title: str | None = None,
    ) -> dict:
        """导出剪映草稿（嵌入式）/ Export JianYing draft (embedded)"""
        try:
            import json
            from core_engine.core.paths import get_outputs_dir
            from core_engine.db import repositories as repo
            from core_engine.schemas.content_graph import ContentGraph
            from core_engine.services.jianying_exporter import export_to_jianying_draft

            render = await repo.get_render(render_id)
            if not render:
                raise Game2VideoError(detail=f"render not found: {render_id}")
            project = await repo.get_project(render.get("project_id", ""))
            graph_raw = {}
            if project and project.get("content_graph"):
                try:
                    graph_raw = json.loads(project["content_graph"])
                except (ValueError, TypeError):
                    graph_raw = {}
            graph = ContentGraph.model_validate(graph_raw) if graph_raw else None
            video_path = render.get("video_path") or ""
            if not video_path:
                raise Game2VideoError(detail=f"render has no video: {render_id}")
            output_dir = get_outputs_dir() / render_id / "jianying_draft"
            return export_to_jianying_draft(
                render_id=render_id,
                video_path=video_path,
                graph=graph,
                output_dir=output_dir,
                title=title,
            )
        except Game2VideoError:
            raise
        except Exception as e:
            raise from_exception(e) from e

    async def list_publish_platforms(self) -> list[dict]:
        """列出发布平台（嵌入式）/ List publishing platforms (embedded)"""
        try:
            from core_engine.services.platform_publisher import list_platforms
            return list_platforms()
        except Exception as e:
            raise from_exception(e) from e

    async def build_publish_url(
        self,
        platform: str,
        render_id: str,
        title: str | None = None,
        description: str | None = None,
        tags: list[str] | None = None,
    ) -> dict:
        """构建发布 URL（嵌入式）/ Build publish URL (embedded)"""
        try:
            from core_engine.services.platform_publisher import build_publish_url as _build
            # 中文：后端签名不接受 render_id，此处仅记录到响应中以保持 SDK 一致性
            # English: Backend has no render_id param; recorded in response for SDK consistency
            result = _build(
                platform_id=platform,
                title=title,
                description=description,
                tags=tags,
            )
            result["render_id"] = render_id
            return result
        except Exception as e:
            raise from_exception(e) from e

    # ===== 语音克隆 / Voice cloning =====

    async def get_voice_clone_status(self) -> dict:
        """获取语音克隆后端状态（嵌入式）/ Get voice clone backend status (embedded)"""
        try:
            from core_engine.services.voice_clone import detect_cloning_backend
            return detect_cloning_backend()
        except Exception as e:
            raise from_exception(e) from e

    async def list_cloned_voices(self) -> list[dict]:
        """列出克隆音色（嵌入式）/ List cloned voices (embedded)"""
        try:
            from core_engine.services.voice_clone import list_cloned_voices
            return list_cloned_voices()
        except Exception as e:
            raise from_exception(e) from e

    async def upload_reference_audio(
        self,
        file_path: str,
        voice_name: str,
        description: str = "",
    ) -> dict:
        """上传参考音频（嵌入式）/ Upload reference audio (embedded)"""
        try:
            from core_engine.services.voice_clone import upload_reference_audio
            return upload_reference_audio(
                source_path=file_path,
                voice_name=voice_name,
                description=description,
            )
        except Exception as e:
            raise from_exception(e) from e

    async def delete_cloned_voice(self, voice_id: str) -> bool:
        """删除克隆音色（嵌入式）/ Delete cloned voice (embedded)"""
        try:
            from core_engine.services.voice_clone import delete_cloned_voice
            return delete_cloned_voice(voice_id)
        except Exception as e:
            raise from_exception(e) from e

    # ===== LLM 配置（扩展）/ LLM configuration (extended) =====

    async def list_llm_catalog(self) -> list[dict]:
        """列出 LLM Provider 目录（嵌入式）/ List LLM provider catalog (embedded)"""
        try:
            from core_engine.services.llm.catalog import list_providers_catalog
            return list_providers_catalog()
        except Exception as e:
            raise from_exception(e) from e

    async def get_llm_roles(self) -> dict:
        """获取 LLM 角色映射（嵌入式）/ Get LLM role mapping (embedded)"""
        try:
            from core_engine.core.config import get_config
            return dict(get_config().llm.roles)
        except Exception as e:
            raise from_exception(e) from e

    async def set_llm_roles(self, roles: dict[str, str]) -> dict:
        """设置 LLM 角色映射（嵌入式）/ Set LLM role mapping (embedded)"""
        try:
            from core_engine.core.config import get_config, save_config
            cfg = get_config()
            # 中文：Pydantic v2 BaseModel 可变字段直接赋值后整体保存
            # English: Pydantic v2 model allows direct assignment then full save
            cfg.llm.roles = dict(roles)
            save_config(cfg)
            return dict(cfg.llm.roles)
        except Exception as e:
            raise from_exception(e) from e

    # ===== 模板（扩展）/ Templates (extended) =====

    async def get_template(self, template_id: str) -> dict:
        """获取模板详情（嵌入式）/ Get template details (embedded)"""
        try:
            from core_engine.services.template_manager import get_template_manager
            tpl = get_template_manager().get(template_id)
            if not tpl:
                raise Game2VideoError(detail=f"template not found: {template_id}")
            result = dict(tpl)
            # 去除内部字段 / Strip internal fields
            result.pop("_dir", None)
            return result
        except Game2VideoError:
            raise
        except Exception as e:
            raise from_exception(e) from e

    async def list_template_categories(self) -> list[str]:
        """列出模板分类（嵌入式）/ List template categories (embedded)"""
        try:
            from core_engine.services.template_manager import get_template_manager
            return get_template_manager().list_categories()
        except Exception as e:
            raise from_exception(e) from e


# ============================================================================
# 远程客户端 / Remote Client
# ============================================================================

class RemoteClient(BaseClient):
    """远程客户端 / Remote client

    通过 HTTP 调用运行中的 game2video 服务（本机或远程）。
    Calls a running game2video service via HTTP (local or remote).

    特点 / Characteristics:
        - 适合 CI/CD、远程服务器、多用户共享 / For CI/CD, remote servers, multi-user
        - 需要 game2video serve 启动服务端 / Requires `game2video serve` to start server
        - 所有调用经 HTTP，有网络开销 / All calls via HTTP, with network overhead
    """

    def __init__(self, base_url: str, api_key: str | None = None, timeout: float = 600.0):
        """初始化远程客户端 / Initialize remote client

        Args:
            base_url: 服务端 URL（如 "http://localhost:7878"）/ Server URL
            api_key: 认证密钥，None 表示无认证 / Auth key, None = no auth
            timeout: 请求超时秒数（生成可能较久，默认 600s）
                     Request timeout (generation may take long, default 600s)
        """
        self._base_url = base_url.rstrip("/")
        headers = {}
        if api_key:
            headers["Authorization"] = f"Bearer {api_key}"

        self._http = httpx.AsyncClient(
            base_url=self._base_url,
            headers=headers,
            timeout=timeout,
        )

    async def generate(self, request: GenerateRequest) -> GenerateResult:
        """同步生成（远程）/ Synchronous generation (remote)

        中文：先创建项目，再提交渲染任务，轮询直到完成，最后获取结果。
        English: Creates project, submits render, polls until done, fetches result.
        """
        try:
            # 1. 创建项目 / Create project
            proj_name = request.name or request.prompt[:50]
            r = await self._http.post("/api/projects", json={
                "name": proj_name,
                "prompt": request.prompt,
                "template_id": request.template_id,
            })
            r.raise_for_status()
            project_id = r.json()["id"]

            # 2. 提交渲染任务 / Submit render task
            render_body = {
                "project_id": project_id,
                "output_modes": request.output_modes,
                "resolution": request.resolution,
                "fps": request.fps,
                "lang": request.lang,
                "dry_run": request.dry_run,
            }
            r = await self._http.post("/api/renders", json=render_body)
            r.raise_for_status()
            job_id = r.json()["render_id"]

            # 3. 轮询直到完成 / Poll until done
            while True:
                status = await self.render_status(job_id)
                if status.status == "done":
                    # 4. 获取结果 / Fetch result
                    r2 = await self._http.get(f"/api/renders/{job_id}/result")
                    r2.raise_for_status()
                    result_data = r2.json()
                    return GenerateResult(
                        project_id=project_id,
                        render_id=job_id,
                        video_path=status.video_path,
                        game_path=status.game_path,
                        play_url=result_data.get("play_url"),
                        content_graph=result_data.get("content_graph", {}) or
                                       (result_data.get("project", {}) or {}).get("content_graph", {})
                                       or {},
                        cost_cny=status.cost_cny or 0.0,
                        tokens={
                            "input": result_data.get("token_input", 0),
                            "output": result_data.get("token_output", 0),
                        },
                    )
                if status.status == "failed":
                    raise Game2VideoError(detail=status.error or "render failed")
                await asyncio.sleep(2)
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def generate_stream(self, request: GenerateRequest) -> AsyncIterator[ProgressEvent]:
        """流式生成（远程，SSE）/ Streaming generation (remote, SSE)

        中文：先创建项目并提交渲染任务获取 render_id，再 GET SSE 端点订阅进度。
        English: Create project, submit render for render_id, then GET SSE for progress.
        """
        try:
            # 1. 创建项目 / Create project
            proj_name = request.name or request.prompt[:50]
            r = await self._http.post("/api/projects", json={
                "name": proj_name,
                "prompt": request.prompt,
                "template_id": request.template_id,
            })
            r.raise_for_status()
            project_id = r.json()["id"]

            # 2. 提交渲染任务 / Submit render task
            render_body = {
                "project_id": project_id,
                "output_modes": request.output_modes,
                "resolution": request.resolution,
                "fps": request.fps,
                "lang": request.lang,
                "dry_run": request.dry_run,
            }
            r = await self._http.post("/api/renders", json=render_body)
            r.raise_for_status()
            render_id = r.json()["render_id"]

            # 3. 订阅 SSE 进度 / Subscribe to SSE progress
            async with self._http.stream("GET", f"/api/renders/{render_id}/events") as response:
                response.raise_for_status()
                event_data = ""
                event_type = ""
                async for line in response.aiter_lines():
                    if line.startswith("event: "):
                        event_type = line[7:].strip()
                    elif line.startswith("data: "):
                        event_data = line[6:]
                    elif line == "" and event_data and event_type == "progress":
                        evt = ProgressEvent.model_validate_json(event_data)
                        yield evt
                        event_data = ""
                        event_type = ""
                        if evt.stage in ("done", "failed"):
                            return
                    elif line == "":
                        event_data = ""
                        event_type = ""
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def generate_async(self, request: GenerateRequest) -> str:
        """异步生成（远程）/ Async generation (remote)

        中文：创建项目并提交异步渲染任务，立即返回 render_id。
        English: Creates project and submits async render, returns render_id immediately.
        """
        try:
            # 1. 创建项目 / Create project
            proj_name = request.name or request.prompt[:50]
            r = await self._http.post("/api/projects", json={
                "name": proj_name,
                "prompt": request.prompt,
                "template_id": request.template_id,
            })
            r.raise_for_status()
            project_id = r.json()["id"]

            # 2. 提交渲染任务 / Submit render task
            render_body = {
                "project_id": project_id,
                "output_modes": request.output_modes,
                "resolution": request.resolution,
                "fps": request.fps,
                "lang": request.lang,
                "dry_run": request.dry_run,
            }
            r = await self._http.post("/api/renders", json=render_body)
            r.raise_for_status()
            return r.json()["render_id"]
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def render_status(self, job_id: str) -> RenderStatus:
        """查询渲染状态（远程）/ Query render status (remote)"""
        try:
            r = await self._http.get(f"/api/renders/{job_id}")
            r.raise_for_status()
            data = r.json()
            return RenderStatus(
                id=data.get("id", job_id),
                status=data.get("status", "queued"),
                stage=data.get("stage"),
                progress=data.get("progress", 0.0),
                video_path=data.get("video_path"),
                game_path=data.get("game_path"),
                cost_cny=data.get("cost_cny"),
                error=data.get("error_log"),
                created_at=data.get("created_at", ""),
                completed_at=data.get("completed_at"),
            )
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def render_cancel(self, job_id: str) -> bool:
        """取消渲染（远程）/ Cancel render (remote)"""
        try:
            r = await self._http.post(f"/api/renders/{job_id}/cancel")
            r.raise_for_status()
            return True
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def list_projects(self, limit: int = 20) -> list[Project]:
        """列出项目（远程）/ List projects (remote)"""
        try:
            r = await self._http.get("/api/projects", params={"page_size": limit})
            r.raise_for_status()
            items = r.json().get("items", [])
            return [Project.model_validate(p) for p in items]
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def search_assets(self, query: str, asset_type: str | None = None) -> list[Asset]:
        """搜索资产（远程）/ Search assets (remote)"""
        try:
            params = {"q": query}
            if asset_type:
                params["type"] = asset_type
            r = await self._http.get("/api/assets", params=params)
            r.raise_for_status()
            items = r.json().get("items", [])
            return [Asset.model_validate(a) for a in items]
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def list_templates(self, category: str | None = None) -> list[Template]:
        """列出模板（远程）/ List templates (remote)"""
        try:
            params = {}
            if category:
                params["category"] = category
            r = await self._http.get("/api/templates", params=params)
            r.raise_for_status()
            items = r.json().get("items", [])
            return [Template.model_validate(t) for t in items]
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def health_check(self) -> dict:
        """健康检查（远程）/ Health check (remote)"""
        try:
            r = await self._http.get("/api/health")
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    # ===== 渲染管理（扩展）/ Render management (extended) =====

    async def list_renders(
        self,
        project_id: str | None = None,
        status: str | None = None,
        limit: int = 20,
    ) -> list[RenderStatus]:
        """列出渲染任务（远程）/ List renders (remote)"""
        try:
            params: dict = {"page_size": limit}
            if project_id:
                params["project_id"] = project_id
            if status:
                params["status"] = status
            r = await self._http.get("/api/renders", params=params)
            r.raise_for_status()
            items = r.json().get("items", [])
            return [
                RenderStatus(
                    id=it.get("id", ""),
                    status=it.get("status", "queued"),
                    stage=it.get("stage"),
                    progress=it.get("progress", 0.0),
                    video_path=it.get("video_path"),
                    game_path=it.get("game_path"),
                    cost_cny=it.get("cost_cny"),
                    error=it.get("error_log"),
                    created_at=it.get("created_at", ""),
                    completed_at=it.get("completed_at"),
                )
                for it in items
            ]
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def get_render_result(self, render_id: str) -> dict:
        """获取渲染结果（远程）/ Get render result (remote)"""
        try:
            r = await self._http.get(f"/api/renders/{render_id}/result")
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def download_render(self, render_id: str, output_type: str = "video") -> str:
        """下载渲染产物（远程）/ Download render artifact (remote)

        中文：先 GET /api/renders/{id}/result 获取产物路径，然后下载二进制到本地。
        English: GETs /api/renders/{id}/result for artifact path, then downloads binary.
        """
        try:
            import uuid
            from pathlib import Path
            from core_engine.core.paths import get_outputs_dir  # noqa: F401  (可选依赖)
            # 1. 获取结果信息（取 video_path 或 play_url）/ Fetch result info
            r = await self._http.get(f"/api/renders/{render_id}/result")
            r.raise_for_status()
            data = r.json()
            # 2. 下载二进制（远程服务通过 /play/{render_id}/{file} 暴露）
            filename = "video.mp4" if output_type == "video" else output_type
            dl = await self._http.get(f"/play/{render_id}/{filename}")
            dl.raise_for_status()
            # 3. 写入本地（尽量用 outputs/downloads，否则用 /tmp）
            try:
                from core_engine.core.paths import get_outputs_dir as _god
                dest_dir = _god() / "downloads"
            except Exception:
                dest_dir = Path("/tmp") / "game2video_downloads"
            dest_dir.mkdir(parents=True, exist_ok=True)
            dest = dest_dir / f"{render_id}_{uuid.uuid4().hex[:8]}_{filename}"
            dest.write_bytes(dl.content)
            data["local_path"] = str(dest)
            return str(dest)
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    # ===== 项目管理（扩展）/ Project management (extended) =====

    async def get_project(self, project_id: str) -> Project:
        """获取项目详情（远程）/ Get project details (remote)"""
        try:
            r = await self._http.get(f"/api/projects/{project_id}")
            r.raise_for_status()
            return Project.model_validate(r.json())
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def delete_project(self, project_id: str) -> bool:
        """删除项目（远程）/ Delete project (remote)"""
        try:
            r = await self._http.delete(f"/api/projects/{project_id}")
            r.raise_for_status()
            return True
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def copy_project(self, project_id: str) -> Project:
        """复制项目（远程）/ Copy project (remote)"""
        try:
            r = await self._http.post(f"/api/projects/{project_id}/copy")
            r.raise_for_status()
            return Project.model_validate(r.json())
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    # ===== TTS 管理 / TTS management =====

    async def list_tts_engines(self) -> list[dict]:
        """列出 TTS 引擎（远程）/ List TTS engines (remote)"""
        try:
            r = await self._http.get("/api/tts/engines")
            r.raise_for_status()
            return r.json().get("items", r.json()) if isinstance(r.json(), (dict, list)) else []
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def list_tts_voices(self, engine: str, lang: str | None = None) -> list[dict]:
        """列出 TTS 语音（远程）/ List TTS voices (remote)"""
        try:
            params: dict = {}
            if lang:
                params["lang"] = lang
            r = await self._http.get(f"/api/tts/voices/{engine}", params=params)
            r.raise_for_status()
            data = r.json()
            if isinstance(data, dict):
                return data.get("items", [])
            return data
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def tts_preview(
        self,
        text: str,
        engine: str | None = None,
        voice: str | None = None,
    ) -> dict:
        """TTS 预览（远程）/ TTS preview (remote)"""
        try:
            payload: dict = {"text": text}
            if engine:
                payload["engine"] = engine
            if voice:
                payload["voice"] = voice
            r = await self._http.post("/api/tts/preview", json=payload)
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    # ===== BGM 管理 / BGM management =====

    async def list_bgm(
        self,
        source: str = "all",
        category: str | None = None,
    ) -> list[dict]:
        """列出 BGM（远程）/ List BGM (remote)"""
        try:
            params: dict = {"source": source}
            if category:
                params["category"] = category
            r = await self._http.get("/api/bgm", params=params)
            r.raise_for_status()
            data = r.json()
            if isinstance(data, dict):
                return data.get("items", [])
            return data
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def import_bgm(
        self,
        file_path: str,
        name: str,
        category: str = "",
    ) -> dict:
        """导入自定义 BGM（远程）/ Import custom BGM (remote)"""
        try:
            from pathlib import Path
            p = Path(file_path)
            with open(p, "rb") as f:
                files = {"file": (p.name, f)}
                data: dict = {"name": name}
                if category:
                    data["category"] = category
                r = await self._http.post(
                    "/api/bgm/upload",
                    files=files,
                    data=data,
                )
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def delete_bgm(self, bgm_id: str) -> bool:
        """删除 BGM（远程）/ Delete BGM (remote)"""
        try:
            r = await self._http.delete(f"/api/bgm/{bgm_id}")
            r.raise_for_status()
            return True
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    # ===== Skill 管理 / Skill management =====

    async def list_skills(self, category: str | None = None) -> list[dict]:
        """列出 Skills（远程）/ List skills (remote)"""
        try:
            params: dict = {}
            if category:
                params["category"] = category
            r = await self._http.get("/api/skills", params=params)
            r.raise_for_status()
            data = r.json()
            if isinstance(data, dict):
                return data.get("items", [])
            return data
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def delete_skill(self, name: str) -> bool:
        """删除 Skill（远程）/ Delete skill (remote)"""
        try:
            r = await self._http.delete(f"/api/skills/{name}")
            r.raise_for_status()
            return True
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    # ===== 资源下载 / Resource download =====

    async def download_runtime(self, target: str = "all", force: bool = False) -> str:
        """下载运行时（远程）/ Download runtime (remote)"""
        try:
            payload: dict = {"target": target, "force": force}
            r = await self._http.post("/api/resources/runtime/download", json=payload)
            r.raise_for_status()
            return r.json().get("task_id", "")
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def download_bgm_library(
        self,
        source: str = "all",
        category: str = "all",
        dry_run: bool = False,
    ) -> str:
        """下载 BGM 库（远程）/ Download BGM library (remote)"""
        try:
            payload: dict = {"source": source, "category": category, "dry_run": dry_run}
            r = await self._http.post("/api/resources/bgm/download", json=payload)
            r.raise_for_status()
            return r.json().get("task_id", "")
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def list_asset_sources(self) -> dict:
        """列出可下载资产源（远程）/ List downloadable asset sources (remote)"""
        try:
            r = await self._http.get("/api/resources/asset-sources")
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    # ===== 分发 / Distribution =====

    async def export_jianying_draft(
        self,
        render_id: str,
        title: str | None = None,
    ) -> dict:
        """导出剪映草稿（远程）/ Export JianYing draft (remote)"""
        try:
            payload: dict = {"render_id": render_id}
            if title:
                payload["title"] = title
            r = await self._http.post("/api/distribution/jianying/export", json=payload)
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def list_publish_platforms(self) -> list[dict]:
        """列出发布平台（远程）/ List publishing platforms (remote)"""
        try:
            r = await self._http.get("/api/distribution/platforms")
            r.raise_for_status()
            data = r.json()
            if isinstance(data, dict):
                return data.get("items", [])
            return data
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def build_publish_url(
        self,
        platform: str,
        render_id: str,
        title: str | None = None,
        description: str | None = None,
        tags: list[str] | None = None,
    ) -> dict:
        """构建发布 URL（远程）/ Build publish URL (remote)"""
        try:
            payload: dict = {
                "platform": platform,
                "render_id": render_id,
            }
            if title is not None:
                payload["title"] = title
            if description is not None:
                payload["description"] = description
            if tags is not None:
                payload["tags"] = tags
            r = await self._http.post("/api/distribution/publish", json=payload)
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    # ===== 语音克隆 / Voice cloning =====

    async def get_voice_clone_status(self) -> dict:
        """获取语音克隆后端状态（远程）/ Get voice clone backend status (remote)"""
        try:
            r = await self._http.get("/api/voice-clone/status")
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def list_cloned_voices(self) -> list[dict]:
        """列出克隆音色（远程）/ List cloned voices (remote)"""
        try:
            r = await self._http.get("/api/voice-clone/voices")
            r.raise_for_status()
            data = r.json()
            if isinstance(data, dict):
                return data.get("items", data.get("voices", []))
            return data
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def upload_reference_audio(
        self,
        file_path: str,
        voice_name: str,
        description: str = "",
    ) -> dict:
        """上传参考音频（远程）/ Upload reference audio (remote)"""
        try:
            from pathlib import Path
            p = Path(file_path)
            with open(p, "rb") as f:
                files = {"file": (p.name, f)}
                data: dict = {"voice_name": voice_name}
                if description:
                    data["description"] = description
                r = await self._http.post(
                    "/api/voice-clone/voices",
                    files=files,
                    data=data,
                )
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def delete_cloned_voice(self, voice_id: str) -> bool:
        """删除克隆音色（远程）/ Delete cloned voice (remote)"""
        try:
            r = await self._http.delete(f"/api/voice-clone/voices/{voice_id}")
            r.raise_for_status()
            return True
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    # ===== LLM 配置（扩展）/ LLM configuration (extended) =====

    async def list_llm_catalog(self) -> list[dict]:
        """列出 LLM Provider 目录（远程）/ List LLM provider catalog (remote)"""
        try:
            r = await self._http.get("/api/settings/llm/catalog")
            r.raise_for_status()
            data = r.json()
            if isinstance(data, dict):
                return data.get("items", [])
            return data
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def get_llm_roles(self) -> dict:
        """获取 LLM 角色映射（远程）/ Get LLM role mapping (remote)"""
        try:
            r = await self._http.get("/api/settings/llm/roles")
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def set_llm_roles(self, roles: dict[str, str]) -> dict:
        """设置 LLM 角色映射（远程）/ Set LLM role mapping (remote)"""
        try:
            r = await self._http.patch("/api/settings/llm/roles", json={"roles": roles})
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    # ===== 模板（扩展）/ Templates (extended) =====

    async def get_template(self, template_id: str) -> dict:
        """获取模板详情（远程）/ Get template details (remote)"""
        try:
            r = await self._http.get(f"/api/templates/{template_id}")
            r.raise_for_status()
            return r.json()
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def list_template_categories(self) -> list[str]:
        """列出模板分类（远程）/ List template categories (remote)"""
        try:
            r = await self._http.get("/api/templates/categories")
            r.raise_for_status()
            data = r.json()
            if isinstance(data, dict):
                return data.get("categories", [])
            return data
        except httpx.HTTPError as e:
            raise NetworkError(detail=str(e)) from e

    async def aclose(self) -> None:
        """关闭 HTTP 客户端 / Close HTTP client"""
        await self._http.aclose()


# ============================================================================
# 工厂入口 / Factory Entry
# ============================================================================

class Client:
    """客户端工厂入口 / Client factory entry

    提供静态方法创建不同形态的客户端。
    Provides static methods to create clients of different forms.

    Usage:
        # 嵌入式 / Embedded
        async with Client.embedded() as client:
            result = await client.generate(req)

        # 远程 / Remote
        async with Client.remote("http://localhost:7878") as client:
            result = await client.generate(req)

        # 自动选择 / Auto
        async with Client.auto(remote_url="http://...") as client:
            ...
    """

    @staticmethod
    def embedded(config_path: str | None = None) -> EmbeddedClient:
        """创建嵌入式客户端 / Create embedded client

        Args:
            config_path: 配置文件路径，None 用默认 / Config path, None = default

        Returns:
            EmbeddedClient 实例 / EmbeddedClient instance
        """
        return EmbeddedClient(config_path=config_path)

    @staticmethod
    def remote(base_url: str, api_key: str | None = None, timeout: float = 600.0) -> RemoteClient:
        """创建远程客户端 / Create remote client

        Args:
            base_url: 服务端 URL / Server URL
            api_key: 认证密钥 / Auth key
            timeout: 超时秒数 / Timeout seconds

        Returns:
            RemoteClient 实例 / RemoteClient instance
        """
        return RemoteClient(base_url=base_url, api_key=api_key, timeout=timeout)

    @staticmethod
    def auto(
        remote_url: str | None = None,
        config_path: str | None = None,
        api_key: str | None = None,
    ) -> BaseClient:
        """自动选择客户端 / Auto-select client

        指定 remote_url 则用远程，否则用嵌入式。
        Uses remote if remote_url specified, otherwise embedded.

        Args:
            remote_url: 远程服务 URL，None 则用嵌入式 / Remote URL, None = embedded
            config_path: 嵌入式模式的配置文件 / Config path for embedded mode
            api_key: 远程模式认证密钥 / Auth key for remote mode

        Returns:
            BaseClient 实例 / BaseClient instance
        """
        if remote_url:
            return RemoteClient(base_url=remote_url, api_key=api_key)
        return EmbeddedClient(config_path=config_path)


class ClientSync:
    """同步客户端包装器 / Synchronous client wrapper

    将异步客户端包装为同步接口，供 CLI 和同步代码使用。
    Wraps async client to sync interface, for CLI and sync code.

    Usage:
        client = ClientSync.embedded()
        result = client.generate(req)  # 同步调用 / sync call
    """

    def __init__(self, client: BaseClient):
        self._client = client
        self._loop = asyncio.new_event_loop()

    @staticmethod
    def embedded(config_path: str | None = None) -> "ClientSync":
        """创建同步嵌入式客户端 / Create sync embedded client"""
        return ClientSync(EmbeddedClient(config_path=config_path))

    @staticmethod
    def remote(base_url: str, api_key: str | None = None) -> "ClientSync":
        """创建同步远程客户端 / Create sync remote client"""
        return ClientSync(RemoteClient(base_url=base_url, api_key=api_key))

    def _run(self, coro):
        """在事件循环中运行协程 / Run coroutine in event loop"""
        return self._loop.run_until_complete(coro)

    def generate(self, request: GenerateRequest) -> GenerateResult:
        """同步生成 / Synchronous generate"""
        return self._run(self._client.generate(request))

    def render_status(self, job_id: str) -> RenderStatus:
        """同步查询状态 / Synchronous status query"""
        return self._run(self._client.render_status(job_id))

    def list_projects(self, limit: int = 20) -> list[Project]:
        """同步列出项目 / Synchronous list projects"""
        return self._run(self._client.list_projects(limit))

    def list_templates(self, category: str | None = None) -> list[Template]:
        """同步列出模板 / Synchronous list templates"""
        return self._run(self._client.list_templates(category))

    def health_check(self) -> dict:
        """同步健康检查 / Synchronous health check"""
        return self._run(self._client.health_check())

    # ===== 渲染管理（扩展）/ Render management (extended) =====

    def list_renders(
        self,
        project_id: str | None = None,
        status: str | None = None,
        limit: int = 20,
    ) -> list[RenderStatus]:
        """同步列出渲染任务 / Synchronous list renders"""
        return self._run(self._client.list_renders(project_id, status, limit))

    def get_render_result(self, render_id: str) -> dict:
        """同步获取渲染结果 / Synchronous get render result"""
        return self._run(self._client.get_render_result(render_id))

    def download_render(self, render_id: str, output_type: str = "video") -> str:
        """同步下载渲染产物 / Synchronous download render artifact"""
        return self._run(self._client.download_render(render_id, output_type))

    # ===== 项目管理（扩展）/ Project management (extended) =====

    def get_project(self, project_id: str) -> Project:
        """同步获取项目详情 / Synchronous get project details"""
        return self._run(self._client.get_project(project_id))

    def delete_project(self, project_id: str) -> bool:
        """同步删除项目 / Synchronous delete project"""
        return self._run(self._client.delete_project(project_id))

    def copy_project(self, project_id: str) -> Project:
        """同步复制项目 / Synchronous copy project"""
        return self._run(self._client.copy_project(project_id))

    # ===== TTS 管理 / TTS management =====

    def list_tts_engines(self) -> list[dict]:
        """同步列出 TTS 引擎 / Synchronous list TTS engines"""
        return self._run(self._client.list_tts_engines())

    def list_tts_voices(self, engine: str, lang: str | None = None) -> list[dict]:
        """同步列出 TTS 语音 / Synchronous list TTS voices"""
        return self._run(self._client.list_tts_voices(engine, lang))

    def tts_preview(
        self,
        text: str,
        engine: str | None = None,
        voice: str | None = None,
    ) -> dict:
        """同步 TTS 预览 / Synchronous TTS preview"""
        return self._run(self._client.tts_preview(text, engine, voice))

    # ===== BGM 管理 / BGM management =====

    def list_bgm(
        self,
        source: str = "all",
        category: str | None = None,
    ) -> list[dict]:
        """同步列出 BGM / Synchronous list BGM"""
        return self._run(self._client.list_bgm(source, category))

    def import_bgm(self, file_path: str, name: str, category: str = "") -> dict:
        """同步导入自定义 BGM / Synchronous import custom BGM"""
        return self._run(self._client.import_bgm(file_path, name, category))

    def delete_bgm(self, bgm_id: str) -> bool:
        """同步删除 BGM / Synchronous delete BGM"""
        return self._run(self._client.delete_bgm(bgm_id))

    # ===== Skill 管理 / Skill management =====

    def list_skills(self, category: str | None = None) -> list[dict]:
        """同步列出 Skills / Synchronous list skills"""
        return self._run(self._client.list_skills(category))

    def delete_skill(self, name: str) -> bool:
        """同步删除 Skill / Synchronous delete skill"""
        return self._run(self._client.delete_skill(name))

    # ===== 资源下载 / Resource download =====

    def download_runtime(self, target: str = "all", force: bool = False) -> str:
        """同步下载运行时 / Synchronous download runtime"""
        return self._run(self._client.download_runtime(target, force))

    def download_bgm_library(
        self,
        source: str = "all",
        category: str = "all",
        dry_run: bool = False,
    ) -> str:
        """同步下载 BGM 库 / Synchronous download BGM library"""
        return self._run(self._client.download_bgm_library(source, category, dry_run))

    def list_asset_sources(self) -> dict:
        """同步列出可下载资产源 / Synchronous list asset sources"""
        return self._run(self._client.list_asset_sources())

    # ===== 分发 / Distribution =====

    def export_jianying_draft(self, render_id: str, title: str | None = None) -> dict:
        """同步导出剪映草稿 / Synchronous export JianYing draft"""
        return self._run(self._client.export_jianying_draft(render_id, title))

    def list_publish_platforms(self) -> list[dict]:
        """同步列出发布平台 / Synchronous list publishing platforms"""
        return self._run(self._client.list_publish_platforms())

    def build_publish_url(
        self,
        platform: str,
        render_id: str,
        title: str | None = None,
        description: str | None = None,
        tags: list[str] | None = None,
    ) -> dict:
        """同步构建发布 URL / Synchronous build publish URL"""
        return self._run(
            self._client.build_publish_url(
                platform, render_id, title, description, tags
            )
        )

    # ===== 语音克隆 / Voice cloning =====

    def get_voice_clone_status(self) -> dict:
        """同步获取语音克隆后端状态 / Synchronous get voice clone status"""
        return self._run(self._client.get_voice_clone_status())

    def list_cloned_voices(self) -> list[dict]:
        """同步列出克隆音色 / Synchronous list cloned voices"""
        return self._run(self._client.list_cloned_voices())

    def upload_reference_audio(
        self,
        file_path: str,
        voice_name: str,
        description: str = "",
    ) -> dict:
        """同步上传参考音频 / Synchronous upload reference audio"""
        return self._run(
            self._client.upload_reference_audio(file_path, voice_name, description)
        )

    def delete_cloned_voice(self, voice_id: str) -> bool:
        """同步删除克隆音色 / Synchronous delete cloned voice"""
        return self._run(self._client.delete_cloned_voice(voice_id))

    # ===== LLM 配置（扩展）/ LLM configuration (extended) =====

    def list_llm_catalog(self) -> list[dict]:
        """同步列出 LLM Provider 目录 / Synchronous list LLM provider catalog"""
        return self._run(self._client.list_llm_catalog())

    def get_llm_roles(self) -> dict:
        """同步获取 LLM 角色映射 / Synchronous get LLM roles"""
        return self._run(self._client.get_llm_roles())

    def set_llm_roles(self, roles: dict[str, str]) -> dict:
        """同步设置 LLM 角色映射 / Synchronous set LLM roles"""
        return self._run(self._client.set_llm_roles(roles))

    # ===== 模板（扩展）/ Templates (extended) =====

    def get_template(self, template_id: str) -> dict:
        """同步获取模板详情 / Synchronous get template details"""
        return self._run(self._client.get_template(template_id))

    def list_template_categories(self) -> list[str]:
        """同步列出模板分类 / Synchronous list template categories"""
        return self._run(self._client.list_template_categories())

    def close(self) -> None:
        """关闭客户端 / Close client"""
        self._run(self._client.aclose())
        self._loop.close()

    def __enter__(self) -> "ClientSync":
        return self

    def __exit__(self, exc_type, exc_val, exc_tb) -> None:
        self.close()
