# 太阳系科普模板 / Solar System Template

> AI 填充指南 — 在 `# AI_FILL: <key>` 标记处填充内容，替换 `# BLOCK: <key>` 代码块。
> AI Filling Guide — Fill content at `# AI_FILL: <key>` markers, replace `# BLOCK: <key>` code blocks.

## 模板概述 / Template Overview

| 项目 / Item | 值 / Value |
|---|---|
| ID | `education/solar_system` |
| 分类 / Category | education |
| 默认时长 / Default Duration | 60 秒 / 60s |
| 最大行星数 / Max Planets | 10 |
| 分辨率 / Resolution | 1080p (1920x1080) |
| 帧率 / FPS | 30 |

## 双输出模式 / Dual-Output Mode

- **视频模式 / Video Mode**: `Engine.is_in_movie_maker_mode() == true`，摄像机自动巡游，录制后自动退出。
  Camera auto-tours, auto-quits after recording.
- **游戏模式 / Game Mode**: 自由视角，右键拖拽旋转，左键点击行星显示信息卡片。
  Free view, right-drag to rotate, left-click planet for info card.

---

## 填充点详解 / Fill Points

### 1. `planets` — 行星列表 / Planet List

**位置 / Location**: `scripts/main.gd` → `_spawn_planets()` 函数

**类型 / Type**: `list`，每项含 `name`, `color`, `size`, `orbit_radius`

**约束 / Constraint**: 最多 10 个行星 / Max 10 planets

```gdscript_example
var planet_data = [
    {"name": "Mercury", "color": Color(0.5, 0.5, 0.5), "size": 0.4, "orbit_radius": 3.0},
    {"name": "Venus", "color": Color(0.9, 0.7, 0.3), "size": 0.9, "orbit_radius": 4.5},
    {"name": "Earth", "color": Color(0.2, 0.5, 0.9), "size": 1.0, "orbit_radius": 6.0},
    {"name": "Mars", "color": Color(0.8, 0.3, 0.2), "size": 0.6, "orbit_radius": 7.5},
    {"name": "Jupiter", "color": Color(0.9, 0.8, 0.6), "size": 2.5, "orbit_radius": 10.0},
    {"name": "Saturn", "color": Color(0.9, 0.85, 0.6), "size": 2.1, "orbit_radius": 13.0},
    {"name": "Uranus", "color": Color(0.4, 0.8, 0.9), "size": 1.5, "orbit_radius": 16.0},
    {"name": "Neptune", "color": Color(0.2, 0.3, 0.9), "size": 1.4, "orbit_radius": 19.0},
]

for data in planet_data:
    var planet := MeshInstance3D.new()
    planet.name = data["name"]
    var sphere := SphereMesh.new()
    sphere.radius = data["size"]
    sphere.height = data["size"] * 2.0
    planet.mesh = sphere
    var mat := StandardMaterial3D.new()
    mat.albedo_color = data["color"]
    planet.material_override = mat
    planet.position = Vector3(data["orbit_radius"], 0, 0)
    # 添加碰撞体以支持点击检测 / Add collision for click detection
    var collider := CollisionShape3D.new()
    var shape := SphereShape3D.new()
    shape.radius = data["size"] * 1.5
    collider.shape = shape
    var body := StaticBody3D.new()
    body.add_child(collider)
    planet.add_child(body)
    planets_container.add_child(planet)
    planets.append(planet)
```

### 2. `narration` — 旁白文本 / Narration Text

**位置 / Location**: `scripts/main.gd` → `# BLOCK: narration` 区域

**类型 / Type**: `text`，按时间分段 / Segmented by time

```gdscript_example
var narration_segments = [
    {"time": 0.0, "text": "欢迎来到太阳系。/ Welcome to the Solar System."},
    {"time": 5.0, "text": "这是水星，太阳系最小的行星。/ This is Mercury, the smallest planet."},
    {"time": 10.0, "text": "这是金星，太阳系最热的行星。/ This is Venus, the hottest planet."},
    {"time": 15.0, "text": "这是地球，我们的家园。/ This is Earth, our home."},
    {"time": 20.0, "text": "这是火星，红色星球。/ This is Mars, the red planet."},
    {"time": 25.0, "text": "这是木星，太阳系最大的行星。/ This is Jupiter, the largest planet."},
    {"time": 30.0, "text": "这是土星，以其光环闻名。/ This is Saturn, famous for its rings."},
    {"time": 35.0, "text": "这是天王星，侧向自转的行星。/ This is Uranus, the sideways planet."},
    {"time": 40.0, "text": "这是海王星，最远的行星。/ This is Neptune, the farthest planet."},
]
```

### 3. `camera_path` — 摄像机巡游路径 / Camera Tour Path

**位置 / Location**: `scripts/cinematic.gd` → `play_tour()` 中的 `# BLOCK: camera_path`

**类型 / Type**: `list`，每项含 `pos`, `look_at`, `duration`

```gdscript_example
var path_points = [
    {"pos": Vector3(0, 30, 0.01), "look_at": Vector3.ZERO, "duration": 3.0},
    {"pos": Vector3(15, 5, 15), "look_at": Vector3(3, 0, 0), "duration": 5.0},
    {"pos": Vector3(0, 2, 5), "look_at": Vector3(3, 0, 0), "duration": 4.0},
    {"pos": Vector3(0, 2, 5), "look_at": Vector3(4.5, 0, 0), "duration": 4.0},
    {"pos": Vector3(5, 3, 8), "look_at": Vector3(6, 0, 0), "duration": 4.0},
    {"pos": Vector3(0, 8, 20), "look_at": Vector3.ZERO, "duration": 5.0},
]

for point in path_points:
    await _move_camera_to(point["pos"], point["look_at"], point["duration"])
```

> **注意 / Note**: `look_at` 的 Y 轴不应与摄像机 Y 轴重合（避免万向锁）。添加微小偏移。
> `look_at` Y should not coincide with camera Y (avoid gimbal lock). Add tiny offset.

### 4. `interaction_info` — 点击行星信息 / Click Planet Info

**位置 / Location**: `scripts/gameplay.gd` → `show_info_card()` 中的 `# BLOCK: interaction_info`

**类型 / Type**: `list`，行星名称到信息文本的映射 / Planet name to info text mapping

```gdscript_example
var planet_info = {
    "Mercury": "水星：最靠近太阳，无大气 / Mercury: closest to Sun, no atmosphere",
    "Venus": "金星：表面温度470°C / Venus: surface temp 470°C",
    "Earth": "地球：唯一已知有生命的行星 / Earth: only known planet with life",
    "Mars": "火星：拥有太阳系最高山 / Mars: has the tallest mountain in the Solar System",
    "Jupiter": "木星：太阳系最大行星 / Jupiter: largest planet",
    "Saturn": "土星：以光环系统闻名 / Saturn: famous for its ring system",
    "Uranus": "天王星：自转轴倾斜98° / Uranus: rotation axis tilted 98°",
    "Neptune": "海王星：风速可达2100km/h / Neptune: winds up to 2100km/h",
}
```

---

## 文件结构 / File Structure

```
education/solar_system/
├── project.godot          # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn          # 主场景（预置节点）/ Main scene (preset nodes)
├── scripts/
│   ├── main.gd            # 根脚本（双输出分发）/ Root script (dual-output dispatch)
│   ├── cinematic.gd       # 视频编排器 / Video orchestrator
│   └── gameplay.gd        # 游戏交互逻辑 / Game interaction logic
├── tests/
│   └── test_main.gd       # GdUnit4 测试 / GdUnit4 tests
├── template.json          # 模板元数据 / Template metadata
└── README.md              # 本文件 / This file
```

## 运行方式 / How to Run

```bash
# 视频模式（录制 MP4）/ Video mode (record MP4)
godot --path . --write-movie output.mp4 --fixed-fps 30

# 游戏模式（交互）/ Game mode (interactive)
godot --path .

# 运行测试 / Run tests
godot --path . --script res://tests/test_main.gd
```
