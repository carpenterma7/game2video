#!/usr/bin/env python3
"""
scripts/gen_asset_docs.py - 代码素材库参考文档生成器 / Code asset docs generator

中文：扫描 assets/code_assets/_src/*.gd 的 @meta 头注释，自动生成
     docs/CODE_ASSETS.md 素材总览文档（分类表格 + 通用 API 备查）。
     素材扩充后重新运行本脚本即可刷新文档：
         python scripts/gen_asset_docs.py
English: Scans @meta headers of assets/code_assets/_src/*.gd and generates
         docs/CODE_ASSETS.md (category tables + common API reference).
         Re-run after adding assets to refresh the doc:
             python scripts/gen_asset_docs.py
"""

import re
import sys
from datetime import date
from pathlib import Path

# 项目根 / project root
ROOT = Path(__file__).resolve().parents[1]
SRC_DIR = ROOT / "assets" / "code_assets" / "_src"
OUT_PATH = ROOT / "docs" / "CODE_ASSETS.md"

META_RE = re.compile(r"^##\s*@(\w+)\s+(.*)$")

# 分类显示定义 / category display metadata
CATEGORIES = [
    ("character", "人物（三国演义 / 西游记 / 通用）", "角色基类 char_base：14 种动作 + 10 种表情 + 说话口型"),
    ("weapon", "兵器 / 法宝", "武器基类 wp_base：程序化网格，原点在握把，+Y 指向刃尖"),
    ("scene", "场景", "场景基类 scene_base：山体/水面/地面等程序化组合"),
    ("fx", "特效", "特效基类 fx_base：一次性播放，寿命结束自动销毁"),
]

# 基类与特殊素材的 API 备查（手写章节，随基类演进更新）
# API reference for base classes & multi-purpose assets (hand-written section)
API_SECTION = """## 通用调用范式 / Common Usage Patterns

所有素材在 Godot 项目中的规范路径为 `res://assets/<素材id>.gd`（渲染管线会把全部素材
导出到每个 Godot 项目的该位置），统一用 `preload`/`load` + `.new()` 实例化。

All assets live at the canonical path `res://assets/<asset_id>.gd` inside every
generated Godot project (the pipeline exports the whole library there).
Instantiate via `preload`/`load` + `.new()`.

### 角色通用 API / Character API（全部 char_* 与 soldier_*）

```gdscript
var gy := preload("res://assets/char_guanyu.gd").new()
gy.position = Vector3(0, 0, 5)
add_child(gy)
gy.play_action("walk", 1.0)      # 动作：idle/walk/run/attack/attack_heavy/
                                 # hit/dodge/die/ride/laugh/point/salute/bow/cheer
gy.set_expression("angry")       # 表情：neutral/happy/angry/surprised/pain/
                                 # think/laugh/sad/determined/contempt
gy.start_talking()               # 说话口型开（配 TTS 旁白）
gy.stop_talking()
gy.look_at_dir(30.0)             # 头部转向（度）
gy.set_ride(true)                # 骑乘姿态（配合 animal_horse 的 rider_anchor）
gy.armed = false                 # 不佩戴专属武器（默认 true）
```

一次性动作（attack/die/hit 等）播完自动回到 idle，可直接配合 Tween 做走位。

### 特效通用范式 / FX Pattern（全部 fx_*）

特效是"一次性演员"：`new() + add_child()` 即播放，`life` 秒后自动销毁，无需清理。

```gdscript
# 兵器碰撞火花：放在两刃相交点
var fx := preload("res://assets/fx_clash_spark.gd").new()
fx.position = hit_point
add_child(fx)

# 箭矢飞行：从一点射向另一点（内部自动朝向与命中迸溅）
var arrow := preload("res://assets/fx_arrow_shot.gd").new()
add_child(arrow)
arrow.shoot(Vector3(0, 1.6, -8), Vector3(3, 0.5, 4), 40.0)

# 筋斗云：ride() 延长云团寿命供角色乘坐镜头
var cloud := preload("res://assets/fx_cloud_somersault.gd").new()
add_child(cloud)
cloud.ride(3.0)
```

### 场景通用范式 / Scene Pattern

场景节点直接实例化即可；带 `@export` 开关的素材先设参数再 `add_child`。

```gdscript
var sky := preload("res://assets/scene_sky_env.gd").new()
add_child(sky)
sky.dusk = true                  # 黄昏模式（需在 add_child 前设置则重建）

var moon := preload("res://assets/celestial_sun_moon.gd").new()
moon.mode = "moon"               # "sun" / "moon"
moon.position = Vector3(-30, 45, -60)
add_child(moon)
```

### 多用途素材 API / Multi-purpose Asset API

| 素材 / Asset | API |
| --- | --- |
| animal_horse | `play_gait("walk"/"gallop")`、`rider_anchor`（马背骑手挂点）、`fur_color`、`red_hare`（赤兔变种） |
| animal_ox | `play_gait("walk"/"idle")` |
| vehicle_chariot | `speed`、`march(s)`、`halt()`（行进时车轮滚转+颠簸） |
| army_formation | `rows/cols/faction(0蜀/1魏/2吴)/spacing/marching/speed`、`march(on)`、`charge()`（军阵行军与冲锋） |
| soldier_shu/wei/wu | 同角色 API；`armed` 控制持械 |
| wp_bow_arrow | `drawn`（张弓姿态） |
| wp_jingu_bang | `stretch`（棒长缩放） |
| wp_banana_fan | `giant`（丈二巨扇形态） |
| wp_golden_bells | `ring`（摇铃动画） |
| fx_arrow_shot | `shoot(from, to, speed)` |
| fx_cloud_somersault | `ride(dur)` |
| fx_fire_spell | `radius`（火墙半径，add_child 前设置） |
| fx_charge_dust | `width`（尘墙宽度） |
| fx_fire_burst | `intensity` |
| scene_sky_env | `dusk`（黄昏切换） |
| celestial_sun_moon | `mode`（"sun"/"moon"） |
| scene_palace_hall | `open_air`（露天模式） |
"""


def parse_meta(src_path: Path) -> dict | None:
    """解析 .gd 头部 @meta / Parse @meta header from a .gd source

    中文：与 build_code_assets.py 相同的解析规则——允许 extends 行在 ## 块之前。
    English: Same parsing rule as build_code_assets.py — the extends line may
             precede the ## block.
    """
    meta: dict = {}
    in_header = False
    for line in src_path.read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        if stripped.startswith("##"):
            in_header = True
            m = META_RE.match(stripped)
            if m:
                key, val = m.group(1).lower(), m.group(2).strip()
                meta[key] = val
        elif in_header and stripped and not stripped.startswith("#"):
            break
    if not meta.get("id"):
        return None
    return meta


def main() -> int:
    """生成 docs/CODE_ASSETS.md / Generate docs/CODE_ASSETS.md"""
    if not SRC_DIR.is_dir():
        print(f"素材源目录不存在 / source dir missing: {SRC_DIR}", file=sys.stderr)
        return 1

    assets: list[dict] = []
    for src in sorted(SRC_DIR.glob("*.gd")):
        meta = parse_meta(src)
        if meta and meta.get("id") != src.stem:
            print(
                f"警告 @id 与文件名不一致 / id mismatch: {src.name} -> {meta.get('id')}",
                file=sys.stderr,
            )
        if meta:
            assets.append(meta)

    # 按分类归组（未知分类归入 other）/ group by category
    by_cat: dict[str, list[dict]] = {}
    for a in assets:
        by_cat.setdefault(a.get("category", "other"), []).append(a)

    lines: list[str] = []
    lines.append("# 代码素材库总览 / Code Asset Library Reference")
    lines.append("")
    lines.append(
        f"> 中文：本文件由 `python scripts/gen_asset_docs.py` 自动生成（{date.today()}），"
        "素材扩充后重跑即可刷新。\n"
        "> English: Auto-generated by `python scripts/gen_asset_docs.py` "
        f"({date.today()}); re-run to refresh after adding assets."
    )
    lines.append("")
    lines.append(
        f"共 **{len(assets)}** 个素材（源码 `assets/code_assets/_src/*.gd`，"
        "JSON 清单 `assets/code_assets/*.json`）。"
    )
    lines.append("")

    # 目录 / TOC
    lines.append("## 目录 / Contents")
    lines.append("")
    for cat_key, cat_title, _note in CATEGORIES:
        items = by_cat.get(cat_key, [])
        if items:
            lines.append(f"- [{cat_title}](#{cat_key})（{len(items)}）")
    lines.append("- [通用调用范式 / Common Usage Patterns](#通用调用范式-common-usage-patterns)")
    lines.append("")

    # 分类表 / category tables
    for cat_key, cat_title, cat_note in CATEGORIES:
        items = by_cat.get(cat_key, [])
        if not items:
            continue
        lines.append(f"## {cat_title}")
        lines.append("")
        lines.append(f"> {cat_note}")
        lines.append("")
        lines.append("| 素材 ID | 名称 | 说明 |")
        lines.append("| --- | --- | --- |")
        for a in items:
            desc = (a.get("desc") or "").replace("|", "\\|").replace("\n", " ")
            name = (a.get("name") or "").replace("|", "\\|")
            lines.append(f"| `{a['id']}` | {name} | {desc} |")
        lines.append("")

    lines.append(API_SECTION)

    OUT_PATH.parent.mkdir(parents=True, exist_ok=True)
    OUT_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"已生成 / generated: {OUT_PATH}（{len(assets)} 个素材 / assets）")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
