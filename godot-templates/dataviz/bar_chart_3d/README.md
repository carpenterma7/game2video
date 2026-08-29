# 3D柱状图模板 / 3D Bar Chart Template

> AI 填充指南 — 在 `# AI_FILL: <key>` 标记处填充内容，替换 `# BLOCK: <key>` 代码块。
> AI Filling Guide — Fill content at `# AI_FILL: <key>` markers, replace `# BLOCK: <key>` code blocks.

## 模板概述 / Template Overview

| 项目 / Item | 值 / Value |
|---|---|
| ID | `dataviz/bar_chart_3d` |
| 分类 / Category | dataviz |
| 默认时长 / Default Duration | 30 秒 / 30s |
| 最大柱体数 / Max Bars | 20 |
| 分辨率 / Resolution | 1080p (1920x1080) |
| 帧率 / FPS | 30 |

## 双输出模式 / Dual-Output Mode

- **视频模式 / Video Mode**: `Engine.is_in_movie_maker_mode() == true`，柱体从 0 依次增长到目标高度，配合旁白，录制后自动退出。
  Bars grow from 0 to target height sequentially with narration, auto-quits after recording.
- **游戏模式 / Game Mode**: 鼠标悬停柱体显示数值并高亮，按 S 键切换排序。
  Hover bar to show value and highlight, press S to toggle sort order.

---

## 填充点详解 / Fill Points

### 1. `data` — 数据列表 / Data List

**位置 / Location**: `scripts/main.gd` → `_spawn_bars()` 函数

**类型 / Type**: `list`，每项含 `label` 和 `value`

**约束 / Constraint**: 最多 20 个柱体 / Max 20 bars

```gdscript_example
chart_data = [
    {"label": "Jan", "value": 30},
    {"label": "Feb", "value": 45},
    {"label": "Mar", "value": 62},
    {"label": "Apr", "value": 58},
    {"label": "May", "value": 71},
    {"label": "Jun", "value": 85},
    {"label": "Jul", "value": 92},
    {"label": "Aug", "value": 78},
]

var count := chart_data.size()
var total_width := (count - 1) * BAR_SPACING
for i in count:
    var data := chart_data[i]
    var bar := CSGBox3D.new()
    bar.name = "Bar_%s" % data["label"]
    bar.size = Vector3(BAR_WIDTH, 0.01, BAR_WIDTH)
    bar.position = Vector3(i * BAR_SPACING - total_width / 2.0, 0, 0)
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.3, 0.6, 0.9)
    bar.material = mat
    # 添加碰撞体以支持悬停检测 / Add collision for hover detection
    var collider := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = Vector3(BAR_WIDTH, data["value"] * HEIGHT_SCALE, BAR_WIDTH)
    collider.shape = shape
    var body := StaticBody3D.new()
    body.add_child(collider)
    bar.add_child(body)
    bars_container.add_child(bar)
    bars.append(bar)
    # 添加标签 / Add label
    var label := Label3D.new()
    label.text = data["label"]
    label.position = Vector3(i * BAR_SPACING - total_width / 2.0, -0.5, 0)
    labels_container.add_child(label)
```

### 2. `colors` — 颜色方案 / Color Scheme

**位置 / Location**: `scripts/gameplay.gd` → `_get_bar_value()` 中的 `# BLOCK: colors`

**类型 / Type**: `list`，按数值范围分配颜色 / Assign colors by value range

```gdscript_example
var color_scheme = {
    "high": Color(0.2, 0.8, 0.3),     # 高值绿色 / high value green
    "medium": Color(0.9, 0.8, 0.2),    # 中值黄色 / medium value yellow
    "low": Color(0.9, 0.3, 0.2),       # 低值红色 / low value red
}

# 根据数值范围分配颜色 / Assign color based on value range
func _get_color_for_value(value: float, max_value: float) -> Color:
    var ratio := value / max_value
    if ratio > 0.66:
        return color_scheme["high"]
    elif ratio > 0.33:
        return color_scheme["medium"]
    else:
        return color_scheme["low"]
```

### 3. `narration` — 旁白文本 / Narration Text

**位置 / Location**: `scripts/main.gd` → `# BLOCK: narration` 区域

**类型 / Type**: `text`，按时间分段 / Segmented by time

```gdscript_example
var narration_segments = [
    {"time": 0.0, "text": "这是月度销售数据 / This is monthly sales data"},
    {"time": 3.0, "text": "一月销售额30万 / January sales 30k"},
    {"time": 5.0, "text": "二月增长至45万 / February grew to 45k"},
    {"time": 7.0, "text": "三月达到62万 / March reached 62k"},
    {"time": 9.0, "text": "七月达到峰值92万 / July peaked at 92k"},
    {"time": 12.0, "text": "整体趋势上升 / Overall upward trend"},
]
```

### 4. `animation_timing` — 增长动画时序 / Growth Animation Timing

**位置 / Location**: `scripts/cinematic.gd` → `play_growth_animation()` 中的 `# BLOCK: animation_timing`

**类型 / Type**: `list`，每项含 `index`, `delay`, `duration`

```gdscript_example
var timing = [
    {"index": 0, "delay": 0.0, "duration": 1.0},
    {"index": 1, "delay": 0.5, "duration": 1.0},
    {"index": 2, "delay": 1.0, "duration": 1.0},
    {"index": 3, "delay": 1.5, "duration": 1.0},
    {"index": 4, "delay": 2.0, "duration": 1.0},
    {"index": 5, "delay": 2.5, "duration": 1.0},
    {"index": 6, "delay": 3.0, "duration": 1.0},
    {"index": 7, "delay": 3.5, "duration": 1.0},
]

# 启动所有柱体的增长（带延迟）/ Start all bar growth (with delay)
var tweens: Array = []
for t in timing:
    var idx: int = t["index"]
    if idx >= _bars.size():
        continue
    var bar: Node = _bars[idx]
    var value: float = _data[idx]["value"]
    var target_height: float = value * HEIGHT_SCALE
    var delay: float = t["delay"]
    var duration: float = t["duration"]

    var tween := create_tween()
    tween.tween_interval(delay)
    tween.tween_property(bar, "size:y", target_height, duration)
    tween.parallel().tween_property(bar, "position:y", target_height / 2.0, duration)
    tweens.append(tween)

# 等待所有 Tween 完成 / Wait for all tweens to finish
for tween in tweens:
    await tween.finished

# 摄像机全景移动 / Camera overview movement
await move_camera_overview(3.0)
```

> **注意 / Note**: 视频模式中不要等待用户输入，所有时序用 `await get_tree().create_timer()` 或 `await tween.finished` 控制。
> Don't wait for user input in video mode; control all timing with timers or tween completion.

---

## 文件结构 / File Structure

```
dataviz/bar_chart_3d/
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
