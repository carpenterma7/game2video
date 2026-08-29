#!/usr/bin/env python3
"""
scripts/build_code_assets.py - 代码素材库构建脚本 / Code asset library builder

中文：扫描 assets/code_assets/_src/*.gd 源文件，解析头部 @meta 注释，
     生成 assets/code_assets/*.json 素材清单（内嵌 GDScript code 字段）。
     每个素材的元数据直接写在 .gd 头部，单一事实来源：
       ## @id    char_liubei          素材 ID（必须）
       ## @name  三国人物·刘备        显示名（必须）
       ## @category character          分类（必须）
       ## @tags  三国,刘备,蜀汉        标签（逗号分隔，可选）
       ## @desc  描述文本（可选，可多行续写）
       ## @usage 使用说明（可选）
English: Scans assets/code_assets/_src/*.gd sources, parses @meta header
         comments, and emits assets/code_assets/*.json entries (with the
         GDScript embedded in the code field). Metadata lives directly in
         the .gd header — single source of truth.

用法 / Usage:
    python scripts/build_code_assets.py           # 增量构建（默认）
    python scripts/build_code_assets.py --clean   # 先清空旧 JSON 再构建
"""

import argparse
import json
import re
import sys
from pathlib import Path

# 项目根 / project root
ROOT = Path(__file__).resolve().parents[1]
SRC_DIR = ROOT / "assets" / "code_assets" / "_src"
OUT_DIR = ROOT / "assets" / "code_assets"

# 头部元数据行模式 / header meta line pattern
META_RE = re.compile(r"^##\s*@(\w+)\s+(.*)$")


def parse_meta(src_path: Path) -> dict | None:
    """解析 .gd 头部 @meta 注释 / Parse @meta comments from .gd header

    中文：读取文件头部的 ## 注释块——允许块前有代码行（如 extends 行）；
         从首个 ## 行开始、到第一个非 ## 代码行为止；@id 缺失则返回 None（跳过）。
    English: Reads the leading ## comment block — code lines before the block
             (e.g. the extends line) are allowed; the block starts at the first
             ## line and ends at the first non-comment code line. Returns None
             (skip) when @id is missing.
    """
    meta: dict = {"tags": [], "desc": "", "usage": ""}
    desc_lines: list[str] = []
    in_header = False   # 尚未进入 ## 块 / not yet inside the ## block
    for line in src_path.read_text(encoding="utf-8").splitlines():
        stripped = line.strip()
        if stripped.startswith("##"):
            in_header = True   # 进入头注释块 / entering the header block
            m = META_RE.match(stripped)
            if m:
                key, val = m.group(1).lower(), m.group(2).strip()
                if key == "tags":
                    meta["tags"] = [t.strip() for t in val.split(",") if t.strip()]
                else:
                    meta[key] = val
            elif not stripped.startswith("## @"):
                # 普通 ## 注释行追加到 desc（头几行）/ plain comment → desc
                text = stripped.lstrip("# ").strip()
                if text and "desc" not in meta:
                    desc_lines.append(text)
        elif in_header and stripped and not stripped.startswith("#"):
            # 已进入 ## 块后遇到首个代码行 → 块结束 / first code line ends the block
            break
    if desc_lines and not meta.get("desc"):
        meta["desc"] = " ".join(desc_lines)
    if not meta.get("id") or not meta.get("name") or not meta.get("category"):
        return None
    return meta


def build_asset_json(src_path: Path) -> dict:
    """生成单个素材 JSON 结构 / Build one asset JSON structure"""
    meta = parse_meta(src_path)
    if meta is None:
        raise ValueError(
            f"缺少 @id/@name/@category 头注释 / missing @id/@name/@category: {src_path}"
        )
    code = src_path.read_text(encoding="utf-8")
    tags = list(dict.fromkeys(meta["tags"] + [meta["category"]]))
    return {
        "id": meta["id"],
        "name": meta["name"],
        "type": "code",
        "code_type": "gdscript_procedural",
        "format": "gdscript",
        "category": meta["category"],
        "tags": tags,
        "description": meta.get("desc", ""),
        "params": {},
        "usage": meta.get("usage", ""),
        "code": code,
        "source": "builtin",
    }


def main() -> int:
    """构建入口 / Build entry"""
    parser = argparse.ArgumentParser(description="构建代码素材 JSON / Build code asset JSONs")
    parser.add_argument("--clean", action="store_true", help="清空旧 JSON 再构建 / wipe old JSONs first")
    args = parser.parse_args()

    if not SRC_DIR.is_dir():
        print(f"素材源目录不存在 / source dir missing: {SRC_DIR}", file=sys.stderr)
        return 1

    if args.clean:
        for old in OUT_DIR.glob("*.json"):
            old.unlink()
        print(f"已清空旧 JSON / cleaned old JSONs in {OUT_DIR}")

    OUT_DIR.mkdir(parents=True, exist_ok=True)
    ok, fail = 0, 0
    for src in sorted(SRC_DIR.glob("*.gd")):
        try:
            entry = build_asset_json(src)
        except ValueError as e:
            print(f"跳过 / skipped: {e}", file=sys.stderr)
            fail += 1
            continue
        out = OUT_DIR / f"{entry['id']}.json"
        out.write_text(
            json.dumps(entry, ensure_ascii=False, indent=2),
            encoding="utf-8",
        )
        ok += 1
        print(f"构建 / built: {entry['id']}.json ({entry['category']})")
    print(f"完成 / done: {ok} built, {fail} skipped")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
