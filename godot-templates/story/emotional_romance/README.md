# 情感爱情模板 / Emotional Romance Template

> **模板ID / Template ID**: `story/emotional_romance`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 60秒 / 60s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 2
> **双输出 / Dual Output**: 视频（多地点转换+打字机对话+情绪BGM）+ 游戏（点击推进）/ Video (location transitions + typewriter + mood BGM) + Game (click advance)

---

## 概述 / Overview

本模板用于生成浪漫爱情故事，通过多场景地点转换与情绪音乐推进剧情。同一份 Godot 项目可输出：
This template generates romantic love stories driven by location transitions and mood music. One Godot project outputs:

- **视频模式**：场景地点灯光氛围转换 + 多摄像机机位切换 + 打字机对话 + 旁白叙述
  **Video mode**: location lighting transitions + multi-camera switching + typewriter dialogue + narration
- **游戏模式**：点击推进对话，点击加速打字机效果
  **Game mode**: click to advance dialogue, click to speed up typewriter

模式切换通过 `Engine.is_in_movie_maker_mode()` 自动判断，无需用户干预。
Mode is auto-detected via `Engine.is_in_movie_maker_mode()`, no user intervention needed.

---

## 填充点列表 / Fill Points

AI 需要填充以下 4 个填充点：
AI must fill the following 4 fill points:

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `characters` | list | 角色设定（2位主角外观/性格）/ Two romantic leads settings |
| `script` | list | 剧本（场景+对话+动作+机位+地点引用）/ Script with scenes/dialogue/actions/locations |
| `locations` | list | 场景地点（名称+灯光+氛围色+雾效）/ Location settings with lighting/mood/fog |
| `bgm_mood` | dict | 背景音乐情绪（情绪类型+音量+淡入时长）/ BGM mood configuration |

---

## 填充指南 / Filling Guide

### 1. characters（角色设定 / Characters）

**位置 / Location**: `scripts/main.gd` → `_spawn_characters()` 函数

**标记 / Markers**:
```
# BLOCK: characters
# AI_FILL: characters
```

**填充格式 / Fill Format**:
```gdscript
var characters_data: Array = [
    {
        "name": "林晨 / Lin Chen",
        "color": Color(0.5, 0.7, 1.0),
        "position": Vector3(-1.5, 0, 0),
        "model_path": ""
    },
    {
        "name": "苏晚 / Su Wan",
        "color": Color(1.0, 0.6, 0.7),
        "position": Vector3(1.5, 0, 0),
        "model_path": ""
    },
]
```

### 2. locations（场景地点 / Locations）

**位置 / Location**: `scripts/main.gd` → `_setup_locations()` 函数

**填充格式 / Fill Format**:
```gdscript
locations_data = [
    {
        "name": "cafe",
        "display_name": "咖啡馆 / Cafe",
        "light_energy": 0.7,
        "light_color": Color(1.0, 0.85, 0.6),
        "bg_color": Color(0.12, 0.08, 0.05),
        "fog_enabled": false,
        "ambient_energy": 0.4
    },
]
```

### 3. bgm_mood（背景音乐情绪 / BGM Mood）

**位置 / Location**: `scripts/main.gd` → `_setup_bgm_mood()` 函数

**填充格式 / Fill Format**:
```gdscript
bgm_mood_data = {
    "mood": "warm_romantic",
    "volume_db": -6.0,
    "fade_in": 2.0,
    "tempo": "slow",
    "audio_path": ""
}
```

### 4. script（剧本 / Script）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数

**填充格式 / Fill Format**:
```gdscript
script_data = [
    {
        "scene": "邂逅 / Encounter",
        "location": "cafe",
        "camera": {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO},
        "narration": "那是一个秋日的午后……/ A quiet autumn afternoon...",
        "dialogue": [
            {"speaker": 0, "text": "你好，这里有人坐吗？/ Hi, is anyone sitting here?"},
            {"speaker": 1, "text": "没有，请坐。/ No, please go ahead."},
        ],
        "actions": []
    },
]
```

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

---

## 文件结构 / File Structure

```
story/emotional_romance/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（预置节点）/ Main scene (preset nodes)
├── scripts/
│   ├── main.gd                # 双输出根脚本 / Dual-output root script
│   ├── cinematic.gd           # 视频编排（地点转换+打字机）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（点击推进）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试 / GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
