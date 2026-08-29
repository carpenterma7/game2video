# Ex_IDE 模式工作手册 / Ex_IDE Mode Workbook

> 中文：Ex_IDE 模式是"编写故事 → 编写代码 → TTS → 成品视频"的纯 CLI 流水线，渲染过程
> 不调用 LLM、不依赖图形界面。驱动代码通常在 Codex / Trae / WorkBuddy 等外部 AI IDE
> 中编写与调试（编码费用取决于所用模型；仓库根目录的 AGENTS.md 可供外部 IDE 的 Agent
> 直接读取调用）。本手册是后续开发与调用的工作文档。
> English: Ex_IDE is a pure-CLI pipeline "story → code → TTS → final video" whose
> rendering stage makes no LLM calls and needs no GUI. The driver code is typically
> authored and debugged in external AI IDEs such as Codex / Trae / WorkBuddy (coding
> cost depends on the model in use; AGENTS.md at the repo root is ready for those
> agents to read). This workbook documents the workflow for future development.

- 素材总览（165+ 个角色/兵器/场景/特效）：[CODE_ASSETS.md](CODE_ASSETS.md)
- CLI 命令总览：[CLI_REFERENCE.md](CLI_REFERENCE.md)

---

## 1. 目录结构 / Directory Layout

```
Ex_IDE/
├── ex_ide_config.json     # 专属配置（仅 render/tts/i18n 段，无 LLM）
├── manifest.json          # 每个故事最近一次生成记录
├── stories/               # 故事线（*.md，手写投放）
│   └── 01_xxx.md
├── handwritten/           # ★ 手写代码（必填）：每个故事一个目录
│   └── 01_xxx/
│       ├── main.gd        # 电影时间线（运镜/转场/角色动画）
│       ├── storyboard.json# Content Graph（场景+旁白，供 TTS 与字幕）
│       └── main.tscn      # 可选：手写主场景（缺省自动生成）
├── projects/              # 每个故事的 Godot 代码项目（自动生成，含全部代码素材）
├── tts/                   # TTS 音频与字幕中间产物
├── videos/                # 最终成品 .mp4
└── build/                 # 管线工作区
```

## 2. 快速开始 / Quick Start

```bash
g2v ex-ide init                    # 初始化目录与专属配置
# 1. 把故事线写进 Ex_IDE/stories/<故事名>.md
# 2. 在 Ex_IDE/handwritten/<故事名>/ 写 main.gd + storyboard.json
g2v ex-ide run --story <故事名>    # 渲染单个故事（不加 --story 处理全部）
g2v ex-ide list                    # 查看故事/手写代码/视频状态
```

常用 run 参数 / run options：

| 参数 | 默认 | 说明 / Note |
| --- | --- | --- |
| `--duration` | 150 | 目标视频时长（秒）/ target duration (s) |
| `-r, --resolution` | 1080p | 720p / 1080p / 4k |
| `--fps` | 30 | 帧率 / frame rate |
| `--voice` | zh-CN-YunjianNeural | Edge-TTS 语音（默认男·浑厚）/ TTS voice |
| `--bgm` / `--bgm-volume` | 自动 / 0.18 | 背景音乐 / BGM |
| `--dry-run` | - | 只生成代码不渲染 / code only |
| `--force` | - | 已有成品也重新生成 / regenerate |

**中文**：故事名 = `stories/*.md` 的文件名去扩展名；`handwritten/<故事名>/` 目录名必须
与之完全一致，否则该故事被跳过。
**English**: story name = `stories/*.md` filename stem; `handwritten/<story>/` must
match it exactly or the story is skipped.

## 3. storyboard.json 格式 / Storyboard Format

Content Graph JSON——**旁白文本唯一来源**（TTS 与字幕都从这里取）：

```json
{
  "title": "三英战吕布之赤兔马偷鸡案",
  "description": "一句话中英简介 / one-line synopsis",
  "template": "",
  "scenes": [
    {
      "id": "scene_1",
      "name": "桃园结义之烧鸡失踪",
      "duration": 18.0,
      "camera": {"mode": "orbit", "target": "trio"},
      "narration": "旁白正文（该场 TTS 朗读与字幕内容）…"
    }
  ]
}
```

- `duration`：每场秒数，各场之和 ≈ 视频总时长（与 `--duration` 大致对齐）
- `camera.mode`：提示性运镜标注（`cut/pan/orbit/follow/push` 等，实际运镜以 main.gd 为准）
- `narration`：**必须有**——缺失该场无配音无字幕

## 4. main.gd 编写指南 / Writing main.gd

### 4.1 骨架模板 / Skeleton

```gdscript
extends Node3D
## 电影时间线：N 个场景依次上演 / cinematic timeline: N scenes in sequence

var cam: Camera3D
var t := 0.0              # 全局时钟 / global clock
var scene_idx := 0        # 当前场景序号 / current scene index
var chars := {}           # 角色登记表 / character registry

const SCENE_DUR := [18.0, 18.0, 18.0]   # 与 storyboard.json 各场 duration 一致

func _ready() -> void:
    _setup_stage()        # 灯光/天空/雾 / lights, sky, fog
    _spawn_actors()       # 实例化素材 / instantiate assets
    cam = $Camera3D

func _process(d: float) -> void:
    t += d
    var idx := mini(int(t / 18.0), SCENE_DUR.size() - 1)
    if idx != scene_idx:
        scene_idx = idx
    match scene_idx:
        0: _scene_0(d)
        1: _scene_1(d)
        2: _scene_2(d)
```

### 4.2 素材调用 / Spawning Assets

素材库（165+ 个）会被渲染管线**自动全部导出**到项目的 `res://assets/<id>.gd`，
直接 `preload(...).new()` 即可。素材清单与 API 见 [CODE_ASSETS.md](CODE_ASSETS.md)。

```gdscript
# 环境：天空 + 太阳/月亮 + 山川
add_child(preload("res://assets/scene_sky_env.gd").new())
var moon := preload("res://assets/celestial_sun_moon.gd").new()
moon.mode = "moon"
moon.position = Vector3(-30, 45, -60)
add_child(moon)

# 角色：动作/表情/口型 API
var gy := preload("res://assets/char_guanyu.gd").new()
gy.position = Vector3(-2, 0, 0)
gy.rotation_degrees.y = 90.0
add_child(gy)
gy.play_action("attack", 1.2)
gy.set_expression("angry")
gy.start_talking()          # 该角色说话期间开着口型

# 骑乘：武将挂到马背骑手挂点
var horse := preload("res://assets/animal_horse.gd").new()
horse.red_hare = true       # 赤兔
add_child(horse)
var lvbu := preload("res://assets/char_lvbu.gd").new()
lvbu.set_ride(true)
horse.rider_anchor.add_child(lvbu)
horse.play_gait("gallop")

# 军阵/战车
var army := preload("res://assets/army_formation.gd").new()
army.faction = 1            # 0蜀 1魏 2吴
add_child(army)
army.march(true)

# 特效：new()+add_child 即播放，自动销毁
var clash := preload("res://assets/fx_clash_spark.gd").new()
clash.position = Vector3(0, 1.6, 0)
add_child(clash)

var arrow := preload("res://assets/fx_arrow_shot.gd").new()
add_child(arrow)
arrow.shoot(Vector3(-8, 1.6, 0), Vector3(4, 0.6, 0), 40.0)
```

### 4.3 运镜 / Camera Moves

基础范式（推/拉/摇/移/环绕/跟拍），全用 `_process` 内插值实现：

```gdscript
# 环绕 / orbit：绕目标旋转
var a := t * 0.4
cam.position = target + Vector3(cos(a) * 8, 3, sin(a) * 8)
cam.look_at(target + Vector3(0, 1.5, 0))

# 推近 / push：沿视线方向逼近（k 为 0→1 的进度）
var k: float = clampf((t - t0) / dur, 0.0, 1.0)
cam.position = from.lerp(to, k)

# 跟拍 / follow：相机保持偏移跟随角色
cam.position = cam.position.lerp(actor.position + Vector3(0, 3, 6), d * 3.0)
cam.look_at(actor.position + Vector3(0, 1.5, 0))
```

### 4.4 场景切换 / Scene Transitions

fade-out → 清场 → 重建 → fade-in 四步法（CanvasLayer 全屏黑幕）：

```gdscript
var veil := ColorRect.new()          # 全屏黑幕 / fullscreen blackout veil

func _transition(d: float) -> void:
    # 中文：用 veil.color.a 做 0→1→0 的渐变；黑透时清掉旧场景节点、生成新场景
    # English: fade veil.color.a 0→1→0; rebuild scene nodes while fully black
```

切换期间把上一场的角色/道具节点 `queue_free()`，再实例化下一场素材。

### 4.5 注意事项 / Gotchas

- **GDScript 4.4**：`@onready/await/Signal` 是 4.x API；禁用 C 三目 `?:`；
  `clamp()/max()/abs()` 返回 Variant，需 `var k: float = clamp(...)`
- **素材朝向**：角色/马匹默认面朝 +Z；武器原点在握把、+Y 指向刃尖
- **性能**：`army_formation` 默认 8×8；同屏特效避免同时实例化数十个粒子特效
- **一次性特效**：`fx_*` 播完自毁，不要长期持有引用
- **TTS**：旁白来自 storyboard.json 的 `narration`；角色 `start_talking()` 应与
  该场旁白时段对齐（大致同步即可）
- **渲染配置**：分辨率/帧率走 `g2v ex-ide run` 参数或 `Ex_IDE/ex_ide_config.json`
  的 `render` 段；语音/语速在 `tts` 段

## 5. 常用命令速查 / Command Cheatsheet

```bash
g2v ex-ide init                          # 初始化 / init
g2v ex-ide list                          # 状态总览 / status
g2v ex-ide run --story 01_xxx            # 渲染一个 / render one
g2v ex-ide run --story 01_xxx --force    # 强制重渲 / force re-render
g2v ex-ide run --dry-run                 # 只出代码不渲染 / code only
python scripts/build_code_assets.py      # 素材源 → JSON 清单 / rebuild asset JSONs
python scripts/gen_asset_docs.py         # 刷新素材文档 / refresh asset docs
```

## 6. 素材开发规范（扩充素材时）/ Adding New Assets

- 源码放 `assets/code_assets/_src/<id>.gd`，头部 `## @id/@name/@category/@tags/@desc/@usage`
  写在 `extends` 行之后；然后 `python scripts/build_code_assets.py` 构建 JSON、
  `python scripts/gen_asset_docs.py` 刷新文档
- 角色继承 `char_base`（覆写 `_define()`/`_extra_costume()`）；武器继承 `wp_base`；
  场景继承 `scene_base`；特效继承 `fx_base`——详见 [CODE_ASSETS.md](CODE_ASSETS.md)
  与既有同类素材源码
- 新素材必须通过 Godot 4.4.1 headless 冒烟测试（`new()` + 60 帧动画零错误；
  测试时 `HOME` 需重定向到 /tmp 可写目录）

## 7. 视频质量实战经验 / Video Quality Field Notes

> 中文：以下经验来自 2026-08-27/28 的实拍调优（首个成片：01_张飞美人图之谜），
>      用于解决"画面全是大远景/糊成一片/人物看不清"的问题。做新视频前先读一遍。
> English: Lessons from real shoots on 2026-08-27/28 (first finished film:
>          01_张飞美人图之谜), fixing "all wide shots / flat haze / unreadable
>          characters". Read this section before making a new video.

### 7.1 电影感运镜参数 / Cinematic Camera Numbers

- **长焦压缩**：`cam.fov = 38`（远摄压缩感）。默认 75° 广角会显得人小、场景空。
  Telephoto compression: `cam.fov = 38`; default 75° makes people tiny.
- **机位距离公式**（fov=38 垂直视野 ≈ 0.69×距离，主体高度需 ≤ 0.55×距离）：
  站立角色 1.9m → ≥4m；骑马角色（人+马 ~3m）→ ≥5.5m；立架长兵器（3m）→ ≥4.5m。
  违背必裁头/裁半身——这正是"画面只显示一半"的根因。
  Distance formula: vertical span = 0.69 × distance; standing figure ≥4 m,
  mounted figure ≥5.5 m, 3 m rack weapon ≥4.5 m — or heads get cropped.
- **挥臂贴脸**：attack/attack_heavy 的手臂球节会挥进 3m 内的镜头，
  交锋特写机位须退到 4.5m+ 且避开攻击朝向的 ±60° 扇面。
  Attack swings throw arm spheres into cameras closer than 3 m —
  keep duel CUs at 4.5 m+ off the swing arc.
- **景别距离**（FOV 38 下实测修正 / calibrated by real shoots）：
  - 面部特写（头+肩完整）：≥2.5m；上半身/过肩：≥3m
  - 全身/七分身（站立）：4–5m；骑马全身：≥5.5m；长兵器全貌：≥4.5m
  - **禁止航拍/大远景**：3D 大远景画面质量差（人物变成像素点、雾蒙蒙一片）
- **视线高度**：`cam.look_at()` 的目标点取 `Vector3(0, 1.0, 0)` 到 `(0, 1.2, 0)`
  （约胸口到下巴），头才不会出画。别 look_at 脚底。
- **帐内戏**：帐篷等室内场景半径 ≥4.6m，否则中近景没机位。

### 7.2 灯光与雾 / Lighting & Mist

- **动态阴影闪烁**：`scene_sky_env` 太阳默认 `shadow_enabled = true`，
  Movie Maker 离屏渲染下球体拼接角色的自阴影会剧烈闪烁。
  修法：每场建完后遍历场景树把所有 Light3D 的 shadow 关掉
  （参考 02 号故事的 `_stable_lighting()`）。
  scene_sky_env's sun has shadows on by default → severe shadow shimmer on
  sphere-segment characters in Movie Maker; disable all Light3D shadows
  per scene after build.
- **地面颜色闪烁（Z-fighting）**：多个场景素材都在 y=0 铺地面平板，
  `scene_sky_env`（520×360）与 `scene_mountain_range`（280×190）的背景底板
  曾与草原/城墙等主地面共面 → 深度冲突闪烁。已在素材层修复：
  背景底板下沉（sky_env -0.6m、mountain_range -0.35m）。新场景素材请遵守
  **背景板地面必须低于主场景地面**。
  Ground flicker was z-fighting between coplanar y=0 floor plates;
  backdrop plates are now sunk below local grounds — keep that rule.
- `scene_sky_env` 的 `mist_on` 默认 `true`——**近景/特写必须设 `false`**，
  否则 22m 半径的地面雾球会吞掉低机位镜头（画面糊成灰白）。
- 逆光/夜戏人脸发黑： dusk 用太阳 -26°、ambient 1.05、sun energy 1.3；
  char_base 已内置脸部补光（头前 OmniLight3D energy 0.55 range 1.6m）。
- 角色近景默认扛刀/立枪姿势（`_pose_weapon()` 刃尖朝上略后倾 -25°x），
  任何机位都能拍到兵器。**注意 -150° 是错的**——会把刃尖转到下方。

### 7.6bis 制作规则清单 / Production Rules（强制 / MANDATORY）

> 中文：以下四条为成片强制规则，违反任何一条都要返工。
> English: mandatory rules; any violation requires rework.

1. **时长不凑整数**——总时长可以超过 2 分钟，按叙事需要定。
   用分场时长数组（`SCENE_DURS` + `_scene_at(t)` + `scene_start`），
   打斗/重头戏加长到 14–16 秒，过渡场 12 秒。不要把所有场硬凑成同一时长。
   Total duration may exceed 2 minutes — use a per-scene duration array;
   extend fight scenes to 14–16 s, keep transitions at 12 s.
2. **兵器始终头朝上**——`char_base._pose_weapon()` 固定 -25°x（刃尖朝上
   略后倾），永远不要改回 -150°（会把刃尖转到下方）。陈列兵器同样刃尖朝上。
   Weapons always tip-UP: keep `_pose_weapon` at -25°x; never -150°.
3. **人物不被遮挡**——建场景后逐机位检查：场景物件（帐篷/招牌/卷轴/
   诊台/兵器架）不得挡住主要角色面部与躯干；道具放主体侧面；
   大件特效（金光柱/气场柱/尘暴）距离镜头 ≥5m，近景只用小型星芒。
   After building each scene, verify every camera: props (tents/signs/
   scrolls/desks/racks) must not block faces or torsos; keep big FX ≥5 m.
4. **打斗过程可读**——回合制慢攻：每次攻击只触发一次
   （`action != "attack"` 守卫 + 时间窗），速度 0.45–0.6，
   火花特效在挥砍顶点出现；禁止每帧重复调用 `play_action`
   （会重置动画计时，挥砍瞬间消失）。
   Readable fights: round-based slow attacks (speed 0.45–0.6), triggered
   once per round; never call play_action every frame (it resets the
   animation timer and the swing vanishes).

### 7.3 Godot 4.4 Movie Maker 坑 / Engine Bugs

- **Camera3D 分组失效**（已修）：GPU 离屏/Movie Maker 模式下 Camera3D 自动加
  "cameras" 分组可能静默失败（groups 为空），导致兜底相机抢不走视角 →
  全片大远景。修复在 `godot_runner.py` 的 `_STAGE_RIG_GD._foreign_camera()`
  （场景树递归扫描兜底）。**注意：管线不会覆盖已存在的 `ex_stage_rig.gd`**——
  老项目要手动删掉项目里的旧 rig 文件才能吃到修复。
- 修改 char_base 等被继承的基类后，**必须先跑 Godot parse check** 再重渲：
  `dict["k"]` 返回 Variant（`var x := ...` 会炸，要显式 `: float`）；
  位置参数省略中间参数会错位（如 `_cyl(..., skin_col, 10)` 会把 10 塞进
  `rot: Vector3`）。

### 7.4 旁白与 TTS / Narration & TTS

- **每 13 秒场景旁白 ≤ 58 字**，否则 TTS 截断（日志出现"配音截断"警告）。
  写 storyboard.json 时数字数。
- 骑手挂载：`horse.rider_anchor.add_child(rider)` 直接挂，**不要用 `_spawn`**
  （会 double-parent 报错）。挂后把骑手 `position.y` 下移 ~0.35 贴鞍，
  否则骑手明显悬空（尤其腿长角色如吕布）。
  After mounting, offset rider y by -0.35 or they visibly hover.
- **特效近景禁用大件**：`fx_golden_light` 光柱与 `fx_duel_shockwave` 尘雾
  在 3m 内会糊满整个画面——近景改用 `fx_hit_burst`（小星芒），
  大件特效只放远景机位。Big translucent FX pillars/dust swallow close-ups;
  use small hit-flares near camera.

### 7.5 成片帧 QA 自动化 / Automated Frame QA

抽帧 + PIL 分析，量化验证"是不是近景、有没有拍糊"：

```bash
# 抽帧：必须用项目自带 ffmpeg（sandbox PATH 里的 ffmpeg 缺图像编码器）
runtimes/ffmpeg/ffmpeg -i video.mp4 -vf fps=1/5 frame_%03d.png
```

```python
# 判定标准：顶部主色占比 <40% 为过（不是纯天空/雾），中心肤色占比 >8% 为过（有人脸近景）
# Pass = top-color pct < 40% AND center skin-tone pct > 8%
```

- macOS **没有 `timeout` 命令**——别用它做"零错误"判定（会假阳性）。
- Godot headless 测试必须 `HOME=/tmp/xxx` 重定向，否则引擎启动即崩。

### 7.6 角色视觉质量要点 / Character Readability

- char_base 五官已放大到卡通级（眼睛 r≈0.185hr、眉毛 0.105hr 厚、嘴 0.34×0.17hr），
  3–4m 距离可读；头发加厚（含鬓角+刘海）解决"秃头感"。
- 表情幅度已加大（眉 26°、嘴角 34°），写 `set_expression()` 时可放心用足。
- 角色素材 ID 与武器自动佩戴（`@export armed`）已配好，无需手动挂兵器。
