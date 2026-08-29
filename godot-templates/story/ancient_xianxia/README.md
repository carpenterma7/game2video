# 古风仙侠模板 / Ancient Xianxia Template

> **模板ID / Template ID**: `story/ancient_xianxia`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 90秒 / 90s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 3
> **双输出 / Dual Output**: 视频（山水仙境+御剑飞行+渡劫闪电+古风旁白）+ 游戏（正道/魔道分支）/ Video (fairy realm + sword flight + tribulation + narration) + Game (orthodox/demonic branch)

---

## 概述 / Overview

本模板用于生成古风仙侠故事，讲述修仙者从练气到渡劫飞升的修炼历程。同一份 Godot 项目可输出：
This template generates ancient xianxia stories of a cultivator's journey from qi refining to tribulation ascension. One Godot project outputs:

- **视频模式**：山水仙境场景（程序化山体+云海+瀑布）+ 御剑飞行镜头 + 渡劫闪电特效（GPUParticles3D）+ 古风旁白
  **Video mode**: fairy realm scenery (procedural mountains + cloud sea + waterfall) + sword-flight camera + tribulation lightning (GPUParticles3D) + classical narration
- **游戏模式**：在修炼节点选择"正道/魔道"分支，影响最终飞升或入魔结局
  **Game mode**: choose "orthodox/demonic" path at cultivation point, affecting ascension or demonic ending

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
| `cultivator` | list | 修仙者设定（名称/道袍色/境界）/ Cultivator settings |
| `sect` | text | 门派设定（名称/标志色/氛围）/ Sect settings |
| `cultivation_arc` | list | 修炼历程剧本（练气→筑基→金丹→元婴→渡劫）/ Cultivation arc script |
| `tribulation` | text | 渡劫场景（类型/闪电颜色/粒子数）/ Tribulation scene |
| `romance` | list | 仙侠情感线（师徒/知己/仙凡恋）/ Romance line |

---

## 填充指南 / Filling Guide

### 1. cultivator（修仙者设定 / Cultivators）

**位置 / Location**: `scripts/main.gd` → `_spawn_cultivators()` 函数
**Function**: `scripts/main.gd` → `_spawn_cultivators()`

**标记 / Markers**:
```
# BLOCK: cultivator
# AI_FILL: cultivator
```

**填充格式 / Fill Format**:
```gdscript
var cultivators_data = [
    {
        "name": "云天河 / Yun Tianhe",
        "color": Color(0.55, 0.75, 1.0),        # 道袍颜色 / Robe color
        "position": Vector3(-2.0, 0, 0),         # 初始位置 / Initial position
        "realm": "练气期 / Qi Refining",           # 修仙境界 / Cultivation realm
        "model_path": ""                          # 模型路径（可空，空则用程序化道袍人形）
    },
    {
        "name": "柳梦璃 / Liu Mengli",
        "color": Color(0.9, 0.5, 0.85),
        "position": Vector3(2.0, 0, 0),
        "realm": "筑基期 / Foundation Building",
        "model_path": ""
    },
]
```

**字段说明 / Field Description**:
- `name`: 修仙者名（建议中英双语）/ Cultivator name (bilingual)
- `color`: 道袍颜色（用于程序化人形和名称标签）/ Robe color (for procedural figure & label)
- `position`: 初始位置（Vector3）/ Initial position
- `realm`: 修仙境界（练气/筑基/金丹/元婴）/ Cultivation realm
- `model_path`: GLB 模型路径（空则用程序化道袍人形：圆柱道袍+球体头部+发髻+飞剑）
  GLB model path (empty = procedural robed figure: cylinder robe + sphere head + hair bun + flying sword)

**说明 / Notes**:
- 最多 3 个修仙者 / Max 3 cultivators
- 境界用于头顶标签显示 / Realm shown in overhead label
- 每个修仙者脚下自动生成程序化飞剑 / Procedural flying sword auto-generated at feet

### 2. sect（门派设定 / Sect）

**位置 / Location**: `scripts/main.gd` → `_setup_sect()` 函数
**Function**: `scripts/main.gd` → `_setup_sect()`

**标记 / Markers**:
```
# BLOCK: sect
# AI_FILL: sect
```

**填充格式 / Fill Format**:
```gdscript
var sect_name: String = "青云门 / Azure Cloud Sect"   # 门派名称 / Sect name
var sect_color: Color = Color(0.4, 0.6, 0.9)           # 门派标志色 / Sect signature color
var sect_atmosphere: String = "云雾缭绕的仙山之巅 / Misty peak of immortal mountain"
```

**说明 / Notes**:
- 门派名称会显示为 3D 牌匾（Label3D）/ Sect name shown as 3D plaque
- 标志色用于牌匾颜色 / Signature color used for plaque
- 氛围描述用于调试日志 / Atmosphere description for debug log

### 3. cultivation_arc（修炼历程剧本 / Cultivation Arc）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数（也用于 `cinematic.gd` 和 `gameplay.gd` 的参数设置）
**Function**: `scripts/main.gd` → `_play_script()` (also used for params in `cinematic.gd` & `gameplay.gd`)

**标记 / Markers**:
```
# BLOCK: cultivation_arc
# AI_FILL: cultivation_arc
```

**填充格式 / Fill Format**:
```gdscript
var script_data = [
    {
        "scene": "练气 / Qi Refining",
        "camera": {"position": Vector3(0, 3, 7), "look_at": Vector3.ZERO},
        "narration": "青云山上，少年初入仙门... / On Azure Cloud Peak, a youth enters the sect...",
        "dialogue": [
            {"speaker": 0, "text": "师父说，修仙先修心。/ Master says, cultivation begins with the heart."},
        ],
        "actions": []
    },
    {
        "scene": "御剑飞行 / Sword Flight",
        "camera": {"position": Vector3(6, 8, 6), "look_at": Vector3(0, 2, 0)},
        "dialogue": [
            {"speaker": 0, "text": "御剑之术，在乎心剑合一。/ The art of sword flight lies in uniting heart and sword."},
        ],
        "actions": [
            {"character": 0, "action": "fly", "target": Vector3(0, 3, 0), "duration": 3.0},
        ]
    },
    {
        "scene": "金丹元婴 / Golden Core & Nascent Soul",
        "camera": {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO},
        "dialogue": [
            {"speaker": 1, "text": "天劫将至。/ The heavenly tribulation approaches."},
        ],
        "actions": [],
        "branch": "choice_path"  # 游戏模式下触发正道/魔道选择 / Triggers orthodox/demonic choice in game mode
    },
    {
        "scene": "渡劫飞升 / Tribulation & Ascension",
        "camera": {"position": Vector3(0, 6, 8), "look_at": Vector3(0, 2, 0)},
        "dialogue": [
            {"speaker": 0, "text": "道心不灭，纵死无悔！/ The dao heart never dies!"},
        ],
        "actions": [
            {"character": 0, "action": "tribulation"},  # 触发渡劫闪电 / Triggers tribulation lightning
        ]
    },
]
```

**字段说明 / Field Description**:
- `scene`: 场景名称（用于调试和分支跳转）/ Scene name (for debug & branch jump)
- `camera`: 摄像机位置和注视点 / Camera position and look-at target
- `narration`: 古风旁白文字（可选，自动显示在顶部）/ Classical narration (optional, shows at top)
- `dialogue`: 对话列表，speaker 为修仙者索引，text 为台词
  Dialogue list; speaker is cultivator index, text is the line
- `actions`: 修仙者动作（可选）/ Cultivator actions (optional)
- `branch`: 分支ID（可选，游戏模式下触发选择）/ Branch ID (optional, triggers choice in game mode)

**支持的动作类型 / Supported Action Types**:
- `walk`: 行走到目标位置 / Walk to target — `{"character": 0, "action": "walk", "target": Vector3(...), "duration": 2.0}`
- `turn`: 转向 / Turn — `{"character": 0, "action": "turn", "angle": 1.57}`
- `wave`: 挥手 / Wave — `{"character": 0, "action": "wave"}`
- `fly`: 御剑飞行（升至空中+浮动）/ Sword flight — `{"character": 0, "action": "fly", "target": Vector3(0,3,0), "duration": 3.0}`
- `tribulation`: 触发渡劫闪电特效 / Trigger tribulation lightning — `{"character": 0, "action": "tribulation"}`

**说明 / Notes**:
- speaker 索引从 0 开始，对应 cultivators 列表顺序
  Speaker index starts at 0, corresponds to cultivators list order
- 视频模式按顺序播放所有场景（分支自动选正道）/ Video mode plays all scenes (auto-selects orthodox)
- 游戏模式在 `branch` 字段处暂停等待选择 / Game mode pauses at `branch` for choice
- 旁白建议用古风半文言体 / Narration should use classical semi-literary style

### 4. tribulation（渡劫场景 / Tribulation）

**位置 / Location**: `scripts/main.gd` → `_setup_tribulation()` 函数
**Function**: `scripts/main.gd` → `_setup_tribulation()`

**标记 / Markers**:
```
# BLOCK: tribulation
# AI_FILL: tribulation
```

**填充格式 / Fill Format**:
```gdscript
var tribulation_type: String = "九天雷劫 / Nine Heavens Lightning Tribulation"
var lightning_color: Color = Color(0.7, 0.8, 1.0, 1)  # 闪电颜色 / Lightning color
var lightning_count: int = 200                          # 闪电粒子数 / Lightning particle count
```

**渡劫类型建议 / Tribulation Type Suggestions**:
- 九天雷劫 / Nine Heavens Lightning（蓝白色闪电 / blue-white lightning）
- 心魔劫 / Inner Demon Tribulation（紫红色 / purple-red）
- 天火劫 / Heavenly Fire Tribulation（橙红色 / orange-red）

**说明 / Notes**:
- 渡劫粒子默认不发射，剧本中 `tribulation` 动作触发
  Particles off by default, triggered by `tribulation` action in script
- 颜色建议与渡劫类型匹配 / Color should match tribulation type

### 5. romance（仙侠情感线 / Romance Line）

**位置 / Location**: `scripts/main.gd` → `_setup_romance()` 函数
**Function**: `scripts/main.gd` → `_setup_romance()`

**标记 / Markers**:
```
# BLOCK: romance
# AI_FILL: romance
```

**填充格式 / Fill Format**:
```gdscript
var romance_type: String = "知己之情 / Soulmate bond"  # 情感类型 / Romance type
var romance_dialogue: Array = [
    {"speaker": 0, "text": "千年修行，唯你不负。/ A thousand years of cultivation, only you I won't fail."},
    {"speaker": 1, "text": "若你渡劫，我愿以修为护你。/ If you face the tribulation, I'll shield you with my cultivation."},
]
```

**情感类型建议 / Romance Type Suggestions**:
- 师徒之情 / Master-disciple bond
- 知己之情 / Soulmate bond
- 仙凡之恋 / Immortal-mortal love
- 宿命之敌 / Fated enemies

**说明 / Notes**:
- 情感线数据存储在元数据中，可被剧本引用
  Romance data stored in metadata, can be referenced by script
- AI 可将 romance_dialogue 插入剧本的 dialogue 字段
  AI can insert romance_dialogue into script's dialogue field

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 构建山水仙境场景（山体+亭台+云海+瀑布）/ Build fairy realm scenery
2. 生成修仙者（程序化道袍人形+飞剑）/ Spawn cultivators (procedural robed figures + swords)
3. 按修炼历程顺序播放场景 / Play cultivation arc scenes sequentially
4. 多摄像机机位切换（远景/御剑跟拍/渡劫仰角）/ Multi-camera switching
5. 对话逐字显示（打字机效果，古风体稍慢）/ Typewriter dialogue (slower for classical)
6. 旁白自动显示/隐藏 / Narration auto show/hide
7. 御剑飞行动画 + 渡劫闪电特效 / Sword flight animation + tribulation lightning
8. 分支点自动选正道（飞升结局）/ Branch auto-selects orthodox (ascension ending)
9. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 构建场景并生成修仙者 / Build scene and spawn cultivators
2. 按剧本播放，到"金丹元婴"场景暂停 / Play script, pause at "Golden Core" scene
3. 显示"道心何归？"选择按钮（正道/魔道）/ Show "Where does your heart lie?" choice buttons
4. 正道→渡劫飞升结局，魔道→入魔结局 / Orthodox→ascension, Demonic→corruption ending
5. 对话逐字显示，可点击加速 / Typewriter dialogue, click to speed up
6. 按 ESC 退出 / Press ESC to quit

---

## 约束 / Constraints

- 分辨率 / Resolution: 1080p (1920x1080)
- 帧率 / FPS: 30
- 渲染器 / Renderer: GL Compatibility（支持 Web 导出）/ Supports Web export
- 最大修仙者数 / Max cultivators: 3
- 程序化几何体 / Procedural geometry: 仅 PrimitiveMesh + GPUParticles3D + Label3D，无外部资产
  Only PrimitiveMesh + GPUParticles3D + Label3D, no external assets

---

## 文件结构 / File Structure

```
story/ancient_xianxia/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（含 WorldEnvironment 雾效）/ Main scene (with fog env)
├── scripts/
│   ├── main.gd                # 双输出根脚本（山水场景+5个AI_FILL块）/ Dual-output root
│   ├── cinematic.gd           # 视频编排（机位+御剑飞行+渡劫）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（正道/魔道分支）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试（5个测试）/ GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
