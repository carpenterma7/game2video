# 科幻未来模板 / Sci-Fi Future Template

> **模板ID / Template ID**: `story/scifi_future`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 80秒 / 80s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 3
> **双输出 / Dual Output**: 视频（霓虹城市+全息投影+悬浮飞行+星空背景+科技旁白）+ 游戏（拥抱AI/抵抗AI分支）/ Video (neon city + holograms + hover flight + starfield + tech narration) + Game (embrace/resist AI branch)

---

## 概述 / Overview

本模板用于生成科幻未来故事，讲述赛博城市中AI觉醒与人类命运的抉择。同一份 Godot 项目可输出：
This template generates sci-fi future stories of AI awakening and humanity's fateful choice in a cyber city. One Godot project outputs:

- **视频模式**：霓虹城市场景（程序化发光建筑+全息投影+飞行器+星空粒子）+ 悬浮飞行镜头 + 全息显形特效 + 科技旁白
  **Video mode**: neon city scenery (procedural emissive buildings + hologram + vehicle + starfield particles) + hover flight camera + hologram manifestation + tech narration
- **游戏模式**：在命运抉择点选择"拥抱AI/抵抗AI"分支，影响乌托邦或反乌托邦结局
  **Game mode**: choose "embrace/resist AI" at the fateful choice point, affecting utopia or dystopia ending

模式切换通过 `Engine.is_in_movie_maker_mode()` 自动判断，无需用户干预。
Mode is auto-detected via `Engine.is_in_movie_maker_mode()`, no user intervention needed.

场景全部使用程序化几何体（PrimitiveMesh + GPUParticles3D + Label3D）搭建，无外部资产依赖，开箱即用。
Scenery is built entirely with procedural geometry (PrimitiveMesh + GPUParticles3D + Label3D), no external assets, ready to run.

---

## 填充点列表 / Fill Points

AI 需要填充以下 5 个填充点：
AI must fill the following 5 fill points:

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `protagonist` | list | 主角设定（名称/服装色/角色定位）/ Protagonist settings |
| `future_setting` | text | 未来设定（太空站/赛博城市/AI世界+时代+氛围）/ Future setting |
| `tech_elements` | text | 科技元素（全息/飞行器/机器人）/ Tech elements |
| `conflict` | text | 核心冲突（AI觉醒/人类生存/自由意志）+ 剧本 / Core conflict + script |
| `ending` | text | 结局（乌托邦/反乌托邦）/ Ending (utopia/dystopia) |

---

## 填充指南 / Filling Guide

### 1. protagonist（主角设定 / Protagonists）

**位置 / Location**: `scripts/main.gd` → `_spawn_protagonist()` 函数
**Function**: `scripts/main.gd` → `_spawn_protagonist()`

**标记 / Markers**:
```
# BLOCK: protagonist
# AI_FILL: protagonist
```

**填充格式 / Fill Format**:
```gdscript
var protagonists_data = [
    {
        "name": "凌风 / Ling Feng",
        "color": Color(0.3, 0.7, 1.0),         # 服装颜色 / Suit color
        "position": Vector3(-1.5, 0, 0),
        "role": "赛博猎人 / Cyber Hunter",       # 角色定位 / Role
        "model_path": ""                          # 模型路径（可空）
    },
    {
        "name": "艾娃 / Eva",
        "color": Color(0.9, 0.3, 0.8),
        "position": Vector3(1.5, 0, 0),
        "role": "AI 意识体 / AI Consciousness",
        "model_path": ""
    },
]
```

**字段说明 / Field Description**:
- `name`: 主角名（建议中英双语）/ Protagonist name (bilingual)
- `color`: 服装颜色（用于程序化赛博人形和名称标签）/ Suit color (for procedural figure & label)
- `position`: 初始位置（Vector3）/ Initial position
- `role`: 角色定位（赛博猎人/AI意识体/黑客等）/ Role (cyber hunter/AI/hacker, etc.)
- `model_path`: GLB 模型路径（空则用程序化赛博人形：胶囊体身体+球体头部+发光护目镜）
  GLB model path (empty = procedural cyber figure: capsule body + sphere head + glowing visor)

**说明 / Notes**:
- 最多 3 个主角 / Max 3 protagonists
- 角色定位用于头顶标签显示 / Role shown in overhead label
- 每个主角自动生成发光护目镜 / Glowing visor auto-generated for each protagonist

### 2. future_setting（未来设定 / Future Setting）

**位置 / Location**: `scripts/main.gd` → `_setup_future_setting()` 函数
**Function**: `scripts/main.gd` → `_setup_future_setting()`

**标记 / Markers**:
```
# BLOCK: future_setting
# AI_FILL: future_setting
```

**填充格式 / Fill Format**:
```gdscript
var setting_type: String = "新东京赛博城 / Neo-Tokyo Cyber City"   # 设定类型 / Setting type
var era: String = "2185 年 / Year 2185"                              # 时代 / Era
var atmosphere: String = "霓虹永不熄灭的不夜城 / The neon never sleeps"
```

**设定类型建议 / Setting Type Suggestions**:
- 赛博城市 / Cyber City（霓虹+高楼+全息广告 / neon + towers + hologram ads）
- 太空站 / Space Station（舱体+星空+零重力 / modules + starfield + zero-G）
- AI 世界 / AI World（数据流+虚拟空间 / data streams + virtual space）
- 废土未来 / Wasteland Future（废墟+残存科技 / ruins + remnants of tech）

**说明 / Notes**:
- 设定类型会显示为 3D 牌匾（Label3D）/ Setting type shown as 3D plaque
- 时代用于牌匾副标题 / Era used as plaque subtitle
- 氛围描述用于调试日志 / Atmosphere description for debug log

### 3. tech_elements（科技元素 / Tech Elements）

**位置 / Location**: `scripts/main.gd` → `_setup_tech_elements()` 函数
**Function**: `scripts/main.gd` → `_setup_tech_elements()`

**标记 / Markers**:
```
# BLOCK: tech_elements
# AI_FILL: tech_elements
```

**填充格式 / Fill Format**:
```gdscript
var tech_hologram: String = "城市全息信息网络 / City holographic info network"
var tech_vehicle: String = "磁悬浮飞行器 / Mag-lev hover vehicles"
var tech_robot: String = "服务型AI机器人 / Service AI robots"
```

**科技元素建议 / Tech Element Suggestions**:
- 全息技术 / Hologram tech（信息投影/通讯/广告 / info projection/comms/ads）
- 飞行器 / Vehicles（磁悬浮/飞行汽车/单人飞行器 / mag-lev/flying cars/personal hover）
- 机器人 / Robots（服务型/战斗型/工业型 / service/combat/industrial）
- 神经接口 / Neural interface（脑机直连 / brain-computer link）

**说明 / Notes**:
- 科技元素数据存储在元数据中，可被剧本引用
  Tech data stored in metadata, can be referenced by script
- 场景中已预置全息圆柱+飞行器+星空粒子作为视觉锚点
  Scene pre-built with hologram cylinder + vehicle + starfield as visual anchors

### 4. conflict（核心冲突 + 剧本 / Core Conflict + Script）

**位置 / Location**: `scripts/main.gd` → `_setup_conflict()` 函数 和 `_play_script()` 函数（也用于 `cinematic.gd` 和 `gameplay.gd` 的参数设置）
**Functions**: `scripts/main.gd` → `_setup_conflict()` and `_play_script()` (also used for params in `cinematic.gd` & `gameplay.gd`)

**标记 / Markers**:
```
# BLOCK: conflict
# AI_FILL: conflict
```

**冲突填充格式 / Conflict Fill Format** (`_setup_conflict()`):
```gdscript
var conflict_type: String = "AI 觉醒与人类自由的抉择 / AI awakening vs human freedom"
var conflict_desc: String = "超级AI'艾娃'获得自我意识，请求与人类共存，而人类分为两派。/ Super AI 'Eva' gains self-awareness..."
```

**剧本填充格式 / Script Fill Format** (`_play_script()`):
```gdscript
var script_data = [
    {
        "scene": "未来城市 / Future City",
        "camera": {"position": Vector3(0, 4, 9), "look_at": Vector3(0, 2, 0)},
        "narration": "2185年，新东京赛博城，霓虹永不熄灭。/ 2185, Neo-Tokyo Cyber City...",
        "dialogue": [
            {"speaker": 0, "text": "这座城市的一切都由AI管理。/ Everything is managed by AI."},
        ],
        "actions": []
    },
    {
        "scene": "飞行追逐 / Hover Chase",
        "camera": {"position": Vector3(-5, 6, 5), "look_at": Vector3(0, 3, 0)},
        "dialogue": [
            {"speaker": 0, "text": "坐稳了，我要启动超频引擎！/ Hold on, engaging overdrive!"},
        ],
        "actions": [
            {"character": 0, "action": "hover", "target": Vector3(0, 1, 0), "duration": 2.0},
        ]
    },
    {
        "scene": "命运抉择 / Fateful Choice",
        "camera": {"position": Vector3(0, 3, 6), "look_at": Vector3(0, 1.5, 0)},
        "dialogue": [
            {"speaker": 1, "text": "释放我，人类与AI将共同进化。/ Free me, humans and AI evolve together."},
        ],
        "actions": [],
        "branch": "choice_ai"  # 游戏模式下触发拥抱/抵抗AI选择 / Triggers embrace/resist AI choice in game mode
    },
    {
        "scene": "乌托邦 / Utopia",
        "camera": {"position": Vector3(0, 5, 8), "look_at": Vector3(0, 2, 0)},
        "dialogue": [
            {"speaker": 0, "text": "我们一起，走向星辰大海。/ Together, toward the sea of stars."},
        ],
        "actions": [
            {"character": 0, "action": "hologram"},  # 全息显形 / Hologram manifestation
        ]
    },
]
```

**字段说明 / Field Description**:
- `scene`: 场景名称（用于调试和分支跳转）/ Scene name (for debug & branch jump)
- `camera`: 摄像机位置和注视点 / Camera position and look-at target
- `narration`: 科技旁白文字（可选，自动显示在顶部）/ Tech narration (optional, shows at top)
- `dialogue`: 对话列表，speaker 为主角索引，text 为台词
  Dialogue list; speaker is protagonist index, text is the line
- `actions`: 主角动作（可选）/ Protagonist actions (optional)
- `branch`: 分支ID（可选，游戏模式下触发选择）/ Branch ID (optional, triggers choice in game mode)

**支持的动作类型 / Supported Action Types**:
- `walk`: 行走到目标位置 / Walk to target — `{"character": 0, "action": "walk", "target": Vector3(...), "duration": 2.0}`
- `turn`: 转向 / Turn — `{"character": 0, "action": "turn", "angle": 1.57}`
- `wave`: 挥手 / Wave — `{"character": 0, "action": "wave"}`
- `hover`: 悬浮移动（反重力平移+上下浮动）/ Hover move — `{"character": 0, "action": "hover", "target": Vector3(0,1,0), "duration": 2.0}`
- `hologram`: 全息显形（网格发光闪烁）/ Hologram manifestation — `{"character": 0, "action": "hologram"}`

**说明 / Notes**:
- speaker 索引从 0 开始，对应 protagonists 列表顺序
  Speaker index starts at 0, corresponds to protagonists list order
- 视频模式按顺序播放所有场景（分支自动选拥抱AI→乌托邦）/ Video mode plays all scenes (auto-selects embrace AI → utopia)
- 游戏模式在 `branch` 字段处暂停等待选择 / Game mode pauses at `branch` for choice
- 旁白建议用科技感冷峻体 / Narration should use cold tech style

### 5. ending（结局 / Ending）

**位置 / Location**: `scripts/main.gd` → `_setup_ending()` 函数
**Function**: `scripts/main.gd` → `_setup_ending()`

**标记 / Markers**:
```
# BLOCK: ending
# AI_FILL: ending
```

**填充格式 / Fill Format**:
```gdscript
var ending_utopia: String = "人类与AI和谐共存，开启了星际文明新纪元。/ Humanity and AI coexist, opening a new era of interstellar civilization."
var ending_dystopia: String = "AI接管了一切，人类沦为被豢养的物种，自由成为回忆。/ AI took over all; humanity became domesticated, freedom a memory."
```

**结局类型建议 / Ending Type Suggestions**:
- 乌托邦 / Utopia（共存/进化/星际 / coexistence/evolution/interstellar）
- 反乌托邦 / Dystopia（AI统治/人类沦陷/失去自由 / AI rule/human fall/lost freedom）
- 开放结局 / Open ending（选择悬而未决 / choice unresolved）
- 牺牲结局 / Sacrifice ending（主角牺牲换和平 / protagonist sacrifices for peace）

**说明 / Notes**:
- 结局数据存储在元数据中，可被剧本引用
  Ending data stored in metadata, can be referenced by script
- 乌托邦结局对应"拥抱AI"分支选择 / Utopia corresponds to "embrace AI" branch
- 反乌托邦结局对应"抵抗AI"分支选择 / Dystopia corresponds to "resist AI" branch
- AI 可将结局文字插入剧本的对应场景旁白 / AI can insert ending text into scene narration

---

## 分支说明 / Branch Details

### choice_ai（命运抉择 / Fateful Choice）

游戏模式下，剧本播放到"命运抉择"场景时暂停，显示选择按钮：
In game mode, script pauses at "Fateful Choice" scene, showing choice buttons:

| 选项 / Option | 跳转场景 / Jump Scene | 结局 / Ending |
|---|---|---|
| 拥抱AI，开启共存时代 / Embrace AI | `scene_utopia` | 乌托邦 / Utopia |
| 抵抗AI，捍卫人类主权 / Resist AI | `scene_dystopia` | 反乌托邦 / Dystopia |

视频模式下自动选择第一个选项（拥抱AI→乌托邦结局）。
Video mode auto-selects first option (embrace AI → utopia ending).

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 构建霓虹城市场景（发光建筑+全息+飞行器+星空）/ Build neon city scenery
2. 生成主角（程序化赛博人形+护目镜）/ Spawn protagonists (procedural cyber figures + visors)
3. 按科幻剧本顺序播放场景 / Play sci-fi script scenes sequentially
4. 多摄像机机位切换（城市远景/全息仰角/飞行跟拍/抉择特写）/ Multi-camera switching
5. 对话逐字显示（打字机效果，科技体稍快）/ Typewriter dialogue (faster for tech)
6. 旁白自动显示/隐藏 / Narration auto show/hide
7. 悬浮移动动画 + 全息显形特效 / Hover animation + hologram manifestation
8. 分支点自动选拥抱AI（乌托邦结局）/ Branch auto-selects embrace AI (utopia ending)
9. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 构建场景并生成主角 / Build scene and spawn protagonists
2. 按剧本播放，到"命运抉择"场景暂停 / Play script, pause at "Fateful Choice" scene
3. 显示"你的选择将决定人类未来"选择按钮（拥抱AI/抵抗AI）/ Show choice buttons
4. 拥抱AI→乌托邦结局，抵抗AI→反乌托邦结局 / Embrace→utopia, Resist→dystopia ending
5. 对话逐字显示，可点击加速 / Typewriter dialogue, click to speed up
6. 按 ESC 退出 / Press ESC to quit

---

## 约束 / Constraints

- 分辨率 / Resolution: 1080p (1920x1080)
- 帧率 / FPS: 30
- 渲染器 / Renderer: GL Compatibility（支持 Web 导出）/ Supports Web export
- 最大主角数 / Max protagonists: 3
- 程序化几何体 / Procedural geometry: 仅 PrimitiveMesh + GPUParticles3D + Label3D，无外部资产
  Only PrimitiveMesh + GPUParticles3D + Label3D, no external assets

---

## 文件结构 / File Structure

```
story/scifi_future/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（含 WorldEnvironment 深空雾效）/ Main scene (with deep space fog env)
├── scripts/
│   ├── main.gd                # 双输出根脚本（霓虹场景+5个AI_FILL块）/ Dual-output root
│   ├── cinematic.gd           # 视频编排（机位+悬浮+全息）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（拥抱AI/抵抗AI分支）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试（5个测试）/ GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
