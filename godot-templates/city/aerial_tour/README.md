# 城市航拍模板 / Aerial Tour Template

> 程序化城市建筑群，摄像机航拍 / Procedural city with aerial camera tour

## 模板说明 / Template Description

此模板程序化生成城市建筑群，支持双输出：视频模式（无人机航拍+地标标注+旁白）和游戏模式（WASD自由飞行）。

This template procedurally generates a city with buildings, supporting dual-output: video mode (drone aerial tour + landmark labels + narration) and game mode (WASD free flight).

---

## 填充点指南 / Fill Points Guide

### 1. `landmarks` (地标列表 / Landmark list)

**类型 / Type:** `list` (Array of Dictionary)

**位置 / Location:** `scripts/main.gd` — `var landmarks: Array = []`

**格式 / Format:**
```gdscript
var landmarks: Array = [
    {
        "name": "中央塔 / Central Tower",  # 名称 / Name
        "position": Vector3(0, 30, 0),      # 3D位置 / 3D position
        "desc": "城市最高建筑 / Tallest building"  # 简介 / Description
    },
    # ... 更多地标 / more landmarks
]
```

**说明 / Notes:**
- 名称支持双语 / Names support bilingual text
- 位置应与建筑位置对应 / Position should correspond to building positions
- 每个地标会自动生成 Label3D 标签和标记柱 / Each landmark auto-generates a Label3D and marker pillar

**AI填充标记 / AI Fill Marker:** `# AI_FILL: landmarks`

---

### 2. `flight_path` (航拍路径 / Flight path)

**类型 / Type:** `list` (Array of Dictionary)

**位置 / Location:** `scripts/main.gd` — `var flight_path: Array = []`

**格式 / Format:**
```gdscript
var flight_path: Array = [
    {
        "pos": Vector3(0, 50, 80),     # 摄像机位置 / Camera position
        "look": Vector3(0, 10, 0),     # 观察目标 / Look target
        "duration": 6.0,                # 飞行时长(秒) / Flight duration (seconds)
        "narration": "城市全景 / City overview"  # 旁白 / Narration
    },
    # ... 更多路径点 / more waypoints
]
```

**说明 / Notes:**
- 路径点之间使用 smoothstep 缓动 / Waypoints use smoothstep easing
- 旁白在到达路径点时播放 / Narration plays when reaching waypoint
- 如果为空，使用默认航拍路径 / If empty, uses default flight path

**AI填充标记 / AI Fill Marker:** `# AI_FILL: flight_path`

---

### 3. `narration` (旁白文本 / Narration)

**类型 / Type:** `text` (String)

**位置 / Location:**
- `scripts/main.gd` — `var narration: String = ""`
- `scripts/cinematic.gd` — `var narration_lines: Array = []` (分行旁白 / line-by-line)

**格式 / Format:**
```gdscript
# 完整旁白 / Full narration
var narration: String = "这是一座充满活力的城市，高楼林立，车水马龙。"

# 分行旁白（对应路径点）/ Line-by-line narration (corresponds to waypoints)
var narration_lines: Array = [
    "起飞，俯瞰城市全景 / Takeoff, overlooking the city",
    "飞越中央塔 / Flying past Central Tower",
    "航拍结束 / Tour complete"
]
```

**AI填充标记 / AI Fill Marker:** `# AI_FILL: narration`

---

### 4. `city_config` (城市配置 / City config)

**类型 / Type:** `dict` (Dictionary)

**位置 / Location:** `scripts/main.gd` — `var city_config: Dictionary = {}`

**格式 / Format:**
```gdscript
var city_config: Dictionary = {
    "grid_size": 15,           # 网格大小 / Grid size (NxN buildings)
    "spacing": 6.0,            # 建筑间距 / Building spacing
    "min_height": 3.0,         # 最小建筑高度 / Minimum building height
    "max_height": 25.0,        # 最大建筑高度 / Maximum building height
    "road_width": 2.0,         # 道路宽度 / Road width
    "road_interval": 4,        # 道路间隔 / Road interval (every N buildings)
    "seed": 42,                # 随机种子 / Random seed
    "building_colors": [       # 建筑颜色列表 / Building color list
        Color(0.6, 0.6, 0.65),
        Color(0.5, 0.5, 0.55),
        Color(0.45, 0.45, 0.5)
    ]
}
```

**说明 / Notes:**
- 如果为空，使用默认配置 / If empty, uses default configuration
- 建筑使用 BoxMesh 程序化生成 / Buildings are procedurally generated using BoxMesh
- `seed` 控制随机性，相同种子生成相同城市 / `seed` controls randomness, same seed = same city

**AI填充标记 / AI Fill Marker:** `# AI_FILL: city_config`

---

## 可替换块 / Replaceable Blocks

| 块名 / Block | 文件 / File | 说明 / Description |
|---|---|---|
| `city_config` | `scripts/main.gd` | 城市生成逻辑 / City generation logic |
| `landmarks` | `scripts/main.gd` | 地标标记逻辑 / Landmark marking logic |
| `flight_path` | `scripts/cinematic.gd` | 航拍路径设置 / Flight path setup |
| `narration` | `scripts/cinematic.gd` | 旁白播放逻辑 / Narration playback logic |

---

## 双输出模式 / Dual-Output Mode

### 视频模式 / Video Mode (Movie Maker)
- 启用方式 / Enable: Godot编辑器中点击电影制作器按钮 / Click movie maker button in Godot editor
- 行为 / Behavior: 摄像机沿航拍路径巡游城市，播放旁白
- Camera follows flight path touring the city, plays narration
- 输出 / Output: AVI视频文件 / AVI video file (30fps, 1920x1080)

### 游戏模式 / Game Mode (Free Flight)
- 启用方式 / Enable: 正常运行项目 / Run project normally
- 行为 / Behavior: WASD自由飞行，鼠标控制视角
- WASD free flight, mouse controls view

---

## 操作说明 / Controls (Game Mode)

| 按键 / Key | 功能 / Function |
|---|---|
| W | 前进 / Forward |
| S | 后退 / Backward |
| A | 左移 / Left |
| D | 右移 / Right |
| Q | 下降 / Descend |
| E | 上升 / Ascend |
| Shift | 加速 / Boost |
| Z | 左翻滚 / Roll left |
| X | 右翻滚 / Roll right |
| R | 重置位置 / Reset position |
| ESC | 释放/捕获鼠标 / Release/capture mouse |
| 鼠标移动 / Mouse move | 视角控制 / Look around |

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

## 建筑生成说明 / Building Generation

城市建筑使用 BoxMesh 程序化生成：

City buildings are procedurally generated using BoxMesh:

1. **网格布局 / Grid layout:** NxN 网格，每隔 `road_interval` 留道路 / NxN grid, roads every `road_interval`
2. **随机高度 / Random height:** 在 `min_height` 和 `max_height` 之间随机 / Random between min and max height
3. **随机尺寸 / Random size:** 建筑宽深在 3-5 单位之间随机 / Building width/depth random between 3-5 units
4. **颜色随机 / Random color:** 从 `building_colors` 列表中随机选取 / Randomly selected from color list
5. **地面 / Ground:** 自动生成暗色地面平面 / Auto-generates dark ground plane
