"""
game2video.models - SDK 数据模型 / SDK Data Models

定义 game2video Python SDK 的公开数据模型（Pydantic）。
Defines public data models for game2video Python SDK (Pydantic).

这些模型是 SDK 用户与核心引擎交互的契约，与 API 层（FastAPI）共享。
These models are the contract between SDK users and the core engine,
shared with the API layer (FastAPI).

模型一览 / Model overview:
    - GenerateRequest:  生成请求 / Generation request
    - GenerateResult:   生成结果 / Generation result
    - ProgressEvent:    进度事件 / Progress event (for streaming)
    - RenderStatus:     渲染任务状态 / Render task status
    - Project:          项目信息 / Project info
    - Asset:            资产信息 / Asset info
    - Template:         模板信息 / Template info

用法 / Usage:
    from game2video import models

    req = models.GenerateRequest(prompt="太阳系", template_id="education/solar_system")
    result = await client.generate(req)
    print(result.video_path, result.cost_cny)
"""

from typing import Literal

from pydantic import BaseModel, Field


# ============================================================================
# 生成请求与结果 / Generate Request & Result
# ============================================================================

class GenerateRequest(BaseModel):
    """生成请求 / Generation request

    用户通过 SDK/CLI 发起内容生成的输入参数。
    Input parameters for users to initiate content generation via SDK/CLI.

    Attributes:
        prompt: 需求描述（自然语言）/ Requirement description (natural language)
        template_id: 模板 ID（如 "education/solar_system"），None 则 LLM 自动选
                     Template ID, None = LLM auto-selects
        output_modes: 输出模式，默认同时输出视频和游戏
                      Output modes, default = both video and game
        output_dir: 输出目录 / Output directory
        resolution: 分辨率 / Resolution (720p/1080p/4k)
        fps: 帧率 / Frame rate
        duration: 目标时长（秒），None 由模板决定 / Target duration (s), None = template decides
        name: 项目名称，None 则用 prompt 摘要 / Project name, None = prompt summary
        dry_run: 仅生成代码不渲染（预览模式）/ Generate code only, no render (preview)
        lang: 内容语言（影响旁白等）/ Content language (affects narration etc.)
        story: 故事线文本（创作工作台）/ Storyline text (Studio)
        dimension: 维度 "2d" 或 "3d"（默认 3d）/ Dimension "2d" or "3d" (default 3d)
        llm_roles: 项目级多 LLM 角色映射（覆盖全局）/ Project-level LLM role mapping (overrides global)
        skill_config: 技能配置（启用/参数）/ Skill configuration (enable/params)
        asset_config: 资产生成配置 / Asset generation configuration
        fill_values: 模板填充点预填值 / Template fill point pre-filled values
        use_generated_code: 是否使用项目已生成代码（创作工作台）/ Use project pre-generated code (Studio)
        render_options: 渲染选项（如 bitrate/codec）/ Render options (e.g. bitrate/codec)
        batch_count: 批量生成数量（默认 1）/ Batch generation count (default 1)
    """
    prompt: str
    template_id: str | None = None
    output_modes: list[Literal["video", "game"]] = ["video", "game"]
    output_dir: str = "./outputs"
    resolution: Literal["720p", "1080p", "4k"] = "1080p"
    fps: int = 30
    duration: int | None = None
    name: str | None = None
    dry_run: bool = False
    lang: str | None = None
    story: str | None = None
    dimension: str = "3d"
    llm_roles: dict[str, str] | None = None
    skill_config: dict | None = None
    asset_config: dict | None = None
    fill_values: dict[str, str] | None = None
    use_generated_code: bool = False
    render_options: dict | None = None
    batch_count: int = 1


class GenerateResult(BaseModel):
    """生成结果 / Generation result

    生成完成后的输出，包含视频/游戏路径、成本、时长等。
    Output after generation completes, including video/game paths, cost, duration.

    Attributes:
        project_id: 项目 ID / Project ID
        render_id: 渲染任务 ID / Render task ID
        video_path: 视频文件路径，None 表示未生成视频 / Video file path, None = not generated
        game_path: 游戏导出目录路径，None 表示未生成游戏 / Game export dir, None = not generated
        play_url: 在线播放 URL（远程模式），None 表示本地 / Online play URL (remote mode)
        content_graph: 内容图谱（结构化故事板）/ Content graph (structured storyboard)
        cost_cny: 总成本（人民币元）/ Total cost (CNY)
        tokens: token 用量 {"input": int, "output": int} / Token usage
        duration_seconds: 生成耗时（秒）/ Generation duration (seconds)
    """
    project_id: str
    render_id: str
    video_path: str | None = None
    game_path: str | None = None
    play_url: str | None = None
    content_graph: dict
    cost_cny: float = 0.0
    tokens: dict = Field(default_factory=lambda: {"input": 0, "output": 0})
    duration_seconds: float = 0.0


# ============================================================================
# 进度事件 / Progress Event
# ============================================================================

class ProgressEvent(BaseModel):
    """进度事件 / Progress event

    流式生成过程中推送的进度更新，用于 UI 实时显示。
    Progress updates pushed during streaming generation, for real-time UI display.

    Attributes:
        stage: 当前阶段 / Current stage
            - "story":        故事分析中（两遍装配 Pass 1）/ story analysis (two-pass Pass 1)
            - "asset_gen":    素材生成中（Stage 0.5）/ asset generation (Stage 0.5)
            - "agent":        代码生成中 / code generation
            - "test":         代码测试中 / code testing
            - "render":       渲染中 / rendering
            - "postprocess":  后期处理中 / post-processing
            - "done":         完成 / done
            - "failed":       失败 / failed
        progress: 进度 0.0-1.0 / Progress 0.0-1.0
        message: 人类可读的进度消息 / Human-readable progress message
        detail: 详细信息（如错误日志）/ Detail (e.g. error log)
        attempts: 当前重试次数（代码修复闭环用）/ Current retry count (for repair loop)
        sub_mode: 子模式 "video" 或 "game"（双输出时区分）/ Sub-mode video/game
    """
    stage: Literal["story", "asset_gen", "agent", "test", "render", "postprocess", "done", "failed"]
    progress: float
    message: str
    detail: str | None = None
    attempts: int | None = None
    sub_mode: str | None = None


# ============================================================================
# 渲染任务状态 / Render Task Status
# ============================================================================

class RenderStatus(BaseModel):
    """渲染任务状态 / Render task status

    查询渲染任务时返回的当前状态。
    Current status returned when querying a render task.

    Attributes:
        id: 任务 ID / Task ID
        status: 任务状态 / Task status
            - "queued":      排队中 / queued
            - "agent":       代码生成中 / code generation
            - "testing":     代码测试中 / code testing
            - "rendering":   渲染中 / rendering
            - "postprocess": 后期处理中 / post-processing
            - "done":        完成 / done
            - "failed":      失败 / failed
        stage: 当前阶段描述 / Current stage description
        progress: 进度 0.0-1.0 / Progress 0.0-1.0
        video_path: 视频路径（完成后）/ Video path (when done)
        game_path: 游戏路径（完成后）/ Game path (when done)
        cost_cny: 累计成本 / Accumulated cost
        error: 错误信息（失败时）/ Error info (when failed)
        created_at: 创建时间 ISO 格式 / Creation time (ISO format)
        completed_at: 完成时间 ISO 格式 / Completion time (ISO format)
    """
    id: str
    status: Literal["queued", "agent", "testing", "rendering", "postprocess", "done", "failed"]
    stage: str | None = None
    progress: float = 0.0
    video_path: str | None = None
    game_path: str | None = None
    cost_cny: float | None = None
    error: str | None = None
    created_at: str = ""
    completed_at: str | None = None


# ============================================================================
# 项目 / Project
# ============================================================================

class Project(BaseModel):
    """项目信息 / Project info

    一个项目对应一次生成，包含需求、模板、状态等元数据。
    A project corresponds to one generation, containing metadata like prompt, template, status.

    Attributes:
        id: 项目 ID / Project ID
        name: 项目名称 / Project name
        prompt: 原始需求描述 / Original requirement prompt
        template_id: 使用的模板 ID / Template ID used
        status: 项目状态 / Project status
        created_at: 创建时间 ISO 格式 / Creation time (ISO format)
        render_count: 渲染次数 / Render count
    """
    id: str
    name: str
    prompt: str
    template_id: str | None = None
    status: str = "active"
    created_at: str = ""
    render_count: int = 0


# ============================================================================
# 资产 / Asset
# ============================================================================

class Asset(BaseModel):
    """资产信息 / Asset info

    可用资产（3D 模型/音频/贴图等）的元数据。
    Metadata of available assets (3D models, audio, textures, etc.).

    Attributes:
        id: 资产 ID / Asset ID
        type: 资产类型 / Asset type (character/environment/prop/audio/texture)
        format: 文件格式 / File format (glb/wav/png/...)
        tags: 标签列表（用于搜索）/ Tag list (for search)
        license: 许可证（如 CC0）/ License (e.g. CC0)
    """
    id: str
    type: str
    format: str = ""
    tags: list[str] = Field(default_factory=list)
    license: str = "CC0"


# ============================================================================
# 模板 / Template
# ============================================================================

class Template(BaseModel):
    """模板信息 / Template info

    场景模板的元数据，模板是预制的 Godot 项目骨架，LLM 填充内容。
    Scene template metadata; a template is a pre-made Godot project skeleton
    that LLM fills with content.

    Attributes:
        id: 模板 ID（如 "education/solar_system"）/ Template ID
        name: 模板名称 / Template name
        category: 分类 / Category (education/dataviz/marketing/story/...)
        description: 模板描述 / Template description
        default_duration: 默认时长（秒）/ Default duration (seconds)
        fill_points: 填充点定义（LLM 需填充的占位符）/ Fill point definitions
    """
    id: str
    name: str
    category: str = ""
    description: str = ""
    default_duration: int = 30
    fill_points: list[dict] = Field(default_factory=list)
