# 职场故事模板 / Workplace Drama Template

> **模板ID / Template ID**: `story/workplace_drama`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 70秒 / 70s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 3
> **双输出 / Dual Output**: 视频（工位/会议室+deadline倒计时+关系值）+ 游戏（硬刚/圆滑/求助选择）/ Video (workstation/meeting + deadline + relation) + Game (confront/smooth/help choices)

---

## 概述 / Overview

本模板用于生成抖音热门"职场故事"内容，展现职场人在项目攻坚中面对冲突与 deadline 的抉择。同一份 Godot 项目可输出：
This template generates TikTok-trending "workplace drama" content showing professionals facing conflicts and deadlines during project crunches. One Godot project outputs:

- **视频模式**：工位/会议室场景切换 + deadline倒计时（红色警示）+ 职场关系值实时显示 + 多机位对话
  **Video mode**: workstation/meeting switching + deadline countdown (red alert) + relationship display + multi-camera dialogue
- **游戏模式**：在冲突点选择（硬刚/圆滑/求助），影响职场关系值与结局走向
  **Game mode**: at conflict points choose (confront/smooth/help), affecting relationship & ending

模式切换通过 `Engine.is_in_movie_maker_mode()` 自动判断，无需用户干预。
Mode is auto-detected via `Engine.is_in_movie_maker_mode()`, no user intervention needed.

---

## 填充点列表 / Fill Points

AI 需要填充以下 5 个填充点：
AI must fill the following 5 fill points:

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `employee` | list | 主角员工设定（外观/性格）/ Protagonist employee settings |
| `colleagues` | list | 同事设定（盟友/对手）/ Colleague settings (ally/rival) |
| `project` | text | 核心项目设定（项目名/deadline天数）/ Core project settings |
| `conflicts` | list | 冲突事件场景（抢功/撤人）/ Conflict scenes |
| `resolution` | list | 解决与结局场景（成功/失败）/ Resolution & ending scenes |

---

## 填充指南 / Filling Guide

### 1. employee（主角员工 / Protagonist Employee）

**位置 / Location**: `scripts/main.gd` → `_spawn_characters()` 函数，`protagonist_data` 变量
**Function**: `scripts/main.gd` → `_spawn_characters()`, `protagonist_data` variable

**标记 / Markers**:
```
# BLOCK: employee
# AI_FILL: employee
```

**填充格式 / Fill Format**:
```gdscript
var protagonist_data: Array = [
    {
        "name": "苏然 / Su Ran",
        "color": Color(0.4, 0.8, 1.0),   # 主题色 / Theme color
        "position": Vector3(0, 0, 0),     # 初始位置 / Initial position
        "model_path": ""                  # GLB 模型路径（空=占位胶囊体）/ GLB path
    },
]
```

**字段说明 / Field Description**:
- `name`: 角色名（建议中英双语）/ Character name (bilingual)
- `color`: 主题色（用于占位模型和名称标签）/ Theme color
- `position`: 初始位置（Vector3）/ Initial position
- `model_path`: GLB 模型路径（空则用占位胶囊体）/ GLB model path (empty = placeholder)

**说明 / Notes**:
- 主角索引固定为 0 / Protagonist index is always 0
- 只需 1 个主角 / Only 1 protagonist needed

### 2. colleagues（同事 / Colleagues）

**位置 / Location**: `scripts/main.gd` → `_spawn_characters()` 函数，`colleagues_data` 变量
**Function**: `scripts/main.gd` → `_spawn_characters()`, `colleagues_data` variable

**标记 / Markers**:
```
# AI_FILL: colleagues
```

**填充格式 / Fill Format**:
```gdscript
var colleagues_data: Array = [
    {
        "name": "张经理 / Manager Zhang",
        "color": Color(1.0, 0.6, 0.3),    # 橙色=对手 / Orange = rival
        "position": Vector3(2.5, 0, 0),
        "model_path": ""
    },
    {
        "name": "李同事 / Colleague Li",
        "color": Color(0.6, 1.0, 0.5),    # 绿色=盟友 / Green = ally
        "position": Vector3(-2.5, 0, 0),
        "model_path": ""
    },
]
```

**说明 / Notes**:
- 索引 1=经理/对手，索引 2=同事/盟友 / Index 1=manager/rival, index 2=colleague/ally
- 最多 2 个同事（主角+同事=3 总数）/ Max 2 colleagues (total 3 with protagonist)
- 对话中 speaker 字段使用索引引用角色 / Dialogue speaker uses index

### 3. project（核心项目 / Core Project）

**位置 / Location**: `scripts/main.gd` → `_setup_scene()` 函数
**Function**: `scripts/main.gd` → `_setup_scene()`

**标记 / Markers**:
```
# BLOCK: project
# AI_FILL: project
```

**填充格式 / Fill Format**:
```gdscript
var project_name: String = "新一代电商平台重构 / Next-gen e-commerce platform rebuild"
var project_deadline: int = 30  # deadline 天数 / Deadline days
var project_desc: String = "公司年度核心项目，要求30天内完成重构上线。/ Company's core annual project."

deadline_days = project_deadline
```

**字段说明 / Field Description**:
- `project_name`: 项目名称（双语）/ Project name (bilingual)
- `project_deadline`: deadline 天数（驱动倒计时）/ Deadline days (drives countdown)
- `project_desc`: 项目描述（可留空）/ Project description (optional)

**说明 / Notes**:
- `deadline_days` 必须赋值，影响 UI 倒计时初始值 / Must assign deadline_days
- 天数越少场景越紧急（<=3天红色闪烁）/ Fewer days = more urgent (red ≤3 days)

### 4. conflicts（冲突事件 / Conflict Scenes）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数，`conflict_scenes` 变量
**Function**: `scripts/main.gd` → `_play_script()`, `conflict_scenes` variable

**标记 / Markers**:
```
# AI_FILL: conflicts
```

**填充格式 / Fill Format**:
```gdscript
var conflict_scenes: Array = [
    {
        "scene": "项目启动 / Project Kickoff",
        "location": "会议室 / Meeting Room",
        "deadline": 30,                    # 当前剩余天数 / Days remaining
        "camera": {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO},
        "narration": "公司年度核心项目，30天倒计时开始。/ 30-day countdown begins.",
        "dialogue": [
            {"speaker": 1, "text": "这个项目就交给你了。/ This project is yours."},
            {"speaker": 0, "text": "我一定全力以赴。/ I'll give it my all."},
        ],
        "actions": []
    },
    {
        "scene": "冲突一-抢功 / Conflict 1 - Credit Theft",
        "location": "工位 / Workstation",
        "deadline": 20,
        "camera": {"position": Vector3(2, 1.5, 3), "look_at": Vector3.ZERO},
        "narration": "你的方案被张经理据为己有。/ Your plan was claimed.",
        "dialogue": [
            {"speaker": 1, "text": "这个方案是我带团队做的。/ I led the team."},
            {"speaker": 0, "text": "（明明是我写的...）/ (I wrote this...)"},
        ],
        "actions": [],
        "branch": "choice_conflict_1"       # 触发硬刚/圆滑/求助选择 / Triggers choice
    },
]
```

**字段说明 / Field Description**:
- `scene`: 场景名称 / Scene name
- `location`: 场景位置（工位/会议室，用于氛围）/ Location (workstation/meeting)
- `deadline`: 当前剩余天数（驱动倒计时显示）/ Days remaining (drives countdown)
- `camera`: 摄像机位置和注视点 / Camera position and look-at
- `narration`: 旁白文字（可选）/ Narration (optional)
- `dialogue`: 对话列表，speaker 为角色索引 / Dialogue list, speaker is index
- `actions`: 角色动作（可选）/ Character actions (optional)
- `branch`: 分支ID（可选，触发选择）/ Branch ID (optional, triggers choice)

**说明 / Notes**:
- 建议 3 个冲突场景（启动+抢功+撤人）/ 3 conflict scenes recommended
- 带 `branch` 字段的场景会触发选择 / Scenes with `branch` trigger choices
- `branch` 值必须与 branches_data 中的 `id` 对应 / branch must match a branch id

### 5. resolution（解决与结局 / Resolution & Endings）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数，`resolution_scenes` 变量
**Function**: `scripts/main.gd` → `_play_script()`, `resolution_scenes` variable

**标记 / Markers**:
```
# AI_FILL: resolution
```

**填充格式 / Fill Format**:
```gdscript
var resolution_scenes: Array = [
    {
        "scene": "解决-攻坚 / Resolution - Final Push",
        "location": "工位 / Workstation",
        "deadline": 1,
        "camera": {"position": Vector3(0, 2, 4), "look_at": Vector3.ZERO},
        "narration": "最后一天，通宵攻坚。/ Last day, all-night push.",
        "dialogue": [
            {"speaker": 2, "text": "我帮你一起赶进度。/ I'll help you."},
            {"speaker": 0, "text": "谢谢你。/ Thank you."},
        ],
        "actions": [{"character": 0, "action": "wave"}]
    },
    {
        "scene": "成功结局-晋升 / Success - Promotion",
        "location": "会议室 / Meeting Room",
        "deadline": 0,
        "camera": {"position": Vector3(0, 3, 5), "look_at": Vector3.ZERO},
        "narration": "项目成功上线，你获得了晋升。/ Promoted!",
        "dialogue": [
            {"speaker": 1, "text": "恭喜晋升。/ Congratulations."},
            {"speaker": 0, "text": "感谢支持。/ Thanks."},
        ],
        "actions": [{"character": 0, "action": "wave"}]
    },
    {
        "scene": "失败结局-离职 / Failure - Resignation",
        "location": "工位 / Workstation",
        "deadline": 0,
        "camera": {"position": Vector3(0, 1, 3), "look_at": Vector3.ZERO},
        "narration": "项目失败，你选择了离开。/ Chose to leave.",
        "dialogue": [
            {"speaker": 0, "text": "换个环境会更好。/ New environment."},
        ],
        "actions": []
    },
]
```

**说明 / Notes**:
- 必须包含成功和失败两个结局 / Must include both success and failure
- **失败结局必须是最后一个元素**（script_data 索引 5）/ Failure must be last (index 5)
- 分支 `next` 值为 script_data 索引：3=解决, 5=失败 / Branch next values: 3=resolution, 5=failure

---

## 分支系统 / Branch System

### 分支选项结构 / Branch Option Structure

每个分支有 3 个选项（硬刚/圆滑/求助），每个选项含 `next` 和 `relation` 字段：
Each branch has 3 options (confront/smooth/help), each with `next` and `relation`:

```gdscript
{
    "id": "choice_conflict_1",
    "prompt": "张经理抢了你的方案功劳，你怎么做？/ What do you do?",
    "options": [
        {"text": "硬刚：当面对质 / Confront directly", "next": 2, "relation": -1},
        {"text": "圆滑：私下沟通 / Smooth: private talk", "next": 2, "relation": 1},
        {"text": "求助：找领导协调 / Seek help: ask boss", "next": 2, "relation": 2},
    ]
}
```

**字段说明 / Field Description**:
- `next`: 跳转的 script_data 索引（整数）/ Target script_data index (int)
- `relation`: 关系值变化（负=紧张，正=改善）/ Relation delta (negative=tense, positive=better)

**关系值状态 / Relationship Status**:
- `>= 3`: 优秀 / Excellent
- `>= 1`: 良好 / Good
- `>= 0`: 一般 / Normal
- `< 0`: 紧张 / Tense

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 生成角色并构建办公室装饰 / Spawn characters and build office decor
2. 按剧本顺序播放场景 / Play scenes sequentially
3. deadline倒计时更新（每场景不同天数）/ Deadline countdown updates per scene
4. 职场关系值自动推进（分支点选第一个选项）/ Relationship auto-progress
5. 多摄像机机位切换（工位/会议室）/ Multi-camera (workstation/meeting)
6. 对话逐字显示（打字机效果）/ Typewriter dialogue
7. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 生成角色并构建办公室装饰 / Spawn characters and build office decor
2. 按剧本播放，到冲突点暂停 / Play script, pause at conflicts
3. 显示硬刚/圆滑/求助选择按钮 / Show confront/smooth/help buttons
4. 选择后更新职场关系值并跳转 / Update relation & jump after choice
5. deadline倒计时随场景更新 / Deadline updates with scenes
6. 对话逐字显示，可点击加速 / Typewriter dialogue, click to speed up
7. 按 ESC 退出 / Press ESC to quit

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
story/workplace_drama/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（含 WorldEnvironment/Office）/ Main scene
├── scripts/
│   ├── main.gd                # 双输出根脚本 / Dual-output root script
│   ├── cinematic.gd           # 视频编排（倒计时+关系值）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（硬刚/圆滑/求助）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试 / GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
