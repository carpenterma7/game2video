# 励志奋斗模板 / Inspirational Struggle Template

> **模板ID / Template ID**: `story/inspirational_struggle`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 75秒 / 75s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 3
> **双输出 / Dual Output**: 视频（时间线推进+色调转变+励志旁白）+ 游戏（坚持/放弃选择）/ Video (timeline + tone shift + narration) + Game (persist/give-up choices)

---

## 概述 / Overview

本模板用于生成抖音热门"励志/奋斗类"故事内容，展现主角从低谷奋斗到成功的历程。同一份 Godot 项目可输出：
This template generates TikTok-trending "inspirational struggle" content showing a protagonist's journey from low point to success. One Godot project outputs:

- **视频模式**：时间线推进（日历/时钟动画）+ 低谷暗调→成功亮调的色调转变 + 励志旁白金句
  **Video mode**: timeline progression + tone shift (dark → bright) + motivational narration
- **游戏模式**：在低谷点选择"坚持/放弃"，放弃则进入失败结局，坚持推进剧情
  **Game mode**: at low points choose "persist/give up"; give up → failure ending, persist → advance

模式切换通过 `Engine.is_in_movie_maker_mode()` 自动判断，无需用户干预。
Mode is auto-detected via `Engine.is_in_movie_maker_mode()`, no user intervention needed.

---

## 填充点列表 / Fill Points

AI 需要填充以下 5 个填充点：
AI must fill the following 5 fill points:

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `protagonist` | list | 主角设定与起点（外观/背景）/ Protagonist settings & starting point |
| `low_points` | list | 低谷事件场景（暗调）/ Low point scenes (dark tone) |
| `turning_points` | list | 转折点场景（渐亮）/ Turning point scenes (brightening) |
| `success_scene` | list | 成功场景+失败结局（亮调）/ Success + failure ending |
| `motivational_lines` | list | 励志金句（高潮显示）/ Motivational quotes |

---

## 填充指南 / Filling Guide

### 1. protagonist（主角设定 / Protagonist）

**位置 / Location**: `scripts/main.gd` → `_spawn_characters()` 函数
**Function**: `scripts/main.gd` → `_spawn_characters()`

**标记 / Markers**:
```
# BLOCK: protagonist
# AI_FILL: protagonist
```

**填充格式 / Fill Format**:
```gdscript
var characters_data = [
    {
        "name": "林远 / Lin Yuan",
        "color": Color(0.5, 0.7, 1.0),   # 主题色（蓝色=冷静坚韧）/ Theme color
        "position": Vector3(0, 0, 0),     # 初始位置 / Initial position
        "model_path": ""                  # 模型路径（空=占位胶囊体）/ Model path
    },
    {
        "name": "导师 / Mentor",
        "color": Color(1.0, 0.8, 0.4),   # 金色=智慧 / Gold = wisdom
        "position": Vector3(2.5, 0, 0),
        "model_path": ""
    },
]
```

**说明 / Notes**:
- 主角索引 0，配角索引 1+ / Protagonist is index 0, supporting is 1+
- 最多 3 个角色 / Max 3 characters
- 颜色建议：主角冷色（蓝/绿），配角暖色（金/橙）/ Protagonist: cool tone, supporting: warm tone

### 2. low_points（低谷事件 / Low Points）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数，`low_scenes` 变量
**Function**: `scripts/main.gd` → `_play_script()`, `low_scenes` variable

**标记 / Markers**:
```
# AI_FILL: low_points
```

**填充格式 / Fill Format**:
```gdscript
var low_scenes = [
    {
        "scene": "低谷一 / Low Point 1",
        "date": "第1个月 / Month 1",       # 时间线日期显示 / Timeline date
        "tone": 0.2,                        # 色调 0-1（0=最暗）/ Tone 0-1
        "camera": {"position": Vector3(0, 1.5, 4), "look_at": Vector3.ZERO},
        "narration": "一切从最卑微的开始。/ It all starts from the humblest beginning.",
        "dialogue": [
            {"speaker": 0, "text": "我又失败了... / I failed again..."},
        ],
        "actions": [],
        "branch": "choice_low_1"            # 触发坚持/放弃选择 / Triggers persist/give-up
    },
]
```

**字段说明 / Field Description**:
- `date`: 时间线日期（右上角显示）/ Timeline date (top-right display)
- `tone`: 色调值 0-1，低谷建议 0.1-0.3 / Tone 0-1, low points: 0.1-0.3
- `branch`: 分支ID，触发坚持/放弃选择 / Branch ID for persist/give-up choice

**说明 / Notes**:
- 建议 2-3 个低谷场景 / 2-3 low point scenes recommended
- 每个低谷场景带 `branch` 字段触发选择 / Each has `branch` for choice

### 3. turning_points（转折点 / Turning Points）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数，`turning_scenes` 变量
**Function**: `scripts/main.gd` → `_play_script()`, `turning_scenes` variable

**标记 / Markers**:
```
# AI_FILL: turning_points
```

**填充格式 / Fill Format**:
```gdscript
var turning_scenes = [
    {
        "scene": "转折一 / Turning Point 1",
        "date": "第8个月 / Month 8",
        "tone": 0.6,                        # 渐亮 / Brightening
        "camera": {"position": Vector3(2, 2.5, 4), "look_at": Vector3.ZERO},
        "narration": "终于看到了一线希望。/ Finally, a glimmer of hope.",
        "dialogue": [
            {"speaker": 1, "text": "你的坚持开始有回报了。/ Your persistence is paying off."},
        ],
        "actions": [{"character": 0, "action": "wave"}]
    },
]
```

**说明 / Notes**:
- 建议 2 个转折场景 / 2 turning point scenes recommended
- 色调值 0.5-0.8（渐亮）/ Tone 0.5-0.8 (brightening)
- 无 branch 字段（自动推进）/ No branch (auto-advance)

### 4. success_scene（成功场景+失败结局 / Success + Failure Ending）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数，`success_scenes` 变量
**Function**: `scripts/main.gd` → `_play_script()`, `success_scenes` variable

**标记 / Markers**:
```
# AI_FILL: success_scene
```

**填充格式 / Fill Format**:
```gdscript
var success_scenes = [
    {
        "scene": "成功 / Success",
        "date": "第12个月 / Month 12",
        "tone": 1.0,                        # 最亮 / Brightest
        "camera": {"position": Vector3(0, 3, 5), "look_at": Vector3.ZERO},
        "narration": "一年，从谷底到山巅。/ One year, from valley to summit.",
        "motivational_index": 0,            # 显示励志金句索引 / Show quote index
        "dialogue": [
            {"speaker": 0, "text": "我做到了！/ I did it!"},
        ],
        "actions": [{"character": 0, "action": "wave"}]
    },
    {
        "scene": "失败结局 / Failure Ending",
        "date": "—",
        "tone": 0.1,                        # 最暗 / Darkest
        "camera": {"position": Vector3(0, 1, 3), "look_at": Vector3.ZERO},
        "narration": "放弃的人，永远到不了终点。/ Those who give up never reach the end.",
        "dialogue": [
            {"speaker": 0, "text": "如果当初再坚持一下... / If only I had persisted..."},
        ],
        "actions": []
    },
]
```

**字段说明 / Field Description**:
- `motivational_index`: 励志金句索引，高潮时居中大字显示 / Quote index, shown centered at climax
- 成功场景 tone=1.0（最亮），失败结局 tone=0.1（最暗）/ Success: tone=1.0, Failure: tone=0.1
- **失败结局必须是 success_scenes 的最后一个元素** / Failure ending must be last element

**说明 / Notes**:
- 必须包含成功场景和失败结局 / Must include both success and failure
- 失败结局索引为 script_data 最后一个 / Failure ending is last in script_data

### 5. motivational_lines（励志金句 / Motivational Lines）

**位置 / Location**: `scripts/main.gd` → `_setup_motivational_lines()` 函数
**Function**: `scripts/main.gd` → `_setup_motivational_lines()`

**标记 / Markers**:
```
# BLOCK: motivational_lines
# AI_FILL: motivational_lines
```

**填充格式 / Fill Format**:
```gdscript
motivational_lines = [
    "所有的坚持，终将闪闪发光。/ All persistence will eventually shine.",
    "低谷不是终点，是蓄力的起点。/ The low point is not the end, but the start of gathering strength.",
    "你吃过的苦，终会变成光。/ The hardships you endure will become light.",
]
```

**说明 / Notes**:
- 建议中英双语 / Bilingual recommended
- 金句在成功场景高潮时居中大字显示 / Shown centered at success climax
- 通过 `motivational_index` 索引引用 / Referenced via `motivational_index`
- 风格：简短有力，适合抖音传播 / Style: short and powerful, TikTok-friendly

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 生成角色并构建时间线 / Spawn characters and build timeline
2. 按剧本顺序播放场景 / Play scenes sequentially
3. 时间线日期推进显示 / Timeline date progression display
4. 色调随场景转变（暗→亮）/ Tone shifts with scenes (dark → bright)
5. 多摄像机机位切换 / Multi-camera switching
6. 对话逐字显示（打字机效果）/ Typewriter dialogue effect
7. 旁白自动显示/隐藏 / Narration auto show/hide
8. 励志金句在高潮场景居中显示 / Motivational quotes at climax
9. 分支点自动选"坚持"路径 / Branch auto-selects "persist" path
10. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 生成角色并构建时间线 / Spawn characters and build timeline
2. 按剧本播放，到低谷点暂停 / Play script, pause at low points
3. 显示"坚持/放弃"选择按钮 / Show persist/give-up choice buttons
4. 放弃→跳转失败结局 / Give up → failure ending
5. 坚持→推进到转折点 / Persist → advance to turning points
6. 色调随场景转变 / Tone shifts with scenes
7. 对话逐字显示，可点击加速 / Typewriter dialogue, click to speed up
8. 按 ESC 退出 / Press ESC to quit

---

## 约束 / Constraints

- 分辨率 / Resolution: 1080p (1920x1080)
- 帧率 / FPS: 30
- 渲染器 / Renderer: GL Compatibility（支持 Web 导出）/ Supports Web export
- 最大角色数 / Max characters: 3
- 程序化几何体 / Procedural geometry: 仅用 PrimitiveMesh + Label3D（无外部资产）/ PrimitiveMesh + Label3D only

---

## 文件结构 / File Structure

```
story/inspirational_struggle/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（含 WorldEnvironment/Timeline）/ Main scene
├── scripts/
│   ├── main.gd                # 双输出根脚本 / Dual-output root script
│   ├── cinematic.gd           # 视频编排（时间线+色调转变）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（坚持/放弃）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试 / GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
