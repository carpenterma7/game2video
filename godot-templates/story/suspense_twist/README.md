# 悬疑反转模板 / Suspense Twist Template

> **模板ID / Template ID**: `story/suspense_twist`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 60秒 / 60s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 3
> **双输出 / Dual Output**: 视频（紧张机位+线索特写+反转拉远）+ 游戏（收集线索+选择真相）/ Video (tense camera + clue close-up + twist pull-back) + Game (clue collection + truth choice)

---

## 概述 / Overview

本模板用于生成悬疑反转类内容，铺垫一个场景，结尾来个大反转。同一份 Godot 项目可输出：
This template generates suspense twist content: a setup scene with a big twist ending. One Godot project outputs:

- **视频模式**：紧张低角度机位 + 悬疑灯光（低照度冷暖对比）+ 线索特写镜头 + 反转瞬间镜头拉远
  **Video mode**: tense low-angle camera + suspense lighting (low-intensity warm/cold contrast) + clue close-up + twist pull-back
- **游戏模式**：玩家点击收集线索，收集足够后选择"相信A/相信B"，不同选择揭示不同真相层
  **Game mode**: player clicks to collect clues, then chooses "believe A / believe B", different choices reveal different truth layers

模式切换通过 `Engine.is_in_movie_maker_mode()` 自动判断，无需用户干预。
Mode is auto-detected via `Engine.is_in_movie_maker_mode()`, no user intervention needed.

---

## 填充点列表 / Fill Points

AI 需要填充以下 5 个填充点：
AI must fill the following 5 fill points:

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `setup` | text | 铺垫场景描述（环境/氛围/时间）/ Setup scene description |
| `characters` | list | 角色设定（含表面身份与真实身份）/ Character settings (surface & true identity) |
| `clues` | list | 线索列表（玩家收集，指向反转真相）/ Clue list (collected by player) |
| `twist` | text | 反转真相（结尾揭示）/ Twist truth (revealed at ending) |
| `red_herring` | text | 误导信息（引导玩家走向错误推断）/ Red herring |

---

## 填充指南 / Filling Guide

### 1. setup（铺垫场景 / Setup Scene）

**位置 / Location**: `scripts/main.gd` → `_setup_scene()` 函数
**Function**: `scripts/main.gd` → `_setup_scene()`

**标记 / Markers**:
```
# BLOCK: setup
# AI_FILL: setup
```

**填充格式 / Fill Format**:
```gdscript
setup_desc = "深夜的旧仓库，灯光昏暗，空气中弥漫着灰尘。时间：午夜12点。"
# setup_desc_en = "An old warehouse at midnight, dim lighting, dust in the air. Time: 12 AM."

# 示例：悬疑场景降低灯光强度 / Example: lower light for suspense
light.light_energy = 0.4
light.light_color = Color(0.4, 0.5, 0.8)
```

**说明 / Notes**:
- 描述环境、氛围、时间等 / Describe environment, mood, time, etc.
- AI 根据描述设置灯光强度、颜色（建议冷调低照度）
  AI sets light intensity, color (cold tone low intensity recommended)
- 悬疑场景建议 light_energy < 0.6 / Suspense scenes: light_energy < 0.6

### 2. characters（角色设定 / Characters）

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
        "name": "侦探 / Detective",
        "color": Color(0.5, 0.7, 1.0),
        "position": Vector3(-1.5, 0, 0),
        "surface_identity": "调查者 / Investigator",
        "true_identity": "真正的凶手 / The real killer",
        "model_path": ""
    },
    {
        "name": "嫌疑人 / Suspect",
        "color": Color(1.0, 0.5, 0.5),
        "position": Vector3(1.5, 0, 0),
        "surface_identity": "可疑的邻居 / Suspicious neighbor",
        "true_identity": "无辜的受害者 / Innocent victim",
        "model_path": ""
    },
]
```

**字段说明 / Field Description**:
- `name`: 角色名（建议中英双语）/ Character name (bilingual)
- `color`: 主题色（用于占位模型和名称标签）/ Theme color
- `position`: 初始位置（Vector3）/ Initial position
- `surface_identity`: 表面身份（开场展示）/ Surface identity (shown at start)
- `true_identity`: 真实身份（反转揭示）/ True identity (revealed at twist)
- `model_path`: GLB 模型路径（空则用占位胶囊体）/ GLB model path (empty = placeholder)

**说明 / Notes**:
- 最多 3 个角色 / Max 3 characters
- 反转类故事建议 2 个角色（对立面）/ 2 characters recommended for twist stories
- surface_identity 与 true_identity 应有反差 / Surface & true identities should contrast

### 3. clues（线索 / Clues）

**位置 / Location**: `scripts/main.gd` → `_spawn_clues()` 函数
**Function**: `scripts/main.gd` → `_spawn_clues()`

**标记 / Markers**:
```
# BLOCK: clues
# AI_FILL: clues
```

**填充格式 / Fill Format**:
```gdscript
var clues_data = [
    {
        "id": "clue_1",
        "name": "带血的手套 / Bloody Glove",
        "description": "现场发现一只带血的手套，不属于嫌疑人。/ A bloody glove found at the scene, not the suspect's.",
        "position": Vector3(-2, 0.5, 1),
        "points_to": "twist"
    },
    {
        "id": "clue_2",
        "name": "撕碎的日记 / Torn Diary",
        "description": "日记中提到了一个秘密，被人为撕掉关键页。/ The diary mentions a secret, key pages torn out.",
        "position": Vector3(2, 0.5, 1),
        "points_to": "red_herring"
    },
]
```

**字段说明 / Field Description**:
- `id`: 线索唯一标识 / Unique clue ID
- `name`: 线索名称（中英双语）/ Clue name (bilingual)
- `description`: 线索描述（收集后可查看）/ Clue description
- `position`: 3D 世界中的位置 / Position in 3D world
- `points_to`: 指向 `"twist"`（反转真相）或 `"red_herring"`（误导）/ Points to "twist" or "red_herring"

**说明 / Notes**:
- 建议 3-5 个线索 / 3-5 clues recommended
- 部分线索指向 twist，部分指向 red_herring（制造 ambiguity）
  Some clues point to twist, some to red_herring (creates ambiguity)
- 线索用发光黄色方块表示（程序化几何体）/ Clues shown as glowing yellow boxes (procedural)

### 4. twist（反转真相 / Twist Truth）

**位置 / Location**: `scripts/main.gd` → `_setup_twist()` 函数
**Function**: `scripts/main.gd` → `_setup_twist()`

**标记 / Markers**:
```
# BLOCK: twist
# AI_FILL: twist
```

**填充格式 / Fill Format**:
```gdscript
twist_text = "侦探自己就是凶手，他一直在引导所有人怀疑无辜的邻居。/ The detective is the killer, guiding everyone to suspect the innocent neighbor."
red_herring_text = "嫌疑人有前科，而且案发时没有不在场证明。/ The suspect has a criminal record and no alibi at the time of the crime."
```

**说明 / Notes**:
- twist_text: 反转真相（结尾揭示）/ Twist truth (revealed at ending)
- red_herring_text: 误导信息（引导错误推断）/ Red herring (misleads)
- 反转应出人意料但有伏笔 / Twist should be surprising but foreshadowed
- 经典反转类型 / Classic twist types:
  - 以为是凶手其实是受害者 / Killer is actually the victim
  - 以为是梦境其实是现实 / Dream is actually reality
  - 以为是救人者其实是加害者 / Rescuer is actually the perpetrator

### 5. script（剧本 / Script）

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
        "scene": "铺垫 / Setup",
        "camera": {"position": Vector3(0, 1.8, 5), "look_at": Vector3.ZERO, "fov": 55},
        "narration": "午夜，旧仓库... / Midnight, old warehouse...",
        "dialogue": [
            {"speaker": 0, "text": "这件案子... / This case..."},
        ],
        "actions": []
    },
    {
        "scene": "线索特写 / Clue Close-up",
        "camera": {"position": Vector3(-2, 1, 1.5), "look_at": Vector3(-2, 0.5, 1), "fov": 30},
        "narration": "地上有一只手套... / A glove on the ground...",
        "dialogue": [],
        "actions": [],
        "clue_focus": 0  # 线索索引（视频模式特写）/ Clue index (close-up in video mode)
    },
    {
        "scene": "反转揭示 / Twist Reveal",
        "camera": {"position": Vector3(0, 5, 8), "look_at": Vector3.ZERO, "fov": 40},
        "narration": "真相揭开... / Truth revealed...",
        "dialogue": [
            {"speaker": 0, "text": "是的...从头到尾都是我。/ Yes... it was me all along."},
        ],
        "actions": [],
        "twist_reveal": true  # 标记为反转场景（触发拉远镜头）/ Mark as twist scene (triggers pull-back)
    },
]
```

**特殊场景类型 / Special Scene Types**:
- `clue_focus`: 线索特写场景（视频模式切换窄 FOV 特写镜头）
  Clue close-up scene (video mode switches to narrow FOV close-up)
- `twist_reveal`: 反转揭示场景（视频模式触发从近景到全景的拉远镜头）
  Twist reveal scene (video mode triggers close-up to wide pull-back)
- `branch`: 分支点（游戏模式暂停等待选择）/ Branch point (game mode pauses for choice)

**摄像机参数 / Camera Parameters**:
- `fov`: 视场角（线索特写建议 25-35，全景建议 40-55）
  FOV (clue close-up: 25-35, wide shot: 40-55)
- 悬疑场景建议低角度（y < 2）和倾斜构图
  Suspense scenes: low angle (y < 2) and tilted composition

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 生成角色、线索、氛围粒子 / Spawn characters, clues, atmosphere
2. 按剧本顺序播放场景 / Play scenes sequentially
3. 紧张机位（低角度+窄FOV）/ Tense camera (low angle + narrow FOV)
4. 线索特写镜头（自动收集线索）/ Clue close-up shots (auto-collect clues)
5. 反转瞬间从近景快速拉远 / Twist moment: rapid close-up to wide pull-back
6. 打字机对话效果 / Typewriter dialogue effect
7. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 生成角色、线索、氛围粒子 / Spawn characters, clues, atmosphere
2. 按剧本播放，到分支点暂停 / Play script, pause at branch points
3. 玩家点击线索方块收集 / Player clicks clue boxes to collect
4. 收集足够线索后显示选择按钮 / Show choice buttons after enough clues
5. 选择"相信A/相信B"揭示不同真相层 / Choose "believe A/B" reveals different truth layers
6. 点击加速对话，ESC 退出 / Click to speed up, ESC to quit

---

## 约束 / Constraints

- 分辨率 / Resolution: 1080p (1920x1080)
- 帧率 / FPS: 30
- 渲染器 / Renderer: GL Compatibility（支持 Web 导出）/ Supports Web export
- 最大角色数 / Max characters: 3
- 角色模型 / Character models: GLB/GLTF 格式 / format
- 程序化几何体 / Procedural geometry: 仅 PrimitiveMesh + Label3D + GPUParticles3D

---

## 文件结构 / File Structure

```
story/suspense_twist/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（含 WorldEnvironment）/ Main scene
├── scripts/
│   ├── main.gd                # 双输出根脚本 / Dual-output root script
│   ├── cinematic.gd           # 视频编排（紧张机位+线索特写+反转拉远）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（线索收集+真相选择）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试 / GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
