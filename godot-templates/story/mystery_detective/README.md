# 侦探推理模板 / Mystery Detective Template

> **模板ID / Template ID**: `story/mystery_detective`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 90秒 / 90s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 4（1侦探+3嫌疑人）/ (1 detective + 3 suspects)
> **双输出 / Dual Output**: 视频（现场全景+证据特写+嫌疑人审视+推理揭示）+ 游戏（收集证据+指控凶手）/ Video (panorama + evidence close-up + suspect review + deduction) + Game (evidence collection + accuse killer)

---

## 概述 / Overview

本模板用于生成侦探推理类内容，侦探在现场调查、审视嫌疑人、最终推理揭露真凶。同一份 Godot 项目可输出：
This template generates detective mystery content: crime scene investigation, suspect review, and deduction reveal. One Godot project outputs:

- **视频模式**：现场全景→证据特写→嫌疑人逐一审视→推理揭示，配冷静旁白
  **Video mode**: scene panorama → evidence close-up → suspect review → deduction reveal, with calm narration
- **游戏模式**：玩家点击证据收集，选择"指控谁"，正确才进入真凶揭示
  **Game mode**: player clicks to collect evidence, chooses "who to accuse", correct unlocks killer reveal

模式切换通过 `Engine.is_in_movie_maker_mode()` 自动判断，无需用户干预。
Mode is auto-detected via `Engine.is_in_movie_maker_mode()`, no user intervention needed.

---

## 填充点列表 / Fill Points

AI 需要填充以下 5 个填充点：
AI must fill the following 5 fill points:

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `detective` | text | 侦探设定（性格/外貌/风格）/ Detective settings |
| `crime_scene` | text | 案发现场描述（环境/时间/氛围）/ Crime scene description |
| `suspects` | list | 嫌疑人列表（含动机/不在场证明）/ Suspect list (motive/alibi) |
| `evidence` | list | 证据列表（指向真凶）/ Evidence list (points to killer) |
| `truth` | text | 真相推理（侦探的推理过程与结论）/ Truth deduction |

---

## 填充指南 / Filling Guide

### 1. detective（侦探设定 / Detective）

**位置 / Location**: `scripts/main.gd` → `_setup_detective()` 函数
**Function**: `scripts/main.gd` → `_setup_detective()`

**标记 / Markers**:
```
# BLOCK: detective
# AI_FILL: detective
```

**填充格式 / Fill Format**:
```gdscript
detective_desc = "冷静睿智的中年侦探，穿灰色风衣，善于观察细节。/ Calm and wise middle-aged detective, grey coat, observant of details."
```

**说明 / Notes**:
- 描述侦探的性格、外貌、风格 / Describe detective's personality, appearance, style
- 侦探是索引 0 的角色 / Detective is character index 0

### 2. crime_scene（案发现场 / Crime Scene）

**位置 / Location**: `scripts/main.gd` → `_setup_crime_scene()` 函数
**Function**: `scripts/main.gd` → `_setup_crime_scene()`

**标记 / Markers**:
```
# BLOCK: crime_scene
# AI_FILL: crime_scene
```

**填充格式 / Fill Format**:
```gdscript
crime_scene_desc = "富豪的书房，深夜11点。地上有打斗痕迹，书桌上的茶杯还是温的。/ Rich man's study, 11 PM. Signs of struggle, teacup on desk still warm."

# 示例：案发现场冷调灯光 / Example: cold tone lighting for crime scene
light.light_energy = 0.7
light.light_color = Color(0.6, 0.65, 0.85)
```

**说明 / Notes**:
- 描述环境、时间、氛围 / Describe environment, time, mood
- AI 根据描述设置灯光（建议冷调）/ AI sets lighting (cold tone recommended)

### 3. suspects（嫌疑人 / Suspects）

**位置 / Location**: `scripts/main.gd` → `_spawn_characters()` 函数
**Function**: `scripts/main.gd` → `_spawn_characters()`

**标记 / Markers**:
```
# BLOCK: suspects
# AI_FILL: suspects
```

**填充格式 / Fill Format**:
```gdscript
var characters_data = [
    {
        "name": "侦探 / Detective",
        "color": Color(0.6, 0.7, 0.9),
        "position": Vector3(0, 0, 3),
        "role": "detective",
        "motive": "",
        "alibi": "",
        "model_path": ""
    },
    {
        "name": "管家 / Butler",
        "color": Color(0.8, 0.7, 0.5),
        "position": Vector3(-2, 0, 0),
        "role": "suspect",
        "motive": "被死者威胁要解雇 / Threatened with dismissal",
        "alibi": "声称在厨房 / Claims to be in kitchen",
        "is_killer": true,
        "model_path": ""
    },
    # ... 更多嫌疑人 / more suspects
]
```

**字段说明 / Field Description**:
- `role`: `"detective"` 或 `"suspect"` / "detective" or "suspect"
- `motive`: 杀人动机（嫌疑人必填）/ Murder motive (required for suspects)
- `alibi`: 不在场证明 / Alibi
- `is_killer`: 是否为真凶（仅一人设为 true）/ Is the killer (only one true)

**说明 / Notes**:
- 索引 0 必须是侦探 / Index 0 must be detective
- 索引 1+ 是嫌疑人 / Index 1+ are suspects
- 恰好一个嫌疑人 `is_killer: true` / Exactly one suspect with is_killer: true
- 建议 3 个嫌疑人 / 3 suspects recommended

### 4. evidence（证据 / Evidence）

**位置 / Location**: `scripts/main.gd` → `_spawn_evidence()` 函数
**Function**: `scripts/main.gd` → `_spawn_evidence()`

**标记 / Markers**:
```
# BLOCK: evidence
# AI_FILL: evidence
```

**填充格式 / Fill Format**:
```gdscript
var evidence_data = [
    {
        "id": "ev_1",
        "name": "凶器匕首 / Murder Dagger",
        "description": "带有指纹的匕首，指纹属于管家。/ Dagger with fingerprints belonging to the butler.",
        "position": Vector3(-1.5, 0.5, 1),
        "points_to": 1  # 指向嫌疑人索引 / Points to suspect index
    },
]
```

**字段说明 / Field Description**:
- `id`: 证据唯一标识 / Unique evidence ID
- `name`: 证据名称（中英双语）/ Evidence name (bilingual)
- `description`: 证据描述 / Evidence description
- `position`: 3D 世界中的位置 / Position in 3D world
- `points_to`: 指向哪个嫌疑人索引（真凶）/ Points to suspect index (killer)

**说明 / Notes**:
- 建议 3-5 个证据 / 3-5 evidence recommended
- 所有证据应指向真凶（is_killer=true 的嫌疑人）
  All evidence should point to the killer
- 证据用发光蓝色球体表示（程序化几何体）/ Evidence shown as glowing blue spheres (procedural)

### 5. truth（真相推理 / Truth Deduction）

**位置 / Location**: `scripts/main.gd` → `_setup_truth()` 函数
**Function**: `scripts/main.gd` → `_setup_truth()`

**标记 / Markers**:
```
# BLOCK: truth
# AI_FILL: truth
```

**填充格式 / Fill Format**:
```gdscript
truth_text = "匕首上的指纹、吻合的鞋印、伪造的不在场证明——一切证据都指向管家。他因被解雇的威胁而起杀心。/ Fingerprints on the dagger, matching footprints, fake alibi—all evidence points to the butler. He killed out of fear of dismissal."
```

**说明 / Notes**:
- 真相推理应串联所有证据 / Truth deduction should connect all evidence
- 说明凶手的动机和手法 / Explain killer's motive and method
- 在推理揭示场景中展示 / Shown in the deduction reveal scene

### 6. script（剧本 / Script）

**位置 / Location**: `scripts/main.gd` → `_play_script()` 函数
**Function**: `scripts/main.gd` → `_play_script()`

**标记 / Markers**:
```
# BLOCK: script
# AI_FILL: script
```

**特殊场景类型 / Special Scene Types**:
- `evidence_focus`: 证据特写场景（视频模式切换窄 FOV 特写镜头）
  Evidence close-up scene (video mode: narrow FOV close-up)
- `suspect_review`: 嫌疑人审视场景（视频模式逐一审视嫌疑人）
  Suspect review scene (video mode: review suspects one by one)
- `deduction_reveal`: 推理揭示场景（视频模式展示推理与真相）
  Deduction reveal scene (video mode: show deduction and truth)
- `branch`: 分支点（游戏模式暂停等待指控选择）/ Branch point (game mode: pause for accusation)

**摄像机参数 / Camera Parameters**:
- `fov`: 证据特写建议 20-30，嫌疑人审视建议 30-40，全景建议 45-55
  FOV (evidence close-up: 20-30, suspect review: 30-40, panorama: 45-55)

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 生成角色（侦探+嫌疑人）、证据、氛围粒子 / Spawn characters, evidence, atmosphere
2. 现场全景 → 证据特写 → 嫌疑人审视 → 推理揭示
   Scene panorama → evidence close-up → suspect review → deduction reveal
3. 证据特写自动收集证据 / Evidence close-up auto-collects evidence
4. 冷静旁白叙述 / Calm narration
5. 打字机对话效果 / Typewriter dialogue effect
6. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 生成角色、证据、氛围粒子 / Spawn characters, evidence, atmosphere
2. 按剧本播放，到分支点暂停 / Play script, pause at branch points
3. 玩家点击证据球体收集 / Player clicks evidence spheres to collect
4. 收集足够证据后显示指控按钮 / Show accusation buttons after enough evidence
5. 正确指控才进入真凶揭示，错误则重新调查
  Correct accusation unlocks killer reveal, wrong restarts investigation
6. 点击加速对话，ESC 退出 / Click to speed up, ESC to quit

---

## 约束 / Constraints

- 分辨率 / Resolution: 1080p (1920x1080)
- 帧率 / FPS: 30
- 渲染器 / Renderer: GL Compatibility（支持 Web 导出）/ Supports Web export
- 最大角色数 / Max characters: 4（1侦探+3嫌疑人）/ (1 detective + 3 suspects)
- 角色模型 / Character models: GLB/GLTF 格式 / format
- 程序化几何体 / Procedural geometry: 仅 PrimitiveMesh + Label3D + GPUParticles3D

---

## 文件结构 / File Structure

```
story/mystery_detective/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（含 WorldEnvironment）/ Main scene
├── scripts/
│   ├── main.gd                # 双输出根脚本 / Dual-output root script
│   ├── cinematic.gd           # 视频编排（全景+特写+审视+推理）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（证据收集+指控）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试 / GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
