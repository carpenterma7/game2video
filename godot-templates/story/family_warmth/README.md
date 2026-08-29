# 亲情温暖模板 / Family Warmth Template

> **模板ID / Template ID**: `story/family_warmth`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 75秒 / 75s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 4
> **双输出 / Dual Output**: 视频（回忆场景+情感反转+关键台词）+ 游戏（点击推进）/ Video (memory scenes + twist + emotion lines) + Game (click advance)

---

## 概述 / Overview

本模板用于生成亲情温暖故事，通过回忆场景的怀旧色调与情感反转揭示深沉爱意。同一份 Godot 项目可输出：
This template generates family warmth stories with sepia-toned memories and an emotional twist revealing deep love. One Godot project outputs:

- **视频模式**：回忆场景（怀旧色调）→ 情感反转（全彩揭示）→ 关键情感台词
  **Video mode**: memory scenes (sepia) → emotional twist (full color reveal) → key emotion lines
- **游戏模式**：点击推进回忆，点击揭开反转真相
  **Game mode**: click to advance memories, click to reveal twist

---

## 填充点列表 / Fill Points

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `family_members` | list | 家庭成员设定（外观/性格/关系）/ Family member settings |
| `memory_scenes` | list | 回忆场景（年代+灯光+旁白+对话）/ Memory scenes with era/lighting/narration/dialogue |
| `twist` | dict | 情感反转（反转场景+灯光变化+揭示文字）/ Emotional twist with scene/lighting/reveal |
| `emotion_lines` | list | 关键情感台词（说话者+文字+情绪）/ Key emotional dialogue lines |

---

## 填充指南 / Filling Guide

### 1. family_members（家庭成员 / Family Members）

**位置 / Location**: `scripts/main.gd` → `_spawn_family_members()`

```gdscript
var family_data: Array = [
    {
        "name": "妈妈 / Mother",
        "color": Color(1.0, 0.7, 0.5),
        "position": Vector3(-1.5, 0, 0),
        "model_path": ""
    },
    {
        "name": "我 / Me",
        "color": Color(0.5, 0.7, 1.0),
        "position": Vector3(1.5, 0, 0),
        "model_path": ""
    },
]
```

### 2. memory_scenes（回忆场景 / Memory Scenes）

**位置 / Location**: `scripts/main.gd` → `_setup_memory_scenes()`

```gdscript
memory_scenes_data = [
    {
        "name": "童年记忆 / Childhood Memory",
        "era": "1998",
        "camera": {"position": Vector3(2, 2, 4), "look_at": Vector3.ZERO},
        "sepia_intensity": 0.6,        # 怀旧程度 / Nostalgia level
        "light_energy": 0.8,
        "light_color": Color(1.0, 0.85, 0.6),
        "bg_color": Color(0.1, 0.07, 0.03),
        "saturation": 0.3,             # 低饱和度 / Low saturation
        "narration": "那年夏天……/ That summer...",
        "dialogue": [
            {"speaker": 1, "text": "妈妈，我饿了。/ Mom, I'm hungry."},
            {"speaker": 0, "text": "马上就好。/ Almost ready."},
        ],
        "actions": []
    },
]
```

### 3. twist（情感反转 / Emotional Twist）

**位置 / Location**: `scripts/main.gd` → `_setup_twist()`

```gdscript
twist_data = {
    "scene_name": "真相 / The Truth",
    "trigger_after_scene": 2,          # 在第2个回忆场景后触发
    "camera": {"position": Vector3(0, 2, 3), "look_at": Vector3.ZERO},
    "light_change": "full_color",      # 从怀旧色变为全彩
    "light_energy": 1.2,
    "light_color": Color(1.0, 1.0, 1.0),
    "narration": "多年后我打开那封信……/ Years later I opened that letter...",
    "reveal_text": "信上写着：孩子，妈妈把一切都留给了你。/ The letter read: Child, I've left everything for you.",
    "visual_effect": "letter_appear",  # 信件出现效果
    "pause_before_reveal": 2.0
}
```

### 4. emotion_lines（关键情感台词 / Key Emotion Lines）

**位置 / Location**: `scripts/main.gd` → `_setup_emotion_lines()`

```gdscript
emotion_lines_data = [
    {"speaker": 1, "text": "妈，对不起，我以前不懂事。/ Mom, I'm sorry.", "emotion": "regret"},
    {"speaker": 1, "text": "我现在才明白……/ Now I understand...", "emotion": "realization"},
    {"speaker": 0, "text": "傻孩子，妈妈从来不怪你。/ Silly child, Mom never blamed you.", "emotion": "forgiveness"},
    {"speaker": 1, "text": "妈，我回来了。/ Mom, I'm home.", "emotion": "love"},
]
```

---

## 三阶段叙事结构 / Three-Phase Narrative Structure

1. **回忆阶段（怀旧色调）**：多个年代的回忆场景，低饱和度暖色调
   **Memory phase (sepia)**: multiple era scenes with low saturation warm tones
2. **反转阶段（全彩揭示）**：灯光从怀旧切换到全彩，揭示物（信件）出现
   **Twist phase (full color)**: lighting switches to full color, reveal object appears
3. **情感台词阶段**：关键情感对话，传递核心主题
   **Emotion lines phase**: key emotional dialogue conveying core theme

---

## 文件结构 / File Structure

```
story/family_warmth/
├── project.godot
├── scenes/
│   └── main.tscn              # 含 WorldEnvironment（色彩调整）+ EraLabel
├── scripts/
│   ├── main.gd                # 双输出根脚本（家庭成员+回忆+反转+台词）
│   ├── cinematic.gd           # 视频编排（三阶段叙事）
│   └── gameplay.gd            # 交互逻辑（点击推进+揭示）
├── tests/
│   └── test_main.gd
├── template.json
└── README.md
```
