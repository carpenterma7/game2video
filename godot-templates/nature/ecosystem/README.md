# 生态系统模板 / Ecosystem Template

> 森林/海洋场景，展示食物链关系 / Forest/ocean scene showing food chain

## 模板说明 / Template Description

此模板生成一个生态系统场景，包含植物和动物，展示食物链关系。支持双输出：视频模式（摄像机巡游+旁白）和游戏模式（点击交互）。

This template generates an ecosystem scene with plants and animals, showing food chain relationships. Supports dual-output: video mode (camera survey + narration) and game mode (click interaction).

---

## 填充点指南 / Fill Points Guide

### 1. `creatures` (生物列表 / Creature list)

**类型 / Type:** `list` (Array of Dictionary)

**位置 / Location:** `scripts/main.gd` — `var creatures: Array = []`

**格式 / Format:**
```gdscript
var creatures: Array = [
    {
        "name": "Grass",           # 名称 / Name (必须 / required)
        "model": "plane",          # 模型类型 / Model type: "box" / "plane" / "sphere"
        "level": 1,                # 食物链层级 / Food chain level (1=生产者, 2=初级消费者, 3=次级消费者, 4=顶级)
        "position": Vector3(0,0,0),# 3D位置 / 3D position (可选 / optional, 默认随机 / defaults random)
        "desc": "生产者 / Producer" # 简介 / Description
    },
    # ... 更多生物 / more creatures
]
```

**约束 / Constraints:** 最多15个生物 / Max 15 creatures

**AI填充标记 / AI Fill Marker:** `# AI_FILL: creatures`

---

### 2. `scene_params` (场景参数 / Scene parameters)

**类型 / Type:** `dict` (Dictionary)

**位置 / Location:** `scripts/main.gd` — `var scene_params: Dictionary = {}`

**格式 / Format:**
```gdscript
var scene_params: Dictionary = {
    "environment": "forest",              # 环境类型 / Environment type: "forest" / "ocean"
    "light_color": Color(1, 0.95, 0.8),   # 光照颜色 / Light color
    "light_energy": 1.2,                  # 光照强度 / Light energy
    "ambient_color": Color(0.3, 0.4, 0.5),# 环境光颜色 / Ambient light color
    "fog_density": 0.001                  # 雾密度 / Fog density
}
```

**AI填充标记 / AI Fill Marker:** `# AI_FILL: scene_params`

---

### 3. `narration` (旁白文本 / Narration)

**类型 / Type:** `text` (String)

**位置 / Location:**
- `scripts/main.gd` — `var narration: String = ""`
- `scripts/cinematic.gd` — `var narration_lines: Array = []` (分行旁白 / line-by-line narration)

**格式 / Format:**
```gdscript
# 完整旁白 / Full narration
var narration: String = "在这片森林中，能量沿着食物链流动..."

# 分行旁白（对应路径点）/ Line-by-line narration (corresponds to waypoints)
var narration_lines: Array = [
    "俯瞰森林 / Overview of the forest",
    "地面层生物 / Ground layer creatures",
    "捕食者位于食物链顶端 / Predators at the top"
]
```

**AI填充标记 / AI Fill Marker:** `# AI_FILL: narration`

---

### 4. `food_chain` (食物链关系 / Food chain relationships)

**类型 / Type:** `list` (Array of Dictionary)

**位置 / Location:** `scripts/main.gd` — `var food_chain: Array = []`

**格式 / Format:**
```gdscript
var food_chain: Array = [
    {"predator": "Rabbit", "prey": "Grass"},   # 兔子吃草 / Rabbit eats grass
    {"predator": "Fox", "prey": "Rabbit"},      # 狐狸吃兔子 / Fox eats rabbit
    {"predator": "Eagle", "prey": "Fox"}        # 鹰吃狐狸 / Eagle eats fox
]
```

**规则 / Rules:**
- `predator` 和 `prey` 名称必须与 `creatures` 中的 `name` 匹配
- Names must match `name` field in `creatures` list

**AI填充标记 / AI Fill Marker:** `# AI_FILL: food_chain`

---

## 可替换块 / Replaceable Blocks

| 块名 / Block | 文件 / File | 说明 / Description |
|---|---|---|
| `scene_setup` | `scripts/main.gd` | 场景环境设置 / Scene environment setup |
| `creatures` | `scripts/main.gd` | 生物生成逻辑 / Creature spawning logic |
| `food_chain` | `scripts/main.gd` | 食物链建立逻辑 / Food chain building logic |
| `camera_path` | `scripts/cinematic.gd` | 摄像机巡游路径 / Camera survey path |
| `narration` | `scripts/cinematic.gd` | 旁白播放逻辑 / Narration playback logic |
| `creature_click` | `scripts/gameplay.gd` | 点击响应逻辑 / Click response logic |

---

## 双输出模式 / Dual-Output Mode

### 视频模式 / Video Mode (Movie Maker)
- 启用方式 / Enable: Godot编辑器中点击电影制作器按钮 / Click movie maker button in Godot editor
- 行为 / Behavior: 摄像机沿预设路径巡游生态系统各层，播放旁白
- Camera surveys ecosystem layers along preset path, plays narration
- 输出 / Output: AVI视频文件 / AVI video file (30fps, 1920x1080)

### 游戏模式 / Game Mode (Interactive)
- 启用方式 / Enable: 正常运行项目 / Run project normally
- 行为 / Behavior: 点击生物查看其食物链位置和信息
- Click creatures to view their food chain position and info
- 操作 / Controls: 鼠标点击 / Mouse click, ESC退出 / ESC to quit

---

## 运行方式 / How to Run

### 视频录制 / Video Recording
```bash
godot --path . --write-movie output.avi
```

### 交互模式 / Interactive Mode
```bash
godot --path .
```

### 运行测试 / Run Tests
需要安装 GdUnit4 插件 / Requires GdUnit4 plugin
```bash
godot --path . -s res://addons/gdUnit4/src/runner/CmdRunner.gd -a res://tests/
```

---

## 食物链层级说明 / Food Chain Levels

| 层级 / Level | 角色 / Role | 说明 / Description |
|---|---|---|
| 1 | 生产者 / Producer | 植物，通过光合作用产生能量 / Plants, produce energy via photosynthesis |
| 2 | 初级消费者 / Primary consumer | 草食动物，吃植物 / Herbivores, eat plants |
| 3 | 次级消费者 / Secondary consumer | 肉食动物，吃草食动物 / Carnivores, eat herbivores |
| 4 | 顶级捕食者 / Apex predator | 食物链顶端 / Top of the food chain |
