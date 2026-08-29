"""
core_engine.schemas.content_graph - 内容图谱数据结构 / Content Graph Schema

内容图谱（Content Graph）是 game2video 的核心中间表示（IR），是 LLM 输出
与 Godot 代码生成之间的桥梁。它描述了"要生成什么内容"，而代码描述"如何实现"。
Content Graph is the core intermediate representation (IR) of game2video,
bridging LLM output and Godot code generation. It describes "what to generate",
while code describes "how to implement".

层次结构 / Hierarchy:
    ContentGraph（整部作品 / whole work）
      └─ Scene（单个场景 / single scene）
           ├─ Action（动作 / actions，引用 Skill）
           ├─ CameraSpec（摄像机规格 / camera spec）
           ├─ characters（角色列表 / character list）
           └─ text_overlays（字幕/标题 / subtitles & titles）

设计要点 / Design notes:
    - 用 Pydantic BaseModel，自动校验 + JSON 序列化
    - LLM 输出 JSON → ContentGraph.model_validate() 解析
    - 含校验逻辑：时长>0、场景非空、输出模式合法
"""

from typing import Any, Literal, TypedDict

from pydantic import BaseModel, Field, field_validator


# ============================================================================
# 基础类型 / Basic Types
# ============================================================================

class Vec3(BaseModel):
    """三维向量 / 3D vector

    用于位置、旋转、缩放等空间数据。
    Used for position, rotation, scale and other spatial data.
    """
    x: float = 0.0
    y: float = 0.0
    z: float = 0.0


class Action(BaseModel):
    """动作 / Action

    一个 Action 对应一次 Skill 调用（如 spawn_character / camera_pan）。
    An Action corresponds to one Skill call (e.g. spawn_character / camera_pan).

    Attributes:
        skill: Skill 名称（对应 core_engine/skills/ 下的 JSON）/ Skill name
        params: 调用参数（键值对）/ Call parameters (key-value)
        start_time: 开始时间（秒）/ Start time in seconds
        duration: 持续时间（秒），0 表示瞬时 / Duration in seconds, 0 = instant
    """
    skill: str
    params: dict[str, Any] = Field(default_factory=dict)
    start_time: float = 0.0
    duration: float = 0.0


# ============================================================================
# 弱类型 dict 的具体化 / Concrete types for loosely-typed dicts
# ============================================================================
# 中文：以下 TypedDict 用于替换原来的 list[dict]，明确字段结构，便于类型检查与维护。
#      total=False 允许 LLM 输出 JSON 缺少部分字段，保持向后兼容。
# English: The TypedDicts below replace the original list[dict] to clarify field
#          structure for type-checking and maintenance.
#          total=False allows LLM-generated JSON to omit some fields (backward compatible).


class Character(TypedDict, total=False):
    """角色 / Character

    中文：场景中的角色引用，关联资产 ID 与显示名。
    English: A character reference in a scene, linking to asset ID and display name.

    Attributes:
        id: 角色唯一标识 / Character unique ID
        asset_id: 关联资产 ID / Associated asset ID
        name: 显示名 / Display name
    """
    id: str          # 角色唯一标识 / Character unique ID
    asset_id: str    # 关联资产 ID / Associated asset ID
    name: str        # 显示名 / Display name


class TextOverlay(TypedDict, total=False):
    """字幕/标题覆盖层 / Text overlay (subtitle/title)

    中文：渲染到画面上的文字覆盖层，如字幕、标题、水印。
    English: Text rendered on screen, e.g. subtitles, titles, watermarks.

    Attributes:
        text: 文本内容 / Text content
        start_time: 开始时间（秒）/ Start time in seconds
        duration: 持续时间（秒）/ Duration in seconds
        position: 位置（top/center/bottom）/ Position
    """
    text: str              # 文本内容 / Text content
    start_time: float      # 开始时间（秒）/ Start time in seconds
    duration: float        # 持续时间（秒）/ Duration in seconds
    position: str          # 位置（top/center/bottom）/ Position


class Transition(TypedDict, total=False):
    """场景转场 / Scene transition

    中文：两个相邻场景之间的转场效果。
    English: Transition effect between two adjacent scenes.

    Attributes:
        type: 转场类型（cut/fade/dissolve）/ Transition type
        duration: 转场时长（秒）/ Transition duration in seconds
        from_scene: 起始场景 ID / Source scene ID
        to_scene: 目标场景 ID / Target scene ID
    """
    type: str          # 转场类型（cut/fade/dissolve）/ Transition type
    duration: float    # 转场时长（秒）/ Transition duration in seconds
    from_scene: str    # 起始场景 ID / Source scene ID
    to_scene: str      # 目标场景 ID / Target scene ID


# ============================================================================
# 摄像机 / Camera
# ============================================================================

class CameraSpec(BaseModel):
    """摄像机规格 / Camera specification

    Attributes:
        mode: 摄像机模式 / Camera mode
            - follow:  跟随目标 / follow target
            - pan:     平移 / pan
            - orbit:   环绕 / orbit
            - cut:     硬切 / hard cut
            - freelook: 自由视角（游戏模式）/ free look (game mode)
            中文：LLM 可能输出 close_up/top_down/static 等非标准模式，
                 由 _normalize_camera_mode 自动映射到最接近的标准模式。
            English: LLM may output non-standard modes like close_up/top_down/static;
                     _normalize_camera_mode maps them to the nearest standard mode.
        target: 跟随/环绕的目标节点名，None 表示无 / Target node name, None = none
        path: 摄像机移动路径（pan/orbit 用）/ Camera path (for pan/orbit)
    """
    # 中文：用 str 而非 Literal——LLM 常输出 close_up/top_down 等变体，
    #      validator 自动归一化为 5 种标准模式之一，避免 ValidationError 阻断管线。
    # English: Use str instead of Literal—LLM often outputs variants like close_up/top_down;
    #          validator normalizes to one of 5 standard modes, avoiding ValidationError.
    mode: str = "orbit"
    target: str | None = None
    path: list[Vec3] = Field(default_factory=list)

    @field_validator("mode", mode="before")
    @classmethod
    def _normalize_camera_mode(cls, v: Any) -> str:
        """将 LLM 输出的摄像机模式归一化为 5 种标准模式
        Normalize LLM camera mode to one of 5 standard modes.

        中文：LLM 常输出 close_up/top_down/static/dolly/tracking 等变体，
             本方法将它们映射到最接近的标准模式（follow/pan/orbit/cut/freelook）。
        English: LLM often outputs variants like close_up/top_down/static/dolly/tracking;
                 this maps them to the nearest standard mode.
        """
        if not isinstance(v, str):
            return "orbit"
        v_lower = v.strip().lower().replace("-", "_").replace(" ", "_")
        # 标准模式直接返回 / Return standard modes directly
        if v_lower in ("follow", "pan", "orbit", "cut", "freelook"):
            return v_lower
        # 归一化映射 / Normalization mapping
        close_up_modes = {"close_up", "closeup", "close", "zoom", "macro", "extreme_close_up"}
        top_down_modes = {"top_down", "topdown", "overhead", "bird_eye", "birdeye", "birds_eye", "top", "down"}
        static_modes = {"static", "fixed", "still", "stationary", "locked"}
        follow_modes = {"dolly", "tracking", "track", "trailer", "chase", "follow_target"}
        orbit_modes = {"aerial", "rotate", "rotation", "circular", "around", "revolve"}
        pan_modes = {"tilt", "sweep", "scroll", "horizontal", "vertical"}
        freelook_modes = {"free", "free_look", "fps", "first_person", "manual"}
        if v_lower in close_up_modes:
            return "cut"
        if v_lower in top_down_modes:
            return "cut"
        if v_lower in static_modes:
            return "cut"
        if v_lower in follow_modes:
            return "follow"
        if v_lower in orbit_modes:
            return "orbit"
        if v_lower in pan_modes:
            return "pan"
        if v_lower in freelook_modes:
            return "freelook"
        # 未知模式默认用 orbit（最通用的展示模式）/ Unknown → orbit (most versatile)
        return "orbit"


# ============================================================================
# 场景 / Scene
# ============================================================================

class Scene(BaseModel):
    """场景 / Scene

    一个 Scene 是一段时间线上的连续片段，包含角色、动作、摄像机、旁白等。
    A Scene is a continuous segment on the timeline, containing characters,
    actions, camera, narration, etc.

    Attributes:
        id: 场景唯一标识（如 "scene_1"）/ Unique scene ID
        name: 场景名称（人类可读）/ Human-readable scene name
        template: 使用的模板 ID / Template ID used
        duration: 场景时长（秒）/ Scene duration in seconds
        characters: 角色列表，每项为 Character / Character list
        actions: 动作列表（按 start_time 排序）/ Action list (sorted by start_time)
        camera: 摄像机规格 / Camera specification
        narration: 旁白文本（供 TTS 合成语音）/ Narration text (for TTS)
        text_overlays: 字幕/标题覆盖层 TextOverlay 列表 / Text overlays (subtitles/titles)
    """
    id: str
    name: str
    template: str = ""
    duration: float
    characters: list[Character] = Field(default_factory=list)
    actions: list[Action] = Field(default_factory=list)
    camera: CameraSpec
    narration: str | None = None
    text_overlays: list[TextOverlay] = Field(default_factory=list)
    # 场景引用的资产清单（@Name 解析结果：{name, asset_id, source}）
    # Assets referenced by this scene (@Name resolution: {name, asset_id, source})
    assets: list[dict[str, Any]] = Field(default_factory=list)

    @field_validator("duration")
    @classmethod
    def duration_must_be_positive(cls, v: float) -> float:
        """校验：场景时长必须 > 0 / Validate: scene duration must be > 0"""
        if v <= 0:
            raise ValueError(f"场景时长必须大于0 / Scene duration must be > 0, got {v}")
        return v


# ============================================================================
# 内容图谱 / Content Graph
# ============================================================================

class ContentGraph(BaseModel):
    """内容图谱 / Content Graph

    整部作品的中间表示，由 LLM 生成，驱动后续代码生成与渲染。
    The intermediate representation of the whole work, generated by LLM,
    driving subsequent code generation and rendering.

    Attributes:
        title: 作品标题 / Work title
        description: 作品描述 / Work description
        template: 主模板 ID / Main template ID
        scenes: 场景列表（至少1个）/ Scene list (at least 1)
        transitions: 场景间转场效果 Transition 列表 / Transitions between scenes
        total_duration: 总时长（秒）/ Total duration in seconds
        output_modes: 输出模式（video/game）/ Output modes
        bgm: 背景音乐资产 ID，None 表示无 / BGM asset ID, None = none
    """
    title: str
    description: str = ""
    template: str = ""
    scenes: list[Scene]
    transitions: list[Transition] = Field(default_factory=list)
    total_duration: float
    output_modes: list[Literal["video", "game"]] = ["video", "game"]
    bgm: str | None = None
    # 维度 / Dimension (2d/3d)，默认 3d / Default 3d
    dimension: Literal["2d", "3d"] = "3d"

    @field_validator("scenes")
    @classmethod
    def scenes_must_not_be_empty(cls, v: list[Scene]) -> list[Scene]:
        """校验：场景列表不能为空 / Validate: scenes list must not be empty"""
        if not v:
            raise ValueError("场景列表不能为空 / Scenes list must not be empty")
        return v

    @field_validator("total_duration")
    @classmethod
    def total_duration_must_be_positive(cls, v: float) -> float:
        """校验：总时长必须 > 0 / Validate: total duration must be > 0"""
        if v <= 0:
            raise ValueError(f"总时长必须大于0 / Total duration must be > 0, got {v}")
        return v

    def get_all_actions(self) -> list[Action]:
        """获取所有场景的全部动作（展平）/ Get all actions across scenes (flattened)

        Returns:
            按 start_time 排序的动作列表 / Action list sorted by start_time
        """
        all_actions: list[Action] = []
        for scene in self.scenes:
            all_actions.extend(scene.actions)
        # 按开始时间排序 / Sort by start time
        return sorted(all_actions, key=lambda a: a.start_time)

    def get_narration_texts(self) -> list[tuple[str, str]]:
        """获取所有旁白文本 / Get all narration texts

        Returns:
            列表 [(scene_id, narration_text), ...]，跳过无旁白的场景
            List of [(scene_id, narration_text), ...], skipping scenes without narration
        """
        return [
            (s.id, s.narration)
            for s in self.scenes
            if s.narration
        ]
