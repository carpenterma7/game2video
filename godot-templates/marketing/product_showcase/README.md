# 产品展示模板 / Product Showcase Template

> **模板ID / Template ID**: `marketing/product_showcase`
> **分类 / Category**: marketing
> **默认时长 / Default Duration**: 30秒 / 30s
> **分辨率 / Resolution**: 1080p (1920x1080)
> **双输出 / Dual Output**: 视频（Movie Maker 录制）+ 游戏（交互拖拽）/ Video (Movie Maker) + Game (interactive drag)

---

## 概述 / Overview

本模板用于生成产品3D展示内容，同一份 Godot 项目可输出：
This template generates 3D product showcase content. One Godot project outputs:

- **视频模式**：多角度摄像机切换 + 卖点文字淡入 + 品牌展示
  **Video mode**: multi-angle camera switching + selling point fade-in + brand display
- **游戏模式**：用户拖拽旋转产品 + 点击热点查看卖点
  **Game mode**: user drags to rotate product + click hotspots for selling points

模式切换通过 `Engine.is_in_movie_maker_mode()` 自动判断，无需用户干预。
Mode is auto-detected via `Engine.is_in_movie_maker_mode()`, no user intervention needed.

---

## 填充点列表 / Fill Points

AI 需要填充以下 4 个填充点：
AI must fill the following 4 fill points:

| 填充点 / Fill Point | 类型 / Type | 说明 / Description |
|---|---|---|
| `product_model` | string | 产品GLB路径或资产ID / Product GLB path or asset ID |
| `selling_points` | list | 卖点文字（3-5个，带出现时机）/ Selling points with timing |
| `camera_angles` | list | 摄像机角度序列 / Camera angle sequence |
| `bgm` | string | 背景音乐路径 / Background music path |

---

## 填充指南 / Filling Guide

### 1. product_model（产品模型 / Product Model）

**位置 / Location**: `scripts/main.gd` → `_load_product()` 函数
**Function**: `scripts/main.gd` → `_load_product()`

**标记 / Markers**:
```
# BLOCK: product_model
# AI_FILL: product_model
```

**填充格式 / Fill Format**:
```gdscript
var product_path: String = "res://assets/products/my_product.glb"
```

**说明 / Notes**:
- 填入 GLB/GLTF 文件路径（相对于 res://）
  Fill in GLB/GLTF file path (relative to res://)
- 模型会自动加载到 `ProductRoot` 节点下
  Model auto-loaded as child of `ProductRoot` node
- 如路径为空，模板会生成占位立方体
  If path is empty, template generates a placeholder cube
- 建议模型尺寸不超过 3x3x3 单位，居中于原点
  Recommended model size ≤ 3x3x3 units, centered at origin

### 2. selling_points（卖点文字 / Selling Points）

**位置 / Location**: `scripts/main.gd` → `_setup_selling_points()` 函数
**Function**: `scripts/main.gd` → `_setup_selling_points()`

**标记 / Markers**:
```
# BLOCK: selling_points
# AI_FILL: selling_points
```

**填充格式 / Fill Format**:
```gdscript
selling_points = [
    {"text": "精美设计 / Elegant Design", "time": 2.0},
    {"text": "坚固耐用 / Durable Build", "time": 8.0},
    {"text": "智能科技 / Smart Technology", "time": 14.0},
    {"text": "超长续航 / Long Battery Life", "time": 20.0},
]
```

**字段说明 / Field Description**:
- `text`: 卖点文字（建议中英双语）/ Selling point text (bilingual recommended)
- `time`: 出现时间（秒，视频模式中按此时间显示）
  Appearance time (seconds; shown at this time in video mode)

**说明 / Notes**:
- 建议 3-5 个卖点 / 3-5 selling points recommended
- 每条显示约 3 秒后淡出 / Each displays ~3s then fades out
- 游戏模式中，卖点对应产品周围的热点
  In game mode, selling points correspond to hotspots around the product

### 3. camera_angles（摄像机角度 / Camera Angles）

**位置 / Location**: `scripts/cinematic.gd` → `_setup_camera_angles()` 函数
**Function**: `scripts/cinematic.gd` → `_setup_camera_angles()`

**标记 / Markers**:
```
# BLOCK: camera_angles
# AI_FILL: camera_angles
```

**填充格式 / Fill Format**:
```gdscript
camera_angles = [
    {"position": Vector3(0, 2, 5), "look_at": Vector3.ZERO, "duration": 4.0, "label": "正面 / Front"},
    {"position": Vector3(4, 1.5, 3), "look_at": Vector3.ZERO, "duration": 4.0, "label": "侧面 / Side"},
    {"position": Vector3(0, 5, 0.5), "look_at": Vector3.ZERO, "duration": 3.0, "label": "俯视 / Top"},
    {"position": Vector3(-3, 1, 4), "look_at": Vector3.ZERO, "duration": 4.0, "label": "特写 / Close-up"},
]
```

**字段说明 / Field Description**:
- `position`: 摄像机位置（Vector3）/ Camera position
- `look_at`: 摄像机注视点（Vector3）/ Camera look-at target
- `duration`: 该角度持续时间（秒）/ Duration at this angle (seconds)
- `label`: 角度名称（可选，用于调试）/ Angle name (optional, for debugging)

**说明 / Notes**:
- 摄像机使用 Tween 平滑过渡 / Camera transitions use Tween smoothing
- 建议总时长 = 各 duration 之和 ≈ `default_duration`（30秒）
  Recommended total = sum of durations ≈ default_duration (30s)
- `look_at` 通常为 `Vector3.ZERO`（产品中心）
  `look_at` is usually `Vector3.ZERO` (product center)

### 4. bgm（背景音乐 / Background Music）

**位置 / Location**: `scripts/main.gd` → `_play_bgm()` 函数
**Function**: `scripts/main.gd` → `_play_bgm()`

**标记 / Markers**:
```
# BLOCK: bgm
# AI_FILL: bgm
```

**填充格式 / Fill Format**:
```gdscript
var bgm_path: String = "res://assets/audio/bgm.ogg"
```

**说明 / Notes**:
- 支持 .ogg / .wav / .mp3 格式 / Supports .ogg / .wav / .mp3
- 留空则不播放音乐 / Leave empty to skip music
- 音乐循环播放 / Music loops automatically

---

## 双输出行为 / Dual Output Behavior

### 视频模式（Movie Maker）/ Video Mode
启动命令 / Launch command:
```bash
godot --path . --write-movie output.mp4 --resolution 1920x1080 --fixed-fps 30
```

行为 / Behavior:
1. 加载产品模型 / Load product model
2. 按摄像机角度序列自动切换 / Auto-switch camera angles
3. 按时间线显示卖点文字 / Show selling points on timeline
4. 播放背景音乐 / Play background music
5. 录制结束后自动退出 / Auto-quit after recording

### 游戏模式（正常运行）/ Game Mode
启动命令 / Launch command:
```bash
godot --path .
```

行为 / Behavior:
1. 加载产品模型 / Load product model
2. 鼠标拖拽旋转产品 / Mouse drag to rotate product
3. 点击产品周围热点查看卖点 / Click hotspots for selling points
4. 卖点文字淡入显示 / Selling point text fades in
5. 按 ESC 退出 / Press ESC to quit

---

## 约束 / Constraints

- 分辨率 / Resolution: 1080p (1920x1080)
- 帧率 / FPS: 30
- 渲染器 / Renderer: GL Compatibility（支持 Web 导出）/ Supports Web export
- 产品模型 / Product model: GLB/GLTF 格式 / format

---

## 文件结构 / File Structure

```
marketing/product_showcase/
├── project.godot              # Godot 4.4 项目配置 / Project config
├── scenes/
│   └── main.tscn              # 主场景（预置节点）/ Main scene (preset nodes)
├── scripts/
│   ├── main.gd                # 双输出根脚本 / Dual-output root script
│   ├── cinematic.gd           # 视频编排（摄像机切换）/ Video orchestration
│   └── gameplay.gd            # 交互逻辑（拖拽+热点）/ Interactive logic
├── tests/
│   └── test_main.gd           # GdUnit4 测试 / GdUnit4 tests
├── template.json              # 模板元数据 / Template metadata
└── README.md                  # 本文件 / This file
```
