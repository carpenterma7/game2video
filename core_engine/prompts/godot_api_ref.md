# Godot 4.4 API 参考手册（防幻觉）/ Godot 4.4 API Reference (Anti-Hallucination)

> 此文件注入 LLM 上下文，防止将 4.x API 写成 3.x。
> This file is injected into LLM context to prevent writing 3.x APIs instead of 4.x.

## 常见 3.x → 4.x 变更 / Common 3.x → 4.x Changes

| Godot 3.x (错误) | Godot 4.x (正确) | 说明 / Note |
|---|---|---|
| `export var` | `@export var` | 导出变量 / Export variable |
| `onready var` | `@onready var` | 就绪变量 / Onready variable |
| `func _ready()` | `func _ready()` | 相同（未变）/ Same |
| `get_node("path")` | `$path` 或 `get_node("path")` | 节点引用 / Node reference |
| `.connect("signal", self, "method")` | `.signal.connect(method)` | 信号连接 / Signal connect |
| `Vector2(1, 0).angle()` | `Vector2(1, 0).angle()` | 相同 / Same |
| `yield(func(), "completed")` | `await func()` | 等待 / Await |
| `Tween.new()` | `create_tween()` | 补间动画 / Tween |
| `label.text = "x"` | `label.text = "x"` | 相同 / Same |
| `Input.is_action_pressed("ui_left")` | `Input.is_action_pressed("ui_left")` | 相同 / Same |

## 双输出 API / Dual Output API

```gdscript
# 判断当前是否在视频录制模式 / Check if in movie maker (video recording) mode
# 中文：Godot 4.4.1 中 is_in_movie_maker_mode() 不存在，必须用 get_write_movie_path()
# English: is_in_movie_maker_mode() does NOT exist in Godot 4.4.1; use get_write_movie_path()
if Engine.get_write_movie_path() != "":
    # 视频模式：自动播放时间线 / Video mode: auto-play timeline
    pass
else:
    # 游戏模式：启用玩家控制 / Game mode: enable player control
    pass
```

## Movie Maker 模式关键点 / Movie Maker Mode Key Points

- 视频模式用 `--write-movie` 启动 Godot，自动录制（**不能**与 `--headless` 同时使用，需要 GPU 渲染）
- 视频模式下 `Engine.get_write_movie_path()` 返回非空字符串（电影输出路径）
- **`Engine.is_in_movie_maker_mode()` 在 Godot 4.4.1 中不存在**，使用会导致脚本解析失败
- 不要在视频模式中等待用户输入（会卡住录制）
- 用 `await get_tree().create_timer(seconds).timeout` 控制时序

## 常用节点 / Common Nodes

- `Node2D` / `Node3D` / `Control` — 基础节点类型 / Base node types
- `Sprite2D` (4.x) — 替代 3.x 的 `Sprite`
- `Label` — 文字显示 / Text display
- `Camera2D` / `Camera3D` — 摄像机 / Camera
- `AnimationPlayer` — 动画播放 / Animation player
- `Timer` — 定时器 / Timer
