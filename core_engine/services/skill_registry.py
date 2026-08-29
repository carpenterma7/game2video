"""
core_engine.services.skill_registry - Skill 库 / Skill Registry

封装 Godot 动作 API 为 LLM 可调用的结构化工具（Skill）。
Wraps Godot action APIs as structured tools (Skills) callable by LLM.

中文：每个 Skill 含 name/description/parameters/gdscript_example，是防幻觉关键——
     gdscript_example 让 LLM 学会正确的 Godot 4.4 API 调用方式。
English: Each Skill has name/description/parameters/gdscript_example, the key to
         anti-hallucination — gdscript_example teaches LLM correct Godot 4.4 API usage.

设计要点 / Design notes:
    - 30 个内置 Skill（覆盖场景/角色/摄像机/特效/交互/时序/文字 7 大类）
      30 builtin Skills (7 categories: scene/character/camera/effect/interaction/timing/text)
    - 支持 to_tools() 转换为 OpenAI tool calling 格式供 LLM 调用
      Supports to_tools() converting to OpenAI tool-calling format
    - 支持 summary() 生成简洁摘要注入 system prompt
      Supports summary() for concise injection into system prompt
    - 外部 JSON 覆盖内置定义：core_engine/skills/*.json 可扩展或覆盖
      External JSON overrides builtin: core_engine/skills/*.json can extend/override
"""

import json
import logging
import re
from pathlib import Path
from typing import Any

from ..core.paths import CORE_ENGINE_DIR

logger = logging.getLogger(__name__)


# ============================================================================
# 内置 Skill 定义 / Builtin Skill Definitions
# ============================================================================

def _builtin_skills() -> list[dict[str, Any]]:
    """返回 30 个内置 Skill 定义 / Return 30 builtin Skill definitions

    每个 Skill 结构 / Each Skill structure:
        {
            "name": str,              # 唯一名称 / unique name
            "description": str,       # 功能描述 / description
            "category": str,          # 分类 / category
            "parameters": dict,       # JSON Schema 参数 / JSON Schema params
            "gdscript_example": str   # GDScript 示例代码 / example code
        }
    """
    skills: list[dict[str, Any]] = []

    # ===== 场景类 / Scene =====
    skills.append({
        "name": "create_scene",
        "description": "创建空场景并设置基础环境。Create an empty scene with basic environment.",
        "category": "scene",
        "parameters": {
            "type": "object",
            "properties": {
                "name": {"type": "string", "description": "场景名称 / scene name"},
                "environment": {"type": "string", "description": "环境类型(space/forest/city) / environment type"},
            },
            "required": ["name"],
        },
        "gdscript_example": 'var scene = Node3D.new()\nscene.name = "MainScene"\nadd_child(scene)\nvar env = Environment.new()\nenv.background_mode = Environment.BG_SKY\nget_viewport().world_3d.environment = env',
    })
    skills.append({
        "name": "load_template",
        "description": "加载场景模板。Load a scene template by ID.",
        "category": "scene",
        "parameters": {
            "type": "object",
            "properties": {"template_id": {"type": "string", "description": "模板ID如education/solar_system / template ID"}},
            "required": ["template_id"],
        },
        "gdscript_example": 'var packed = load("res://scenes/main.tscn")\nvar instance = packed.instantiate()\nadd_child(instance)',
    })
    skills.append({
        "name": "set_environment",
        "description": "设置天空盒/雾/光照等环境。Set skybox, fog, lighting.",
        "category": "scene",
        "parameters": {
            "type": "object",
            "properties": {
                "sky_color": {"type": "string", "description": "天空颜色hex / sky color hex"},
                "fog_enabled": {"type": "boolean", "description": "是否启用雾 / enable fog"},
                "ambient_light": {"type": "number", "description": "环境光强度 / ambient intensity"},
            },
        },
        "gdscript_example": 'var env = Environment.new()\nenv.background_mode = Environment.BG_COLOR\nenv.background_color = Color(0.1, 0.1, 0.3)\nenv.fog_enabled = true\nenv.ambient_light_source = Environment.AMBIENT_SOURCE_SKY\nenv.ambient_light_energy = 0.5',
    })
    skills.append({
        "name": "add_node",
        "description": "添加任意节点到场景。Add a node to the scene.",
        "category": "scene",
        "parameters": {
            "type": "object",
            "properties": {
                "type": {"type": "string", "description": "节点类型(Node3D/MeshInstance3D) / node type"},
                "name": {"type": "string", "description": "节点名 / node name"},
                "position": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
            },
            "required": ["type", "name"],
        },
        "gdscript_example": 'var node = Node3D.new()\nnode.name = "Marker"\nnode.position = Vector3(0, 1, 0)\nadd_child(node)',
    })

    # ===== 角色类 / Character =====
    skills.append({
        "name": "spawn_character",
        "description": "在场景中生成角色。Spawn a character from asset library.",
        "category": "character",
        "parameters": {
            "type": "object",
            "properties": {
                "name": {"type": "string", "description": "角色节点名 / character node name"},
                "asset_id": {"type": "string", "description": "资产库ID如kenney_char_001 / asset ID"},
                "position": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number", "default": 0}, "z": {"type": "number"}}},
            },
            "required": ["name", "asset_id", "position"],
        },
        "gdscript_example": 'var hero = preload("res://assets/characters/kenney_char_001.glb").instantiate()\nhero.position = Vector3(0, 0, 5)\nadd_child(hero)',
    })
    skills.append({
        "name": "play_animation",
        "description": "播放角色动画。Play a character animation.",
        "category": "character",
        "parameters": {
            "type": "object",
            "properties": {
                "target": {"type": "string", "description": "角色节点名 / character node name"},
                "animation": {"type": "string", "description": "动画名(idle/walk/run) / animation name"},
            },
            "required": ["target", "animation"],
        },
        "gdscript_example": 'var anim = get_node("Hero/AnimationPlayer")\nanim.play("walk")',
    })
    skills.append({
        "name": "walk_to",
        "description": "角色行走到指定位置。Walk character to a position.",
        "category": "character",
        "parameters": {
            "type": "object",
            "properties": {
                "target": {"type": "string", "description": "角色节点名 / character name"},
                "position": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
                "duration": {"type": "number", "description": "时长秒 / duration seconds"},
            },
            "required": ["target", "position"],
        },
        "gdscript_example": 'var hero = get_node("Hero")\ncreate_tween().tween_property(hero, "position", Vector3(5, 0, 3), 2.0)',
    })
    skills.append({
        "name": "look_at",
        "description": "角色朝向目标。Make character look at a target.",
        "category": "character",
        "parameters": {
            "type": "object",
            "properties": {
                "target": {"type": "string", "description": "角色节点名 / character name"},
                "look_target": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
            },
            "required": ["target", "look_target"],
        },
        "gdscript_example": 'var hero = get_node("Hero")\nhero.look_at(Vector3(0, 1, 0))',
    })
    skills.append({
        "name": "say",
        "description": "显示角色对话气泡。Show a dialogue bubble for character.",
        "category": "character",
        "parameters": {
            "type": "object",
            "properties": {
                "target": {"type": "string", "description": "角色节点名 / character name"},
                "text": {"type": "string", "description": "对话文本 / dialogue text"},
                "duration": {"type": "number", "description": "显示时长秒 / display duration"},
            },
            "required": ["target", "text"],
        },
        "gdscript_example": 'var bubble = RichTextLabel.new()\nbubble.text = "你好世界！"\nbubble.position = Vector2(100, 50)\nadd_child(bubble)',
    })

    # ===== 摄像机类 / Camera =====
    skills.append({
        "name": "camera_follow",
        "description": "摄像机跟随目标。Camera follows a target.",
        "category": "camera",
        "parameters": {
            "type": "object",
            "properties": {
                "target": {"type": "string", "description": "跟随目标节点名 / target node name"},
                "offset": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
            },
            "required": ["target"],
        },
        "gdscript_example": 'var cam = $Camera3D\ncam.set_script(preload("res://scripts/follow_camera.gd"))\ncam.target = get_node("Hero")\ncam.offset = Vector3(0, 5, 10)',
    })
    skills.append({
        "name": "camera_pan",
        "description": "摄像机平移。Pan camera across positions.",
        "category": "camera",
        "parameters": {
            "type": "object",
            "properties": {
                "from_pos": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
                "to_pos": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
                "duration": {"type": "number", "description": "时长秒 / duration"},
            },
            "required": ["from_pos", "to_pos"],
        },
        "gdscript_example": 'var cam = $Camera3D\ncam.position = Vector3(0, 10, 20)\ncreate_tween().tween_property(cam, "position", Vector3(10, 5, 0), 3.0)',
    })
    skills.append({
        "name": "camera_orbit",
        "description": "摄像机环绕目标。Orbit camera around a target.",
        "category": "camera",
        "parameters": {
            "type": "object",
            "properties": {
                "target": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
                "radius": {"type": "number", "description": "环绕半径 / orbit radius"},
                "duration": {"type": "number", "description": "一圈时长秒 / duration per revolution"},
            },
            "required": ["target", "radius"],
        },
        "gdscript_example": 'var cam = $Camera3D\nvar tween = create_tween().set_loops()\nfor i in range(36):\n    var angle = i * TAU / 36\n    var pos = Vector3(cos(angle) * 10, 5, sin(angle) * 10)\n    tween.tween_property(cam, "position", pos, 0.5)',
    })
    skills.append({
        "name": "camera_cut",
        "description": "摄像机硬切到位置。Hard cut camera to position.",
        "category": "camera",
        "parameters": {
            "type": "object",
            "properties": {
                "position": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
                "look_at": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
            },
            "required": ["position"],
        },
        "gdscript_example": 'var cam = $Camera3D\ncam.position = Vector3(0, 20, 30)\ncam.look_at(Vector3(0, 0, 0))',
    })
    skills.append({
        "name": "add_camera_freelook",
        "description": "添加自由视角摄像机（游戏模式用）。Add freelook camera for game mode.",
        "category": "camera",
        "parameters": {
            "type": "object",
            "properties": {
                "speed": {"type": "number", "description": "移动速度 / move speed"},
            },
        },
        "gdscript_example": 'var cam = Camera3D.new()\ncam.set_script(preload("res://scripts/freelook.gd"))\ncam.move_speed = 10.0\nadd_child(cam)\ncam.make_current()',
    })

    # ===== 特效类 / Effect =====
    skills.append({
        "name": "play_particles",
        "description": "播放粒子特效。Play particle effects.",
        "category": "effect",
        "parameters": {
            "type": "object",
            "properties": {
                "position": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
                "type": {"type": "string", "description": "粒子类型(fire/smoke/spark) / particle type"},
                "duration": {"type": "number", "description": "持续秒 / duration"},
            },
            "required": ["position", "type"],
        },
        "gdscript_example": 'var particles = GPUParticles3D.new()\nparticles.position = Vector3(0, 2, 0)\nparticles.amount = 100\nparticles.lifetime = 2.0\nadd_child(particles)\nparticles.emitting = true',
    })
    skills.append({
        "name": "play_sound",
        "description": "播放音效。Play a sound effect.",
        "category": "effect",
        "parameters": {
            "type": "object",
            "properties": {
                "asset_id": {"type": "string", "description": "音效资产ID / audio asset ID"},
                "position": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
            },
            "required": ["asset_id"],
        },
        "gdscript_example": 'var player = AudioStreamPlayer3D.new()\nplayer.stream = load("res://assets/audio/click.wav")\nplayer.position = Vector3(0, 0, 0)\nadd_child(player)\nplayer.play()',
    })
    skills.append({
        "name": "play_bgm",
        "description": "播放背景音乐。Play background music.",
        "category": "effect",
        "parameters": {
            "type": "object",
            "properties": {
                "asset_id": {"type": "string", "description": "BGM资产ID / BGM asset ID"},
                "volume": {"type": "number", "description": "音量0-1 / volume 0-1"},
            },
            "required": ["asset_id"],
        },
        "gdscript_example": 'var bgm = AudioStreamPlayer.new()\nbgm.stream = load("res://assets/audio/bgm.mp3")\nbgm.volume_db = -6.0\nadd_child(bgm)\nbgm.play()',
    })
    skills.append({
        "name": "set_lighting",
        "description": "设置灯光。Set up lighting.",
        "category": "effect",
        "parameters": {
            "type": "object",
            "properties": {
                "type": {"type": "string", "description": "灯光类型(directional/omni/spot) / light type"},
                "color": {"type": "string", "description": "颜色hex / color hex"},
                "energy": {"type": "number", "description": "强度 / energy"},
                "position": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
            },
            "required": ["type"],
        },
        "gdscript_example": 'var light = DirectionalLight3D.new()\nlight.light_color = Color(1, 0.9, 0.8)\nlight.light_energy = 1.2\nlight.position = Vector3(10, 20, 10)\nadd_child(light)',
    })
    skills.append({
        "name": "fade_in_out",
        "description": "淡入淡出效果。Fade in/out transition.",
        "category": "effect",
        "parameters": {
            "type": "object",
            "properties": {
                "mode": {"type": "string", "description": "in或out / in or out"},
                "duration": {"type": "number", "description": "时长秒 / duration"},
                "color": {"type": "string", "description": "颜色hex / color hex"},
            },
            "required": ["mode", "duration"],
        },
        "gdscript_example": 'var overlay = ColorRect.new()\noverlay.color = Color(0, 0, 0, 1)\noverlay.size = get_viewport().size\nadd_child(overlay)\ncreate_tween().tween_property(overlay, "color:a", 0.0, 1.0)',
    })

    # ===== 交互类 / Interaction =====
    skills.append({
        "name": "enable_player_control",
        "description": "启用用户控制（游戏模式）。Enable player control for game mode.",
        "category": "interaction",
        "parameters": {
            "type": "object",
            "properties": {
                "target": {"type": "string", "description": "控制目标节点名 / target node name"},
                "control_type": {"type": "string", "description": "控制类型(wasd/click/touch) / control type"},
            },
            "required": ["target"],
        },
        "gdscript_example": '# 在 _enable_gameplay() 中调用 / Call in _enable_gameplay()\nvar hero = get_node("Hero")\nhero.set_script(preload("res://scripts/player_controller.gd"))\nset_process_unhandled_input(true)',
    })
    skills.append({
        "name": "add_interactable",
        "description": "添加可交互物体。Add an interactable object.",
        "category": "interaction",
        "parameters": {
            "type": "object",
            "properties": {
                "name": {"type": "string", "description": "物体名 / object name"},
                "position": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}, "z": {"type": "number"}}},
                "on_click": {"type": "string", "description": "点击回调动作 / click action"},
            },
            "required": ["name"],
        },
        "gdscript_example": 'var area = Area3D.new()\narea.name = "Interactable"\narea.position = Vector3(0, 1, 0)\narea.input_ray_pickable = true\narea.input_event.connect(_on_clicked)\nadd_child(area)',
    })
    skills.append({
        "name": "add_objective",
        "description": "添加游戏目标。Add a game objective.",
        "category": "interaction",
        "parameters": {
            "type": "object",
            "properties": {
                "title": {"type": "string", "description": "目标标题 / objective title"},
                "description": {"type": "string", "description": "目标描述 / description"},
            },
            "required": ["title"],
        },
        "gdscript_example": 'var obj = {"title": "找到宝藏", "done": false}\nobjectives.append(obj)\n_update_objective_ui()',
    })
    skills.append({
        "name": "add_ui_button",
        "description": "添加UI按钮。Add a UI button.",
        "category": "interaction",
        "parameters": {
            "type": "object",
            "properties": {
                "text": {"type": "string", "description": "按钮文字 / button text"},
                "position": {"type": "object", "properties": {"x": {"type": "number"}, "y": {"type": "number"}}},
                "on_click": {"type": "string", "description": "点击动作 / click action"},
            },
            "required": ["text"],
        },
        "gdscript_example": 'var btn = Button.new()\nbtn.text = "开始"\nbtn.position = Vector2(100, 200)\nbtn.pressed.connect(_on_start)\nadd_child(btn)',
    })
    skills.append({
        "name": "add_dialogue",
        "description": "添加对话系统。Add a dialogue system.",
        "category": "interaction",
        "parameters": {
            "type": "object",
            "properties": {
                "speaker": {"type": "string", "description": "说话者 / speaker"},
                "lines": {"type": "array", "items": {"type": "string"}, "description": "对话行 / dialogue lines"},
            },
            "required": ["speaker", "lines"],
        },
        "gdscript_example": 'var dialog = preload("res://scripts/dialogue.gd").new()\ndialog.speaker = "老人"\ndialog.lines = ["你好，年轻人...", "这是你的冒险。"]\nadd_child(dialog)\ndialog.start()',
    })

    # ===== 时序类 / Timing =====
    skills.append({
        "name": "wait",
        "description": "等待指定时长。Wait for a duration.",
        "category": "timing",
        "parameters": {
            "type": "object",
            "properties": {"duration": {"type": "number", "description": "等待秒 / seconds to wait"}},
            "required": ["duration"],
        },
        "gdscript_example": 'await get_tree().create_timer(2.0).timeout',
    })
    skills.append({
        "name": "sequence",
        "description": "串行执行多个动作。Execute actions in sequence.",
        "category": "timing",
        "parameters": {
            "type": "object",
            "properties": {"actions": {"type": "array", "items": {"type": "object"}, "description": "动作列表 / action list"}},
            "required": ["actions"],
        },
        "gdscript_example": 'var seq = create_tween()\nseq.tween_property(node, "position", Vector3(5,0,0), 1.0)\nseq.tween_property(node, "position", Vector3(5,0,5), 1.0)\nseq.tween_property(node, "position", Vector3(0,0,5), 1.0)',
    })
    skills.append({
        "name": "parallel",
        "description": "并行执行多个动作。Execute actions in parallel.",
        "category": "timing",
        "parameters": {
            "type": "object",
            "properties": {"actions": {"type": "array", "items": {"type": "object"}, "description": "动作列表 / action list"}},
            "required": ["actions"],
        },
        "gdscript_example": 'var t1 = create_tween().tween_property(cam, "position", Vector3(0,5,10), 2.0)\nvar t2 = create_tween().tween_property(light, "light_energy", 2.0, 2.0)',
    })
    skills.append({
        "name": "timeline",
        "description": "时间线编排：按时间点触发动作。Timeline orchestration.",
        "category": "timing",
        "parameters": {
            "type": "object",
            "properties": {
                "events": {"type": "array", "items": {"type": "object", "properties": {"time": {"type": "number"}, "action": {"type": "object"}}}, "description": "时间事件 / timed events"},
            },
            "required": ["events"],
        },
        "gdscript_example": 'var anim = AnimationPlayer.new()\nvar lib = AnimationLibrary.new()\nvar a = Animation.new()\na.length = 10.0\na.track_insert_key(0, 2.0, {action="show_title"})\na.track_insert_key(0, 5.0, {action="play_sound"})\nlib.add_animation("timeline", a)\nanim.add_animation_library("", lib)\nanim.play("timeline")',
    })

    # ===== 文字类 / Text =====
    skills.append({
        "name": "show_title",
        "description": "显示标题文字。Show a title text overlay.",
        "category": "text",
        "parameters": {
            "type": "object",
            "properties": {
                "text": {"type": "string", "description": "标题文字 / title text"},
                "duration": {"type": "number", "description": "显示秒 / display seconds"},
                "position": {"type": "string", "description": "位置(center/top/bottom) / position"},
            },
            "required": ["text"],
        },
        "gdscript_example": 'var label = Label.new()\nlabel.text = "太阳系"\nlabel.add_theme_font_size_override("font_size", 64)\nlabel.set_anchors_preset(Control.PRESET_CENTER_TOP)\nadd_child(label)\ncreate_tween().tween_property(label, "modulate:a", 0.0, 3.0).set_delay(2.0)',
    })
    skills.append({
        "name": "show_subtitle",
        "description": "显示字幕。Show a subtitle.",
        "category": "text",
        "parameters": {
            "type": "object",
            "properties": {
                "text": {"type": "string", "description": "字幕文字 / subtitle text"},
                "duration": {"type": "number", "description": "显示秒 / display seconds"},
            },
            "required": ["text"],
        },
        "gdscript_example": 'var sub = Label.new()\nsub.text = "地球是第三颗行星"\nsub.add_theme_font_size_override("font_size", 24)\nsub.position = Vector2(0, get_viewport().size.y - 60)\nsub.size = Vector2(get_viewport().size.x, 40)\nsub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER\nadd_child(sub)',
    })

    return skills


# ============================================================================
# SkillRegistry / Skill 注册表
# ============================================================================

class SkillRegistry:
    """Skill 注册表 / Skill Registry

    加载并管理所有 Skill，提供 LLM tool 格式转换。
    Loads and manages all Skills, provides LLM tool format conversion.

    Usage:
        reg = SkillRegistry()
        reg.load()
        tools = reg.to_tools()          # OpenAI tool calling 格式
        summary = reg.summary()         # 简洁摘要
        skill = reg.get_skill("spawn_character")
    """

    def __init__(self, skills_dir: str | Path | None = None):
        """初始化 / Initialize

        Args:
            skills_dir: Skill JSON 目录，None 则用默认 core_engine/skills/
                        Skill JSON directory, None for default core_engine/skills/
        """
        self.skills_dir = Path(skills_dir) if skills_dir else (CORE_ENGINE_DIR / "skills")
        # name → skill 定义 / name → skill definition
        self._skills: dict[str, dict[str, Any]] = {}
        self._loaded = False

    def load(self) -> None:
        """加载所有 Skill / Load all skills

        先加载内置 30 个，再用外部 JSON 覆盖/扩展。
        Loads 30 builtin first, then external JSON overrides/extends.
        """
        self._skills = {}

        # 1. 内置 Skill / Builtin skills
        for skill in _builtin_skills():
            self._skills[skill["name"]] = skill

        # 2. 外部 JSON 覆盖/扩展 / External JSON override/extend
        # 必需字段：name、description（to_tools/summary 直接访问，缺失会 KeyError）
        # Required fields: name, description (accessed directly, missing causes KeyError)
        required_fields = ("name", "description")
        if self.skills_dir.exists():
            for json_file in self.skills_dir.glob("*.json"):
                try:
                    with open(json_file, "r", encoding="utf-8") as f:
                        data = json.load(f)
                    if isinstance(data, list):
                        for skill in data:
                            if self._validate_skill(skill, json_file, required_fields):
                                self._skills[skill["name"]] = skill
                    elif isinstance(data, dict):
                        if self._validate_skill(data, json_file, required_fields):
                            self._skills[data["name"]] = data
                except (json.JSONDecodeError, OSError) as e:
                    logger.warning(f"Skill 加载失败 / Skill load failed {json_file}: {e}")

        self._loaded = True
        logger.info(f"已加载 {len(self._skills)} 个 Skill / Loaded {len(self._skills)} skills")

    def _ensure_loaded(self) -> None:
        """确保已加载 / Ensure loaded"""
        if not self._loaded:
            self.load()

    @staticmethod
    def _validate_skill(
        skill: Any, source: Path, required_fields: tuple[str, ...]
    ) -> bool:
        """校验单个 Skill 结构完整性 / Validate a single skill's structure

        中文：检查必需字段是否存在且非空，缺失则记录 warning 并返回 False（跳过该 Skill）。
        English: Checks required fields exist and are non-empty; logs warning and
                 returns False (skip the skill) if any are missing.
        """
        if not isinstance(skill, dict):
            logger.warning(
                f"Skill 结构非法（非对象）/ Invalid skill (not an object): {source}"
            )
            return False
        missing = [f for f in required_fields if not skill.get(f)]
        if missing:
            logger.warning(
                f"Skill 缺少必需字段 / Skill missing required fields "
                f"{missing}: {source}"
            )
            return False
        return True

    # ===== 查询 / Query =====

    def list_skills(self, category: str | None = None) -> list[dict[str, Any]]:
        """列出所有 Skill / List all skills

        Args:
            category: 可选分类过滤 / Optional category filter

        Returns:
            Skill 定义列表 / Skill definition list
        """
        self._ensure_loaded()
        skills = list(self._skills.values())
        if category:
            skills = [s for s in skills if s.get("category") == category]
        return skills

    def get_skill(self, name: str) -> dict[str, Any] | None:
        """按名称获取 Skill / Get skill by name"""
        self._ensure_loaded()
        return self._skills.get(name)

    def list_categories(self) -> list[str]:
        """列出所有分类 / List all categories"""
        self._ensure_loaded()
        cats = sorted({s.get("category", "other") for s in self._skills.values()})
        return cats

    # ===== LLM 格式转换 / LLM Format Conversion =====

    def to_tools(self, enabled_only: list[str] | None = None) -> list[dict[str, Any]]:
        """转换为 OpenAI tool calling 格式 / Convert to OpenAI tool-calling format

        返回 [{"type":"function","function":{...}}] 供 LLM 调用。
        Returns [{"type":"function","function":{...}}] for LLM tool calling.

        Args:
            enabled_only: 仅返回名称在此列表中的 skill 的 tool；
                          None 表示全部（兼容旧行为）/ Filter to these skill names; None = all
        """
        self._ensure_loaded()
        enabled_set = set(enabled_only) if enabled_only is not None else None
        tools = []
        for skill in self._skills.values():
            # 项目级启用过滤 / Project-level enabled filter
            if enabled_set is not None and skill["name"] not in enabled_set:
                continue
            tools.append({
                "type": "function",
                "function": {
                    "name": skill["name"],
                    "description": skill["description"],
                    "parameters": skill.get("parameters", {"type": "object", "properties": {}}),
                },
            })
        return tools

    def summary(
        self,
        enabled_only: list[str] | None = None,
        with_examples: bool = False,
    ) -> str:
        """生成简洁摘要（注入 system prompt 用）/ Generate concise summary

        按分类列出 Skill 名称与描述，可选附带 GDScript 示例（防幻觉）。
        Lists skills by category with names and descriptions, optionally with
        GDScript examples (anti-hallucination).

        Args:
            enabled_only: 仅列出名称在此列表中的 skill；None 表示全部 / Filter; None = all
            with_examples: 是否附带 gdscript_example 代码片段 / Include gdscript_example snippets
        """
        self._ensure_loaded()
        enabled_set = set(enabled_only) if enabled_only is not None else None
        lines: list[str] = []
        for cat in self.list_categories():
            cat_skills = [s for s in self.list_skills(category=cat)
                          if enabled_set is None or s["name"] in enabled_set]
            if not cat_skills:
                continue
            lines.append(f"### {cat}")
            for skill in cat_skills:
                lines.append(f"- {skill['name']}: {skill['description']}")
                # 附带 GDScript 示例（防幻觉关键）/ Include GDScript example (anti-hallucination)
                if with_examples and skill.get("gdscript_example"):
                    example = skill["gdscript_example"].strip()
                    lines.append(f"  ```gdscript\n  {example}\n  ```")
        return "\n".join(lines)

    def count(self) -> int:
        """Skill 总数 / Total skill count"""
        self._ensure_loaded()
        return len(self._skills)

    # ===== 自定义 Skill CRUD / Custom Skill CRUD =====

    # 自定义 skill 文件名前缀 / Custom skill filename prefix
    _CUSTOM_PREFIX = "custom_"
    # 合法 skill 名称模式 / Valid skill name pattern
    _NAME_PATTERN = re.compile(r"^[a-z_][a-z0-9_]*$")

    def _custom_skill_path(self, name: str) -> Path:
        """获取自定义 skill 文件路径 / Get custom skill file path"""
        return self.skills_dir / f"{self._CUSTOM_PREFIX}{name}.json"

    def is_custom(self, name: str) -> bool:
        """判断 skill 是否为自定义 / Check whether a skill is custom

        中文：通过检查 custom_{name}.json 文件是否存在判断。
        English: Checks existence of custom_{name}.json file.
        """
        self._ensure_loaded()
        return self._custom_skill_path(name).exists()

    def add_custom_skill(self, skill: dict[str, Any]) -> dict[str, Any]:
        """创建自定义 skill / Create a custom skill

        中文：校验名称（必需、合法、唯一）、描述（必需）、分类；
             补默认 parameters/gdscript_example；写 custom_{name}.json；热重载。
        English: Validates name (required, valid, unique), description (required), category;
                 fills default parameters/gdscript_example; writes custom_{name}.json; hot-reloads.

        Args:
            skill: skill 定义 dict / Skill definition dict

        Returns:
            创建后的 skill 定义 / Created skill definition

        Raises:
            ValueError: 名称缺失/非法/重复 / Name missing/invalid/duplicate
        """
        self._ensure_loaded()
        name = skill.get("name", "")
        if not name:
            raise ValueError("skill name 必需 / skill name is required")
        if not self._NAME_PATTERN.match(name):
            raise ValueError(
                f"skill name 非法 / invalid skill name: {name} "
                f"(需匹配 / must match {self._NAME_PATTERN.pattern})"
            )
        if name in self._skills:
            raise ValueError(f"skill 已存在 / skill already exists: {name}")
        if not skill.get("description"):
            raise ValueError("skill description 必需 / skill description is required")

        # 补默认字段 / Fill defaults
        normalized = {
            "name": name,
            "description": skill["description"],
            "category": skill.get("category", "other"),
            "parameters": skill.get("parameters", {"type": "object", "properties": {}}),
            "gdscript_example": skill.get("gdscript_example", ""),
        }

        # 确保目录存在 / Ensure directory exists
        self.skills_dir.mkdir(parents=True, exist_ok=True)

        # 写文件 / Write file
        path = self._custom_skill_path(name)
        with open(path, "w", encoding="utf-8") as f:
            json.dump(normalized, f, ensure_ascii=False, indent=2)

        # 热重载 / Hot reload
        self.load()
        logger.info(f"自定义 skill 已创建 / Custom skill created: {name}")
        return normalized

    def update_custom_skill(self, name: str, updates: dict[str, Any]) -> dict[str, Any]:
        """更新自定义 skill / Update a custom skill

        中文：仅允许更新 custom_ 前缀文件的 skill；读原文件合并 updates；写回；热重载。
        English: Only allows updating custom_ prefixed skills; merges updates; writes back; reloads.

        Args:
            name: skill 名称 / Skill name
            updates: 要更新的字段 / Fields to update

        Returns:
            更新后的 skill 定义 / Updated skill definition

        Raises:
            ValueError: 非自定义 skill / Not a custom skill
        """
        self._ensure_loaded()
        path = self._custom_skill_path(name)
        if not path.exists():
            raise ValueError(
                f"非自定义 skill，无法更新 / Not a custom skill, cannot update: {name}"
            )

        # 读原文件 / Read original
        with open(path, "r", encoding="utf-8") as f:
            original = json.load(f)

        # 合并更新（不允许改 name）/ Merge updates (name immutable)
        for k, v in updates.items():
            if k == "name":
                continue  # 名称不可改 / Name immutable
            original[k] = v

        # 写回 / Write back
        with open(path, "w", encoding="utf-8") as f:
            json.dump(original, f, ensure_ascii=False, indent=2)

        # 热重载 / Hot reload
        self.load()
        logger.info(f"自定义 skill 已更新 / Custom skill updated: {name}")
        return original

    def delete_custom_skill(self, name: str) -> bool:
        """删除自定义 skill / Delete a custom skill

        中文：仅允许删 custom_ 前缀文件；内置 skill 不可删。删后热重载。
        English: Only allows deleting custom_ prefixed files; builtin skills cannot be deleted.
                 Hot-reloads after deletion.

        Args:
            name: skill 名称 / Skill name

        Returns:
            是否删除成功 / Whether deleted

        Raises:
            ValueError: 非自定义 skill / Not a custom skill
        """
        self._ensure_loaded()
        path = self._custom_skill_path(name)
        if not path.exists():
            raise ValueError(
                f"非自定义 skill，无法删除 / Not a custom skill, cannot delete: {name}"
            )
        path.unlink()
        # 热重载 / Hot reload
        self.load()
        logger.info(f"自定义 skill 已删除 / Custom skill deleted: {name}")
        return True


# ============================================================================
# 模块级单例 / Module-level Singleton
# ============================================================================

_registry: SkillRegistry | None = None


def get_skill_registry() -> SkillRegistry:
    """获取全局 SkillRegistry 单例 / Get global SkillRegistry singleton"""
    global _registry
    if _registry is None:
        _registry = SkillRegistry()
        _registry.load()
    return _registry
