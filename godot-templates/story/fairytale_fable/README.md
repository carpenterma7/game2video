# 童话寓言模板 / Fairytale Fable Template

> **模板ID / Template ID**: `story/fairytale_fable`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 60秒 / 60s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 3
> **双输出 / Dual Output**: 视频（明亮色调+低多边形动物+花瓣粒子+欢快旁白）+ 游戏（帮助/无视/绕路分支）/ Video (bright colors + low-poly animals + petal particles + cheerful narration) + Game (help/ignore/detour branch)

---

## 概述 / Overview

本模板用于生成动物寓言童话故事，讲述小动物在冒险途中遇到选择并揭示寓意。同一份 Godot 项目可输出：
This template generates animal fable tales of little animals meeting choices on a quest and revealing a moral. One Godot project outputs:

- **视频模式**：明亮饱和色调 + 可爱低多边形角色（程序化几何体组合）+ 欢快旁白 + 星星/花瓣粒子
  **Video mode**: bright saturated colors + cute low-poly characters (procedural geometry) + cheerful narration + star/petal particles
- **游戏模式**：在冒险途中选择"帮助/无视/绕路"，影响寓意揭示
  **Game mode**: choose "help/ignore/detour" during the quest, affecting the moral reveal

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
| `animal_chars` | list | 动物角色设定（名称/毛色/物种）/ Animal character settings |
| `setting` | text | 童话场景（森林/城堡/村庄）及氛围 / Fairytale setting and atmosphere |
| `quest` | list | 冒险任务（目标/障碍/奖励）+ 寓言剧本 / Quest + fable script |
| `moral` | text | 寓意（帮助/无视/绕路对应不同寓意）/ Moral |
| `narrator_voice` | text | 旁白风格（欢快/温暖/神秘/童趣）/ Narrator voice |

---

## 填充指南 / Filling Guide

### 1. animal_chars（动物角色设定 / Animal Characters）

**位置 / Location**: `scripts/main.gd` → `_spawn_animals()` 函数
**Function**: `scripts/main.gd` → `_spawn_animals()`

**标记 / Markers**:
```
# BLOCK: animal_chars
# AI_FILL: animal_chars
```

**填充格式 / Fill Format**:
```gdscript
var animals_data = [
    {
        "name": "小狐狸 / Little Fox",
        "color": Color(0.95, 0.5, 0.25),         # 毛色 / Fur color
        "position": Vector3(-2.0, 0, 0),          # 初始位置 / Initial position
        "species": "狐狸 / Fox",                    # 物种 / Species
        "model_path": ""                           # 模型路径（可空，空则用程序化可爱动物）
    },
    {
        "name": "小白兔 / Little Rabbit",
        "color": Color(0.95, 0.95, 0.92),
        "position": Vector3(2.0, 0, 0),
        "species": "兔子 / Rabbit",
        "model_path": ""
    },
]
```

**字段说明 / Field Description**:
- `name`: 动物名（建议中英双语）/ Animal name (bilingual)
- `color`: 毛色（用于程序化动物和名称标签）/ Fur color (for procedural animal & label)
- `position`: 初始位置（Vector3）/ Initial position
- `species`: 物种（用于元数据）/ Species (for metadata)
- `model_path`: GLB 模型路径（空则用程序化可爱动物：球体身体+头部+耳朵+眼睛+鼻子）
  GLB model path (empty = procedural cute animal: sphere body + head + ears + eyes + nose)

**说明 / Notes**:
- 最多 3 个动物 / Max 3 animals
- 程序化动物为可爱低多边形风格（球体组合）/ Procedural animals are cute low-poly (sphere combos)

### 2. setting（童话场景 / Setting）

**位置 / Location**: `scripts/main.gd` → `_setup_setting()` 函数
**Function**: `scripts/main.gd` → `_setup_setting()`

**标记 / Markers**:
```
# BLOCK: setting
# AI_FILL: setting
```

**填充格式 / Fill Format**:
```gdscript
var setting_type: String = "魔法森林 / Enchanted Forest"  # 场景类型 / Setting type
var setting_mood: String = "阳光透过树叶洒下斑驳光影 / Sunlight filters through leaves"
var setting_time: String = "清晨 / Morning"
```

**场景类型建议 / Setting Type Suggestions**:
- 魔法森林 / Enchanted Forest（绿色调 / green tone）
- 童话城堡 / Fairytale Castle（粉紫色调 / pink-purple tone）
- 宁静村庄 / Peaceful Village（暖黄色调 / warm yellow tone）

### 3. quest（冒险任务+寓言剧本 / Quest & Fable Script）

**位置 / Location**: `scripts/main.gd` → `_setup_quest()` 和 `_play_script()` 函数（也用于 `cinematic.gd` 和 `gameplay.gd`）
**Function**: `scripts/main.gd` → `_setup_quest()` & `_play_script()` (also used in `cinematic.gd` & `gameplay.gd`)

**标记 / Markers**:
```
# BLOCK: quest
# AI_FILL: quest
```

**任务数据格式 / Quest Data Format** (`_setup_quest`):
```gdscript
var quest_goal: String = "寻找传说中的彩虹花 / Find the legendary rainbow flower"
var quest_obstacle: String = "穿过荆棘丛生的幽暗小径 / Through the thorny dark path"
var quest_reward: String = "实现一个愿望 / One wish granted"
```

**剧本数据格式 / Script Data Format** (`_play_script`):
```gdscript
var script_data = [
    {
        "scene": "开场 / Opening",
        "camera": {"position": Vector3(0, 3, 7), "look_at": Vector3(0, 1, 0)},
        "narration": "在一片魔法森林里... / In an enchanted forest...",
        "dialogue": [
            {"speaker": 0, "text": "今天天气真好！/ The weather is great!"},
        ],
        "actions": []
    },
    {
        "scene": "遇鸟抉择 / Bird Encounter",
        "camera": {"position": Vector3(0, 2, 5), "look_at": Vector3(0, 1, 0)},
        "dialogue": [
            {"speaker": 1, "text": "小鸟好像受伤了。/ The bird seems hurt."},
        ],
        "actions": [],
        "branch": "choice_encounter"  # 游戏模式下触发帮助/无视/绕路选择
    },
    {
        "scene": "帮助 / Help",
        "camera": {"position": Vector3(2, 2, 4), "look_at": Vector3(0, 1, 0)},
        "dialogue": [
            {"speaker": 0, "text": "别怕，我来帮你。/ Don't be afraid, I'll help."},
        ],
        "actions": [
            {"character": 0, "action": "hop", "target": Vector3(0.5, 0, 0), "duration": 0.8},
        ]
    },
]
```

**支持的动作类型 / Supported Action Types**:
- `walk`: 行走到目标位置 / Walk to target — `{"character": 0, "action": "walk", "target": Vector3(...), "duration": 1.5}`
- `turn`: 转向 / Turn — `{"character": 0, "action": "turn", "angle": 1.57}`
- `wave`: 挥手 / Wave — `{"character": 0, "action": "wave"}`
- `hop`: 蹦跳（Y轴弹跳+水平移动）/ Hop (Y bounce + horizontal move) — `{"character": 0, "action": "hop", "target": Vector3(...), "duration": 0.8}`

**说明 / Notes**:
- speaker 索引从 0 开始，对应 animal_chars 列表顺序
  Speaker index starts at 0, corresponds to animal_chars list order
- 视频模式按顺序播放所有场景（分支自动选帮助）/ Video mode plays all scenes (auto-selects help)
- 游戏模式在 `branch` 字段处暂停等待选择 / Game mode pauses at `branch` for choice
- 旁白建议用欢快童趣体 / Narration should use cheerful childlike style

### 4. moral（寓意 / Moral）

**位置 / Location**: `scripts/main.gd` → `_setup_moral()` 函数
**Function**: `scripts/main.gd` → `_setup_moral()`

**标记 / Markers**:
```
# BLOCK: moral
# AI_FILL: moral
```

**填充格式 / Fill Format**:
```gdscript
var moral_help: String = "善良是照亮他人的光，也是温暖自己的火。/ Kindness lights others and warms yourself."
var moral_ignore: String = "冷漠关上了心门，也关上了机缘。/ Indifference closes the heart and the chance."
var moral_detour: String = "绕路未必是逃避，有时是另一种智慧。/ A detour is not always escape, sometimes wisdom."
```

**说明 / Notes**:
- 三条寓意分别对应帮助/无视/绕路三个分支结局
  Three morals correspond to help/ignore/detour branch endings
- 寓言剧本的"寓意揭示"场景应使用对应分支的寓意
  The "Moral Reveal" scene should use the matching branch's moral

### 5. narrator_voice（旁白风格 / Narrator Voice）

**位置 / Location**: `scripts/main.gd` → `_setup_narrator_voice()` 函数
**Function**: `scripts/main.gd` → `_setup_narrator_voice()`

**标记 / Markers**:
```
# BLOCK: narrator_voice
# AI_FILL: narrator_voice
```

**填充格式 / Fill Format**:
```gdscript
var narrator_tone: String = "欢快温暖 / Cheerful and warm"
var narrator_speed: float = 0.03  # 旁白打字机速度 / Narration typewriter speed
```

**旁白风格建议 / Narrator Tone Suggestions**:
- 欢快温暖 / Cheerful and warm（适合轻松寓言 / for light fables）
- 神秘悠远 / Mysterious and distant（适合奇幻寓言 / for fantasy fables）
- 童趣活泼 / Childlike and lively（适合低幼寓言 / for young children）
- 温柔治愈 / Gentle and healing（适合治愈寓言 / for healing fables）

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 构建童话场景（草地+树木+城堡+花瓣粒子）/ Build fairytale scenery
2. 生成动物角色（程序化可爱低多边形）/ Spawn animals (procedural cute low-poly)
3. 按寓言剧本顺序播放场景 / Play fable script scenes sequentially
4. 多摄像机机位切换（全景/特写/抉择）/ Multi-camera switching
5. 对话逐字显示（打字机效果，欢快稍快）/ Typewriter dialogue (cheerful, faster)
6. 旁白自动显示/隐藏 / Narration auto show/hide
7. 花瓣粒子持续飘落 / Petal particles continuously falling
8. 分支点自动选帮助（正面寓意结局）/ Branch auto-selects help (positive moral ending)
9. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 构建场景并生成动物 / Build scene and spawn animals
2. 按剧本播放，到"遇鸟抉择"场景暂停 / Play script, pause at "Bird Encounter" scene
3. 显示选择按钮（帮助/无视/绕路）/ Show choice buttons (help/ignore/detour)
4. 帮助→正面寓意，无视→负面寓意，绕路→中性寓意 / Help→positive, Ignore→negative, Detour→neutral
5. 对话逐字显示，可点击加速 / Typewriter dialogue, click to speed up
6. 按 ESC 退出 / Press ESC to quit

---

## 约束 / Constraints

- 分辨率 / Resolution: 1080p (1920x1080)
- 帧率 / FPS: 30
- 渲染器 / Renderer: GL Compatibility（支持 Web 导出）/ Supports Web export
- 最大动物数 / Max animals: 3
- 程序化几何体 / Procedural geometry: 仅 PrimitiveMesh + GPUParticles3D + Label3D，无外部资产
  Only PrimitiveMesh + GPUParticles3D + Label3D, no external assets

---

## 文件结构 / File Structure

```
story/fairytale_fable/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（含 WorldEnvironment 明亮天空）/ Main scene (bright sky env)
├── scripts/
│   ├── main.gd                # 双输出根脚本（童话场景+5个AI_FILL块）/ Dual-output root
│   ├── cinematic.gd           # 视频编排（机位+蹦跳+花瓣）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（帮助/无视/绕路分支）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试（5个测试）/ GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
