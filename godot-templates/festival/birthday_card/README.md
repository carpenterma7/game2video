# 生日贺卡模板 / Birthday Card Template

> 3D 生日场景（蛋糕/气球/礼物/烟花/祝福文字），双输出：视频 + 互动游戏。
> 3D birthday scene (cake/balloons/gifts/fireworks/blessing text), dual-output: video + interactive game.

## 模板结构 / Template Structure

```
festival/birthday_card/
├── project.godot          # Godot 4.4 项目配置 / Godot 4.4 project config
├── scenes/main.tscn       # 主场景（预置节点）/ Main scene (preset nodes)
├── scripts/
│   ├── main.gd            # 根脚本（双输出骨架）/ Root script (dual-output skeleton)
│   ├── cinematic.gd       # 视频编排（Movie Maker 模式）/ Video orchestration
│   └── gameplay.gd        # 交互逻辑（游戏模式）/ Interactive logic
├── tests/test_main.gd     # GdUnit4 测试 / GdUnit4 tests
├── template.json          # 模板元数据 / Template metadata
└── README.md              # 本文件 / This file
```

## 填充点说明 / Fill Points

AI 仅需填充以下 `# AI_FILL: <key>` 标记处，`# BLOCK: <key>` 标记的代码块可整体替换。
AI only needs to fill `# AI_FILL: <key>` markers; `# BLOCK: <key>` code blocks can be replaced wholesale.

### 1. blessing_text（祝福语 / Blessing text）

- **类型 / Type**: `text`
- **位置 / Location**: `scripts/main.gd` 的 `blessing_text` 变量，`_show_blessing()` 方法
- **说明 / Description**: 生日祝福语，支持多行（用 `\n` 分隔）。视频模式在末尾浮现，游戏模式在吹灭蜡烛后显示。
  Birthday blessing text, supports multiple lines (separated by `\n`). Appears at the end in video mode, after blowing candles in game mode.
- **示例 / Example**:
  ```
  生日快乐！愿你岁岁平安，年年如意。
  Happy Birthday! May peace and joy follow you always.
  ```

### 2. recipient_name（寿星名字 / Recipient name）

- **类型 / Type**: `string`
- **位置 / Location**: `scripts/main.gd` 的 `recipient_name` 变量
- **说明 / Description**: 寿星姓名，将显示在祝福语前（`Dear <name>`）。
  Recipient name, shown before the blessing (`Dear <name>`).
- **示例 / Example**: `小明` / `Alice`

### 3. theme（场景主题 / Scene theme）

- **类型 / Type**: `dict`
- **位置 / Location**: `scripts/main.gd` 的 `theme` 变量，`_setup_scene()` 方法
- **说明 / Description**: 场景颜色与装饰主题。包含以下键：
  Scene color and decoration theme. Contains keys:
  - `cake_color` (Color): 蛋糕颜色 / Cake color
  - `balloon_colors` (Array[Color]): 气球颜色列表 / Balloon color list
  - `background_color` (Color): 背景颜色 / Background color
  - `gift_color` (Color): 礼物颜色 / Gift color
- **示例 / Example**:
  ```gdscript
  {
      "cake_color": Color(1.0, 0.85, 0.9, 1.0),  # 粉色蛋糕 / Pink cake
      "balloon_colors": [Color(1,0.3,0.5), Color(0.3,0.7,1), Color(1,0.9,0.3)],
      "background_color": Color(0.1, 0.05, 0.15, 1),  # 深紫背景 / Dark purple
      "gift_color": Color(0.9, 0.8, 0.2, 1)  # 金色礼物 / Gold gift
  }
  ```

### 4. music（背景音乐 / Background music）

- **类型 / Type**: `string`
- **位置 / Location**: `scripts/cinematic.gd` 的 `music_path` 变量，`_play_bgm()` 方法
- **说明 / Description**: 背景音乐资源路径（`.ogg` / `.mp3` / `.wav`）。仅视频模式播放。留空则静音。
  Background music resource path (`.ogg` / `.mp3` / `.wav`). Played in video mode only. Empty = silent.
- **示例 / Example**: `res://assets/music/birthday.ogg`

## 双输出行为 / Dual-Output Behavior

| 模式 / Mode | 触发 / Trigger | 流程 / Flow |
|---|---|---|
| 视频 / Video | `godot --write-movie out.avi` | 蛋糕出现 → 点蜡烛 → 烟花 → 祝福浮现 → 自动退出 |
| 游戏 / Game | `godot` 正常运行 | 点击蜡烛吹灭 → 烟花 → 显示祝福 |

## 运行方式 / How to Run

```bash
# 游戏模式（可交互）/ Game mode (interactive)
godot --path festival/birthday_card

# 视频模式（录制 avi）/ Video mode (record avi)
godot --path festival/birthday_card --write-movie output.avi --fixed-fps 30

# 运行测试 / Run tests
gdunit4-cli -s res://tests/test_main.gd
```

## 约束 / Constraints

- 分辨率 / Resolution: 1080p (1920x1080)
- Godot 4.4 / GDScript 2.0
- 渲染器 / Renderer: gl_compatibility（兼容 headless 录制 / compatible with headless recording）
