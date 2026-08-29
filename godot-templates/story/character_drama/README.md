# 角色剧情模板 / Character Drama Template

> **模板ID / Template ID**: `story/character_drama`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 90秒 / 90s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 3
> **双输出 / Dual Output**: 视频（多机位+对话+旁白）+ 游戏（分支选择）/ Video (multi-camera + dialogue + narration) + Game (branch choices)

---

## 概述 / Overview

本模板用于生成角色剧情内容，由角色对话与动作推动剧情发展。同一份 Godot 项目可输出：
This template generates character drama content driven by dialogue and actions. One Godot project outputs:

- **视频模式**：多摄像机机位切换 + 对话气泡逐字显示 + 旁白叙述
  **Video mode**: multi-camera switching + typewriter dialogue + narration
- **游戏模式**：关键剧情点出现分支选择，用户选择影响故事走向
  **Game mode**: branch choices at key plot points, user choice affects story

模式切换通过 `Engine.is_in_movie_maker_mode()` 自动判断，无需用户干预。
Mode is auto-detected via `Engine.is_in_movie_maker_mode()`, no user intervention needed.

---

## 填充点列表 / Fill Points

AI 需要填充以下 4 个填充点：
AI must fill the following 4 fill points:

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `characters` | list | 角色设定（外观/性格）/ Character settings |
| `script` | list | 剧本（场景+对话+动作+机位）/ Script with scenes/dialogue/actions |
| `branches` | list | 分支选项（2-3个决策点）/ Branch choices |
| `scene_desc` | text | 场景描述（环境/天气/时间）/ Scene description |

---

## 填充指南 / Filling Guide

### 1. characters（角色设定 / Characters）

**位置 / Location**: `scripts/main.gd` → `_spawn_characters()` 函数
**Function**: `scripts/main.gd` → `_spawn_characters()`

**标记 / Markers**:
```
# BLOCK: characters
# AI_FILL: characters
```

**填充格式 / Fill Format**:
```gdscript
var characters_data = [
    {
        "name": "小明 / Xiao Ming",
        "color": Color(0.6, 0.8, 1.0),   # 主题色 / Theme color
        "position": Vector3(-1.5, 0, 0),  # 初始位置 / Initial position
        "model_path": "res://assets/characters/ming.glb"  # 模型路径（可空）
    },
    {
        "name": "小红 / Xiao Hong",
        "color": Color(1.0, 0.6, 0.7),
        "position": Vector3(1.5, 0, 0),
        "model_path": ""
    },
]
```

**字段说明 / Field Description**:
- `name`: 角色名（建议中英双语）/ Character name (bilingual)
- `color`: 主题色（用于占位模型和名称标签）/ Theme color (for placeholder & label)
- `position`: 初始位置（Vector3）/ Initial position
- `model_path`: GLB 模型路径（空则用占位胶囊体）/ GLB model path (empty = placeholder capsule)

**说明 / Notes**:
- 最多 3 个角色 / Max 3 characters
- 无模型时生成彩色胶囊体占位 / Generates colored capsule placeholder when no model
- 角色添加到 `Characters` 节点下 / Characters added under `Characters` node

### 2. script（剧本 / Script）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数
**Function**: `scripts/main.gd` → `_play_script()`

**标记 / Markers**:
```
# BLOCK: script
# AI_FILL: script
```

**填充格式 / Fill Format**:
```gdscript
var script_data = [
    {
        "scene": "开场 / Opening",
        "camera": {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO},
        "narration": "在一个安静的下午... / On a quiet afternoon...",
        "dialogue": [
            {"speaker": 0, "text": "你好！/ Hello!"},
            {"speaker": 1, "text": "你好，很高兴见到你。/ Hi, nice to meet you."},
        ],
        "actions": [
            {"character": 0, "action": "walk", "target": Vector3(0, 0, 0)},
        ]
    },
    {
        "scene": "对话 / Conversation",
        "camera": {"position": Vector3(3, 2, 3), "look_at": Vector3.ZERO},
        "dialogue": [
            {"speaker": 0, "text": "今天天气真好。/ The weather is nice today."},
        ],
        "branch": "choice_1"  # 在游戏模式下触发分支 / Triggers branch in game mode
    },
]
```

**字段说明 / Field Description**:
- `scene`: 场景名称（用于调试）/ Scene name (for debugging)
- `camera`: 摄像机位置和注视点 / Camera position and look-at target
- `narration`: 旁白文字（可选，自动显示在顶部）/ Narration text (optional, shows at top)
- `dialogue`: 对话列表，speaker 为角色索引，text 为台词
  Dialogue list; speaker is character index, text is the line
- `actions`: 角色动作（可选）/ Character actions (optional)
- `branch`: 分支ID（可选，游戏模式下触发选择）/ Branch ID (optional, triggers choice in game mode)

**说明 / Notes**:
- speaker 索引从 0 开始，对应 characters 列表顺序
  Speaker index starts at 0, corresponds to characters list order
- 视频模式按顺序播放所有场景 / Video mode plays all scenes sequentially
- 游戏模式在 `branch` 字段处暂停等待选择 / Game mode pauses at `branch` for choice

### 3. branches（分支选项 / Branch Choices）

**位置 / Location**: `scripts/main.gd` → `_setup_branches()` 函数
**Function**: `scripts/main.gd` → `_setup_branches()`

**标记 / Markers**:
```
# BLOCK: branches
# AI_FILL: branches
```

**填充格式 / Fill Format**:
```gdscript
var branches_data = [
    {
        "id": "choice_1",
        "prompt": "小明应该怎么做？/ What should Xiao Ming do?",
        "options": [
            {"text": "邀请小红散步 / Invite for a walk", "next": "scene_walk"},
            {"text": "告别离开 / Say goodbye", "next": "scene_leave"},
        ]
    },
    {
        "id": "choice_2",
        "prompt": "接下来？/ What next?",
        "options": [
            {"text": "继续探索 / Keep exploring", "next": "scene_explore"},
            {"text": "回家 / Go home", "next": "scene_home"},
            {"text": "找朋友 / Find a friend", "next": "scene_friend"},
        ]
    },
]
```

**字段说明 / Field Description**:
- `id`: 分支唯一标识（与 script 中的 `branch` 字段对应）
  Unique branch ID (matches `branch` field in script)
- `prompt`: 选择提示文字 / Choice prompt text
- `options`: 选项列表，每个选项含 text（显示文字）和 next（下一场景名或脚本索引）
  Options list; each has text (display) and next (next scene name or script index)

**说明 / Notes**:
- 建议 2-3 个决策点 / 2-3 decision points recommended
- 每个决策点 2-3 个选项 / 2-3 options per decision point
- `next` 可以是场景名称或脚本索引（整数）/ next can be scene name or script index (int)
- 视频模式下分支自动选择第一个选项（默认路径）
  Video mode auto-selects first option (default path)

### 4. scene_desc（场景描述 / Scene Description）

**位置 / Location**: `scripts/main.gd` → `_setup_scene()` 函数
**Function**: `scripts/main.gd` → `_setup_scene()`

**标记 / Markers**:
```
# BLOCK: scene_desc
# AI_FILL: scene_desc
```

**填充格式 / Fill Format**:
```gdscript
var scene_desc = "一个阳光明媚的公园，绿树成荫，远处有喷泉。时间：下午3点。天气：晴。"
var scene_desc_en = "A sunny park with green trees and a fountain in the distance. Time: 3 PM. Weather: Clear."
```

**说明 / Notes**:
- 描述环境、天气、时间等 / Describe environment, weather, time, etc.
- AI 根据描述设置灯光、背景、雾效等
  AI sets lighting, background, fog, etc. based on description
- 留空则使用默认场景（室内中性光照）
  Empty = default scene (indoor neutral lighting)

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 生成角色并设置场景 / Spawn characters and setup scene
2. 按剧本顺序播放场景 / Play scenes sequentially
3. 多摄像机机位切换 / Multi-camera switching
4. 对话逐字显示（打字机效果）/ Typewriter dialogue effect
5. 旁白自动显示/隐藏 / Narration auto show/hide
6. 分支点自动选第一个选项 / Branch auto-selects first option
7. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 生成角色并设置场景 / Spawn characters and setup scene
2. 按剧本播放，到分支点暂停 / Play script, pause at branch points
3. 显示选择按钮，等待用户点击 / Show choice buttons, wait for click
4. 根据选择跳转到对应场景 / Jump to scene based on choice
5. 对话逐字显示，可点击加速 / Typewriter dialogue, click to speed up
6. 按 ESC 退出 / Press ESC to quit

---

## 约束 / Constraints

- 分辨率 / Resolution: 1080p (1920x1080)
- 帧率 / FPS: 30
- 渲染器 / Renderer: GL Compatibility（支持 Web 导出）/ Supports Web export
- 最大角色数 / Max characters: 3
- 角色模型 / Character models: GLB/GLTF 格式 / format

---

## 文件结构 / File Structure

```
story/character_drama/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（预置节点）/ Main scene (preset nodes)
├── scripts/
│   ├── main.gd                # 双输出根脚本 / Dual-output root script
│   ├── cinematic.gd           # 视频编排（机位+打字机）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（分支选择）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试 / GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
