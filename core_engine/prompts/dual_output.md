# 双输出规范 / Dual Output Specification

> 同一份代码，零边际成本输出视频 + 游戏 + 互动叙事。
> One codebase, zero marginal cost output: video + game + interactive narrative.

## 核心原则 / Core Principle

生成的 Godot 项目必须同时支持两种运行模式：
The generated Godot project must support two run modes simultaneously:

1. **视频模式（Movie Maker）**：`godot --write-movie output.mp4` 自动录制
   **Video mode (Movie Maker)**: auto-recorded via `--write-movie`

2. **游戏模式（正常运行）**：`godot` 正常启动，可交互
   **Game mode (normal run)**: normal start, interactive

## 代码结构模板 / Code Structure Template

```gdscript
extends Node

func _ready():
    # 中文：Godot 4.4.1 用 get_write_movie_path() 判断 Movie Maker 模式
    #      （is_in_movie_maker_mode() 不存在，会导致解析错误）
    # English: Use get_write_movie_path() to detect Movie Maker mode in Godot 4.4.1
    #          (is_in_movie_maker_mode() does NOT exist and causes a parse error)
    if Engine.get_write_movie_path() != "":
        # 视频模式：自动播放时间线 / Video: auto-play timeline
        _play_timeline()
    else:
        # 游戏模式：启用玩家控制 / Game: enable player control
        _enable_player_control()

func _play_timeline():
    # 按时间线执行动作 / Execute actions on timeline
    await _scene_1()
    await _scene_2()
    # 录制结束自动退出 / Recording ends, auto-quit
    get_tree().quit()

func _enable_player_control():
    # 启用 UI、输入处理 / Enable UI, input handling
    pass
```

## 视频模式注意 / Video Mode Notes

- **不要**用 `await Input.action_pressed()`（会卡住录制）
- **不要**显示需要用户点击的对话框
- 用 `await get_tree().create_timer(t).timeout` 控制时序
- 帧率固定（`--fixed-fps 30`），动作需与帧率对齐

## 游戏模式注意 / Game Mode Notes

- 启用 `Camera3D` 的自由视角（`camera.current = true`）
- 添加 UI 控件（按钮、提示）
- 处理 `Input` 事件
- 添加重置/退出按钮

## 输出清单 / Output Checklist

生成的项目应包含 / Generated project should contain:
- [x] `project.godot` — 项目配置（含 Movie Maker 设置）
- [x] `main.tscn` — 主场景
- [x] `main.gd` — 主脚本（含双输出逻辑）
- [x] 场景文件（`.tscn`）
- [x] 资产引用（代码素材/音频）
