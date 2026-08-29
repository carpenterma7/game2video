# 恐怖氛围模板 / Horror Atmosphere Template

> **模板ID / Template ID**: `story/horror_atmosphere`
> **分类 / Category**: story
> **默认时长 / Default Duration**: 50秒 / 50s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **最大角色数 / Max Characters**: 2
> **双输出 / Dual Output**: 视频（第一人称缓推+闪烁灯光+惊吓触发）+ 游戏（前进/后退/查看选择）/ Video (first-person push + flicker + scares) + Game (forward/back/inspect choices)

---

## 概述 / Overview

本模板用于生成温和向氛围恐怖内容（非血腥），通过深夜走廊、镜子影子、脚步声等渐进式惊吓营造恐怖感，结尾揭示非鬼怪真相（心理或误会）。同一份 Godot 项目可输出：
This template generates mild atmospheric horror (non-gory), building dread through night corridors, mirror shadows, and footsteps, with a non-supernatural reveal ending. One Godot project outputs:

- **视频模式**：第一人称缓推镜头 + 闪烁灯光 + 惊吓点触发 + 真相揭示
  **Video mode**: first-person slow push + flickering light + scare triggers + reveal
- **游戏模式**：玩家在分支点选择前进/后退/查看，不同选择触发不同惊吓点，最终揭示真相
  **Game mode**: player chooses forward/back/inspect at branches, different choices trigger different scares, ultimately revealing the truth

模式切换通过 `Engine.is_in_movie_maker_mode()` 自动判断，无需用户干预。
Mode is auto-detected via `Engine.is_in_movie_maker_mode()`, no user intervention needed.

---

## 填充点列表 / Fill Points

AI 需要填充以下 4 个填充点：
AI must fill the following 4 fill points:

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `protagonist` | text | 主角设定（性格/背景）/ Protagonist settings (personality/background) |
| `haunted_place` | text | 闹鬼地点描述（环境/氛围）/ Haunted place description (environment/mood) |
| `scary_events` | list | 恐怖事件序列（渐进式惊吓）/ Scary event sequence (progressive scares) |
| `reveal` | text | 真相揭示（常是心理或误会）/ Reveal truth (often psychological or misunderstanding) |

---

## 填充指南 / Filling Guide

### 1. protagonist（主角设定 / Protagonist）

**位置 / Location**: `scripts/main.gd` → `_setup_protagonist()` 与 `_spawn_characters()` 函数
**Function**: `scripts/main.gd` → `_setup_protagonist()` and `_spawn_characters()`

**标记 / Markers**:
```
# BLOCK: protagonist
# AI_FILL: protagonist
```

**填充格式 / Fill Format**:
```gdscript
# _setup_protagonist() 中 / In _setup_protagonist():
protagonist_desc = "胆小但好奇的大学生，深夜独自探险旧楼。/ Timid but curious college student, exploring old building alone at night."

# _spawn_characters() 中 / In _spawn_characters():
var characters_data: Array = [
    {
        "name": "影子 / Shadow",
        "color": Color(0.1, 0.1, 0.15),
        "position": Vector3(0, 0, -8),
        "role": "shadow",
        "model_path": ""
    },
]
```

**字段说明 / Field Description**:
- `protagonist_desc`: 主角性格/背景描述 / Protagonist personality/background
- `name`: 角色名（建议中英双语）/ Character name (bilingual)
- `color`: 主题色（恐怖模式常用暗色）/ Theme color (dark tones for horror)
- `position`: 初始位置（Vector3）/ Initial position
- `role`: 角色类型（如 "shadow" 影子角色）/ Role type (e.g. "shadow")
- `model_path`: GLB 模型路径（空则用占位胶囊体）/ GLB model path (empty = placeholder)

**说明 / Notes**:
- 恐怖模板角色较少，通常只有"影子"角色用于惊吓效果
  Horror templates have few characters, usually only a "shadow" for scares
- 第一人称视角下主角模型不显示 / Protagonist not shown in first-person view
- 最多 2 个角色 / Max 2 characters
- 角色名称标签默认隐藏（恐怖氛围）/ Name labels hidden by default (horror mood)

### 2. haunted_place（闹鬼地点 / Haunted Place）

**位置 / Location**: `scripts/main.gd` → `_setup_haunted_place()` 函数
**Function**: `scripts/main.gd` → `_setup_haunted_place()`

**标记 / Markers**:
```
# BLOCK: haunted_place
# AI_FILL: haunted_place
```

**填充格式 / Fill Format**:
```gdscript
haunted_place_desc = "废弃医院的地下走廊，午夜12点。墙壁斑驳，空气中弥漫着消毒水的气味。/ Abandoned hospital basement corridor, midnight. Peeling walls, disinfectant smell in the air."

# 示例：恐怖场景极低灯光 / Example: very low light for horror
light.light_energy = 0.15
light.light_color = Color(0.2, 0.25, 0.4)
```

**字段说明 / Field Description**:
- `haunted_place_desc`: 地点环境/氛围/时间描述 / Place environment/mood/time
- `light.light_energy`: 方向光强度（恐怖模式建议 0.1-0.3）/ Directional light energy (0.1-0.3 for horror)
- `light.light_color`: 方向光颜色（冷调建议蓝灰）/ Light color (cold blue-gray recommended)

**说明 / Notes**:
- 描述环境、氛围、时间等 / Describe environment, mood, time, etc.
- AI 根据描述调整灯光强度和颜色 / AI adjusts light intensity and color based on description
- 闪烁灯光（FlickerLight）由 `_start_flicker()` 自动处理
  Flickering light handled automatically by `_start_flicker()`
- 浓雾效果在 main.tscn 的 WorldEnvironment 中预置（fog_density=0.15）
  Dense fog preset in main.tscn WorldEnvironment (fog_density=0.15)

### 3. scary_events（恐怖事件 / Scary Events）

**位置 / Location**: `scripts/main.gd` → `_spawn_scare_points()` 函数
**Function**: `scripts/main.gd` → `_spawn_scare_points()`

**标记 / Markers**:
```
# BLOCK: scary_events
# AI_FILL: scary_events
```

**填充格式 / Fill Format**:
```gdscript
var scare_data: Array = [
    {
        "id": "scare_1",
        "name": "闪烁的灯 / Flickering Light",
        "position": Vector3(0, 2.5, 0),
        "scare_type": "light_flicker",
        "description": "头顶的灯突然疯狂闪烁。/ The overhead light suddenly flickers wildly."
    },
    {
        "id": "scare_2",
        "name": "镜中影子 / Mirror Shadow",
        "position": Vector3(-3, 1, -2),
        "scare_type": "mirror_shadow",
        "description": "镜子里闪过一个不属于你的影子。/ A shadow that isn't yours flashes in the mirror."
    },
]
```

**字段说明 / Field Description**:
- `id`: 惊吓点唯一标识 / Unique scare point ID
- `name`: 惊吓点名称（中英双语）/ Scare name (bilingual)
- `position`: 惊吓点位置（Vector3）/ Scare position
- `scare_type`: 惊吓类型，决定触发效果 / Scare type, determines trigger effect:
  - `light_flicker`: 灯光疯狂闪烁 / Light flickers wildly
  - `mirror_shadow`: 影子出现并淡出 / Shadow appears and fades
  - `door_shadow`: 门后黑影发光淡出 / Door shadow glows and fades
  - `footsteps`: 灯光短暂闪烁 / Brief light flicker
- `description`: 惊吓描述文字 / Scare description text

**说明 / Notes**:
- 建议 3-5 个渐进式惊吓点 / 3-5 progressive scare points recommended
- 惊吓点用暗红色小方块标记（初始不可见）
  Scare points marked by dark red boxes (initially invisible)
- 惊吓效果由 `_trigger_scare()` 根据类型自动执行
  Scare effects executed automatically by `_trigger_scare()` based on type
- 视频模式自动按剧本顺序触发 / Video mode auto-triggers in script order
- 游戏模式由分支选择触发不同惊吓点 / Game mode triggers different scares by branch choice

### 4. reveal（真相揭示 / Reveal）

**位置 / Location**: `scripts/main.gd` → `_setup_reveal()` 函数
**Function**: `scripts/main.gd` → `_setup_reveal()`

**标记 / Markers**:
```
# BLOCK: reveal
# AI_FILL: reveal
```

**填充格式 / Fill Format**:
```gdscript
reveal_text = "原来一切只是主角的恐惧放大——闪烁的灯是接触不良，影子是窗外树枝，脚步声是楼上的邻居。/ It was all the protagonist's amplified fear—the flickering light was a loose connection, the shadow was a tree branch, the footsteps were the upstairs neighbor."
```

**字段说明 / Field Description**:
- `reveal_text`: 真相揭示文本（中英双语）/ Reveal truth text (bilingual)

**说明 / Notes**:
- 恐怖氛围模板的真相常是心理或误会，非鬼怪
  Horror atmosphere reveals are often psychological or misunderstanding, not supernatural
- 真相在剧本最后一个场景（reveal_scene）中显示
  Truth shown in the last script scene (reveal_scene)
- 视频模式自动显示完整真相 / Video mode auto-shows full reveal
- 游戏模式在到达 ending_reveal 时显示 / Game mode shows on reaching ending_reveal

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 生成主角（影子）和惊吓点 / Spawn protagonist (shadow) and scare points
2. 设置极低灯光和浓雾氛围 / Setup low light and dense fog atmosphere
3. 启动灯光闪烁动画 / Start flickering light animation
4. 按剧本顺序播放场景 / Play scenes sequentially
5. 第一人称缓推接近惊吓点 / First-person slow push toward scare points
6. 到达惊吓点触发惊吓效果 / Trigger scare effect on arrival
7. 分支点自动选择第一个选项 / Branch auto-selects first option
8. 最后场景显示真相揭示文本 / Final scene shows reveal text
9. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 生成主角（影子）和惊吓点 / Spawn protagonist (shadow) and scare points
2. 设置极低灯光和浓雾氛围 / Setup low light and dense fog atmosphere
3. 启动灯光闪烁动画 / Start flickering light animation
4. 按剧本播放，到分支点暂停 / Play script, pause at branch points
5. 显示前进/后退/查看选择按钮 / Show forward/back/inspect choice buttons
6. 根据选择跳转到对应惊吓场景 / Jump to scare scene based on choice
7. 惊吓点自动触发惊吓效果 / Scare point auto-triggers effect
8. 对话逐字显示，可点击加速 / Typewriter dialogue, click to speed up
9. 到达真相揭示场景显示结局 / Show ending at reveal scene
10. 按 ESC 退出 / Press ESC to quit

---

## 约束 / Constraints

- 分辨率 / Resolution: 1080p (1920x1080)
- 帧率 / FPS: 30
- 渲染器 / Renderer: GL Compatibility（支持 Web 导出）/ Supports Web export
- 最大角色数 / Max characters: 2
- 角色模型 / Character models: GLB/GLTF 格式 / format
- 惊吓类型 / Scare types: light_flicker / mirror_shadow / door_shadow / footsteps

---

## 文件结构 / File Structure

```
story/horror_atmosphere/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（预置节点）/ Main scene (preset nodes)
├── scripts/
│   ├── main.gd                # 双输出根脚本 / Dual-output root script
│   ├── cinematic.gd           # 视频编排（缓推+惊吓）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（前进/后退/查看）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试 / GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
