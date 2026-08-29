# 治愈系日常模板 / Healing Daily Template

> **模板ID / Template ID**: `story/healing_daily`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 45秒 / 45s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 1
> **双输出 / Dual Output**: 视频（日常场景+治愈旁白+情绪视觉）+ 游戏（点击推进）/ Video (daily scenes + healing narration + mood visuals) + Game (click advance)

---

## 概述 / Overview

本模板用于生成治愈系日常短片，通过温柔旁白与情绪视觉元素营造宁静氛围。同一份 Godot 项目可输出：
This template generates healing daily life shorts with gentle narration and mood visuals. One Godot project outputs:

- **视频模式**：日常场景灯光流转 + 治愈旁白 + 情绪视觉元素（粒子/光晕）
  **Video mode**: daily scene lighting transitions + healing narration + mood visuals (particles/glow)
- **游戏模式**：点击推进场景，享受宁静日常
  **Game mode**: click to advance scenes, enjoy peaceful daily life

---

## 填充点列表 / Fill Points

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `character` | dict | 主角设定（外观/性格，单人）/ Single protagonist settings |
| `daily_scene` | list | 日常场景（时间+活动+灯光+机位）/ Daily scenes with time/activity/lighting/camera |
| `narration` | list | 治愈旁白文本（每个场景一句）/ Healing narration text per scene |
| `mood_items` | list | 情绪视觉元素（粒子/光晕/色彩）/ Mood visual elements |

---

## 填充指南 / Filling Guide

### 1. character（主角设定 / Protagonist）

**位置 / Location**: `scripts/main.gd` → `_spawn_character()`

```gdscript
var character_data: Dictionary = {
    "name": "小暖 / Xiao Nuan",
    "color": Color(0.9, 0.8, 0.7),
    "position": Vector3(0, 0, 0),
    "model_path": ""
}
```

### 2. daily_scene（日常场景 / Daily Scenes）

**位置 / Location**: `scripts/main.gd` → `_setup_daily_scenes()`

```gdscript
daily_scenes_data = [
    {
        "name": "清晨 / Morning",
        "time": "07:00",
        "activity": "泡一杯咖啡 / Making coffee",
        "camera": {"position": Vector3(2, 1.8, 3), "look_at": Vector3(0, 1, 0)},
        "light_energy": 0.6,
        "light_color": Color(1.0, 0.8, 0.5),
        "bg_color": Color(0.1, 0.08, 0.05),
        "character_position": Vector3(0, 0, 0),
        "ambient_energy": 0.4
    },
]
```

### 3. narration（治愈旁白 / Healing Narration）

**位置 / Location**: `scripts/main.gd` → `_setup_narration()`

```gdscript
narration_data = [
    "每一个清晨，都是生活写给我们的情书。/ Every morning is a love letter from life.",
    "阳光落在书页上，时光也变得温柔。/ Sunlight falls on the pages, and time grows gentle.",
]
```

### 4. mood_items（情绪视觉元素 / Mood Visual Elements）

**位置 / Location**: `scripts/main.gd` → `_setup_mood_items()`

```gdscript
mood_items_data = [
    {
        "name": "morning_dust",
        "type": "particles",    # 或 "glow"
        "color": Color(1.0, 0.9, 0.6, 0.3),
        "position": Vector3(0, 2.5, 0),
        "amount": 30,
        "scene_index": 0         # 在第 0 个场景显示
    },
]
```

---

## 文件结构 / File Structure

```
story/healing_daily/
├── project.godot
├── scenes/
│   └── main.tscn
├── scripts/
│   ├── main.gd                # 双输出根脚本（单人主角+场景+旁白+情绪元素）
│   ├── cinematic.gd           # 视频编排（场景流转+旁白+情绪元素）
│   └── gameplay.gd            # 交互逻辑（点击推进）
├── tests/
│   └── test_main.gd
├── template.json
└── README.md
```
