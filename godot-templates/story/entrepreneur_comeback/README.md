# 创业逆袭模板 / Entrepreneur Comeback Template

> **模板ID / Template ID**: `story/entrepreneur_comeback`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 80秒 / 80s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 3
> **双输出 / Dual Output**: 视频（办公室切换+数据图表+路演高潮）+ 游戏（投资决策选择）/ Video (office switch + chart + roadshow) + Game (investment choices)

---

## 概述 / Overview

本模板用于生成抖音热门"创业逆袭"故事内容，展现创业者从失败到逆袭的历程。同一份 Godot 项目可输出：
This template generates TikTok-trending "entrepreneur comeback" content showing a founder's journey from failure to success. One Godot project outputs:

- **视频模式**：办公室场景切换 + 数据图表柱状图动画（估值上升）+ 路演/发布会高潮
  **Video mode**: office scene switching + bar chart animation (valuation rising) + roadshow climax
- **游戏模式**：在关键决策点选择（接受投资A/B/拒绝），影响公司估值走向
  **Game mode**: at key decisions choose (accept A/B/decline), affecting valuation trajectory

模式切换通过 `Engine.is_in_movie_maker_mode()` 自动判断，无需用户干预。
Mode is auto-detected via `Engine.is_in_movie_maker_mode()`, no user intervention needed.

---

## 填充点列表 / Fill Points

AI 需要填充以下 5 个填充点：
AI must fill the following 5 fill points:

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `founder` | list | 创始人设定（外观/性格）/ Founder settings |
| `startup_idea` | text | 创业项目设定（项目描述/估值起点）/ Startup project |
| `obstacles` | list | 障碍事件（资金/团队/竞品）/ Obstacle scenes |
| `breakthrough` | list | 突破点场景（路演/发布）/ Breakthrough scenes |
| `outcome` | list | 结局场景（成功/失败）/ Ending scenes |

---

## 填充指南 / Filling Guide

### 1. founder（创始人设定 / Founder）

**位置 / Location**: `scripts/main.gd` → `_spawn_characters()` 函数
**Function**: `scripts/main.gd` → `_spawn_characters()`

**标记 / Markers**:
```
# BLOCK: founder
# AI_FILL: founder
```

**填充格式 / Fill Format**:
```gdscript
var characters_data = [
    {
        "name": "陈默 / Chen Mo",
        "color": Color(0.3, 0.8, 0.6),   # 绿色=成长 / Green = growth
        "position": Vector3(0, 0, 0),
        "model_path": ""
    },
    {
        "name": "投资人 / Investor",
        "color": Color(1.0, 0.7, 0.3),   # 橙色=资本 / Orange = capital
        "position": Vector3(2.5, 0, 0),
        "model_path": ""
    },
    {
        "name": "合伙人 / Co-founder",
        "color": Color(0.6, 0.7, 1.0),   # 蓝色=信任 / Blue = trust
        "position": Vector3(-2.5, 0, 0),
        "model_path": ""
    },
]
```

**说明 / Notes**:
- 索引 0=创始人，1=投资人，2=合伙人 / Index 0=founder, 1=investor, 2=co-founder
- 最多 3 个角色 / Max 3 characters

### 2. startup_idea（创业项目 / Startup Idea）

**位置 / Location**: `scripts/main.gd` → `_setup_scene()` 函数
**Function**: `scripts/main.gd` → `_setup_scene()`

**标记 / Markers**:
```
# BLOCK: startup_idea
# AI_FILL: startup_idea
```

**填充格式 / Fill Format**:
```gdscript
var startup_idea = "一个面向年轻人的二手交易平台 / A peer-to-peer resale platform"
var startup_idea_en = "A peer-to-peer resale platform for young people"
current_valuation = 0.0  # 初始估值（百万）/ Initial valuation (millions)
```

**说明 / Notes**:
- 描述创业项目的核心价值 / Describe the startup's core value
- 初始估值通常为 0（从零开始）/ Initial valuation usually 0 (start from scratch)

### 3. obstacles（障碍事件 / Obstacles）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数，`obstacle_scenes` 变量
**Function**: `scripts/main.gd` → `_play_script()`, `obstacle_scenes` variable

**标记 / Markers**:
```
# AI_FILL: obstacles
```

**填充格式 / Fill Format**:
```gdscript
var obstacle_scenes = [
    {
        "scene": "创业起步 / Startup",
        "phase": "创业 / Founding",        # 阶段标签 / Phase label
        "valuation": 5.0,                   # 估值(百万) / Valuation (M)
        "camera": {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO},
        "narration": "三个人的团队，一间地下室.../ Three people, a basement...",
        "dialogue": [
            {"speaker": 0, "text": "我们的产品一定能改变行业。/ Our product will change the industry."},
        ],
        "actions": []
    },
    {
        "scene": "障碍-资金 / Obstacle - Funding",
        "phase": "融资 / Fundraising",
        "valuation": 8.0,
        "camera": {"position": Vector3(3, 2, 3), "look_at": Vector3.ZERO},
        "narration": "三个月后，资金链断裂。/ Three months later, funding broke.",
        "dialogue": [...],
        "actions": [],
        "branch": "choice_funding"          # 触发投资选择 / Triggers investment choice
    },
]
```

**字段说明 / Field Description**:
- `phase`: 阶段标签（右上角显示）/ Phase label (top-right)
- `valuation`: 估值（百万），驱动柱状图高度 / Valuation (M), drives bar height
- `branch`: 分支ID，触发投资决策 / Branch ID for investment decision

**说明 / Notes**:
- 建议 3 个障碍场景（起步+资金+团队）/ 3 obstacle scenes recommended
- 障碍场景带 `branch` 字段触发选择 / Obstacles have `branch` for choice

### 4. breakthrough（突破点 / Breakthrough）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数，`breakthrough_scenes` 变量
**Function**: `scripts/main.gd` → `_play_script()`, `breakthrough_scenes` variable

**标记 / Markers**:
```
# AI_FILL: breakthrough
```

**填充格式 / Fill Format**:
```gdscript
var breakthrough_scenes = [
    {
        "scene": "突破-路演 / Breakthrough - Roadshow",
        "phase": "路演 / Roadshow",
        "valuation": 50.0,
        "camera": {"position": Vector3(0, 3, 6), "look_at": Vector3.ZERO},
        "narration": "路演日，一切赌在这一场。/ Roadshow day, everything rides on this.",
        "dialogue": [
            {"speaker": 0, "text": "我们的用户增长了300%。/ Users grew 300%."},
        ],
        "actions": [{"character": 0, "action": "wave"}]
    },
]
```

**说明 / Notes**:
- 建议 1-2 个突破场景 / 1-2 breakthrough scenes recommended
- 估值应有明显跳跃（如 50M）/ Valuation should jump significantly

### 5. outcome（结局 / Outcome）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数，`outcome_scenes` 变量
**Function**: `scripts/main.gd` → `_play_script()`, `outcome_scenes` variable

**标记 / Markers**:
```
# AI_FILL: outcome
```

**填充格式 / Fill Format**:
```gdscript
var outcome_scenes = [
    {
        "scene": "成功-发布 / Success - Launch",
        "phase": "发布 / Launch",
        "valuation": 200.0,                  # 最高估值 / Highest valuation
        "camera": {"position": Vector3(0, 3, 5), "look_at": Vector3.ZERO},
        "narration": "从地下室到发布会.../ From basement to launch...",
        "dialogue": [...],
        "actions": [{"character": 0, "action": "wave"}]
    },
    {
        "scene": "失败结局 / Failure Ending",
        "phase": "终结 / End",
        "valuation": 0.0,                    # 估值归零 / Valuation to zero
        "camera": {"position": Vector3(0, 1, 3), "look_at": Vector3.ZERO},
        "narration": "创业九死一生.../ Startups are 9 deaths 1 life...",
        "dialogue": [...],
        "actions": []
    },
]
```

**说明 / Notes**:
- 必须包含成功和失败两个结局 / Must include both success and failure
- **失败结局必须是最后一个元素**（script_data 索引 5）/ Failure must be last (index 5)
- 成功估值最高，失败估值归零 / Success: max valuation, Failure: zero

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 生成角色并构建柱状图 / Spawn characters and build chart
2. 按剧本顺序播放场景 / Play scenes sequentially
3. 阶段标签更新（融资/路演/发布）/ Phase label updates
4. 估值显示更新 / Valuation display updates
5. 柱状图柱子逐根增长（估值可视化）/ Bar chart bars grow (valuation viz)
6. 多摄像机机位切换（办公室场景）/ Multi-camera (office scenes)
7. 对话逐字显示（打字机效果）/ Typewriter dialogue
8. 分支点自动选第一个选项 / Branch auto-selects first option
9. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 生成角色并构建柱状图 / Spawn characters and build chart
2. 按剧本播放，到决策点暂停 / Play script, pause at decisions
3. 显示投资选择按钮（A/B/拒绝）/ Show investment choice buttons
4. 拒绝→跳转失败结局 / Decline → failure ending
5. 接受→推进到下一个场景 / Accept → advance
6. 柱状图随估值增长 / Bar chart grows with valuation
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
story/entrepreneur_comeback/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（含 WorldEnvironment/DataChart）/ Main scene
├── scripts/
│   ├── main.gd                # 双输出根脚本 / Dual-output root script
│   ├── cinematic.gd           # 视频编排（柱状图+办公室切换）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（投资决策）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试 / GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
