#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
scripts/download_bgm.py - BGM 背景音乐下载器 / BGM Downloader

中文：
    从 bgm_sources.json 清单下载 CC0 / CC-BY 背景音乐到 assets/bgm/。
    全部素材均可打包入开源项目（AGPL-3.0）分发：
      - SoundHelix (CC-BY 4.0)：直链稳定，脚本可下载
      - Incompetech / Kevin MacLeod (CC-BY 4.0)：直链稳定，脚本可下载
      - homebrew_vgm (CC0)：在 asset_sources.json 中（GitHub zip）
    所有 CC-BY 资产自动写入 ATTRIBUTIONS.md 署名清单。

English:
    Downloads CC0 / CC-BY background music from bgm_sources.json into assets/bgm/.
    All assets are safe to bundle in an open-source (AGPL-3.0) project:
      - SoundHelix (CC-BY 4.0): stable direct links, scriptable
      - Incompetech / Kevin MacLeod (CC-BY 4.0): stable direct links, scriptable
      - homebrew_vgm (CC0): in asset_sources.json (GitHub zip)
    All CC-BY assets are auto-added to ATTRIBUTIONS.md.

用法 / Usage:
    python scripts/download_bgm.py                    # 下载全部 BGM
    python scripts/download_bgm.py --source soundhelix
    python scripts/download_bgm.py --source incompetech
    python scripts/download_bgm.py --category cinematic
    python scripts/download_bgm.py --category vlog
    python scripts/download_bgm.py --dry-run          # 预览不实际下载
    python scripts/download_bgm.py --sync-manifest    # 仅重建 manifest

产出 / Output:
    assets/bgm/
    ├── bgm_sources.json         # 源清单（已入库）
    ├── bgm_manifest.json        # 由下载结果重建
    ├── soundhelix_song_1.mp3
    ├── incompetech_*.mp3
    └── ...
"""

from __future__ import annotations

import argparse
import json
import logging
import os
import sys
import urllib.error
import urllib.request
from datetime import datetime
from pathlib import Path

# 项目根 / Project root
PROJECT_ROOT = Path(__file__).resolve().parent.parent
_env_assets = os.environ.get("G2V_ASSETS_DIR")
ASSETS_DIR = Path(_env_assets) if _env_assets else PROJECT_ROOT / "assets"
BGM_DIR = ASSETS_DIR / "bgm"
SOURCES_PATH = BGM_DIR / "bgm_sources.json"
MANIFEST_PATH = BGM_DIR / "bgm_manifest.json"
ATTRIBUTIONS_PATH = ASSETS_DIR / "ATTRIBUTIONS.md"

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
logger = logging.getLogger("download_bgm")

# User-Agent / 避免被部分 CDN 拒绝
HEADERS = {"User-Agent": "game2video-bgm-downloader/1.0 (CC0/CC-BY fetch)"}


# ============================================================================
# HTTP 下载辅助 / HTTP Download Helpers
# ============================================================================

def _http_get(url: str, dest: Path, timeout: int = 180) -> bool:
    """下载单个文件到 dest，返回是否成功 / Download file to dest, returns success"""
    try:
        req = urllib.request.Request(url, headers=HEADERS)
        with urllib.request.urlopen(req, timeout=timeout) as resp:
            if resp.status != 200:
                logger.warning(f"HTTP {resp.status}: {url}")
                return False
            # 进度式下载，与 download_runner 进度正则兼容
            total = int(resp.headers.get("Content-Length", 0))
            downloaded = 0
            chunk_size = 64 * 1024
            dest.parent.mkdir(parents=True, exist_ok=True)
            with open(dest, "wb") as f:
                while True:
                    chunk = resp.read(chunk_size)
                    if not chunk:
                        break
                    f.write(chunk)
                    downloaded += len(chunk)
                    if total > 0:
                        pct = downloaded * 100 // total
                        sys.stdout.write(
                            f"\r  {downloaded // 1024}KB / {total // 1024}KB ({pct}%)"
                        )
                        sys.stdout.flush()
            sys.stdout.write("\n")
        return True
    except (urllib.error.URLError, OSError, TimeoutError) as e:
        logger.warning(f"下载失败 / download failed: {url} → {e}")
        return False


def _load_sources() -> dict:
    """加载 bgm_sources.json 清单 / Load bgm_sources.json catalog"""
    if not SOURCES_PATH.exists():
        logger.error(f"源清单不存在 / Sources file not found: {SOURCES_PATH}")
        sys.exit(1)
    with open(SOURCES_PATH, encoding="utf-8") as f:
        return json.load(f)


# ============================================================================
# BGM 下载主流程 / BGM Download Main Flow
# ============================================================================

def download_bgm(
    source_filter: str | None = None,
    category_filter: str | None = None,
    dry_run: bool = False,
) -> list[dict]:
    """按过滤条件下载 BGM / Download BGM by filter

    Args:
        source_filter: 仅下载指定源（soundhelix/incompetech/...）/ Source filter
        category_filter: 仅下载指定风格（vlog/cinematic/chinese/...）/ Category filter
        dry_run: 预览不实际下载 / Preview without downloading

    Returns:
        已下载条目列表 / List of downloaded entries
    """
    catalog = _load_sources()
    sources = catalog.get("sources", [])
    logger.info(f"=== BGM 下载 / BGM Download ===")
    logger.info(f"  清单总计 / Catalog total: {len(sources)} 项 / items")
    logger.info(f"  过滤 / Filters: source={source_filter or 'all'}, category={category_filter or 'all'}")

    BGM_DIR.mkdir(parents=True, exist_ok=True)
    entries: list[dict] = []
    success_count = 0
    fail_count = 0

    for item in sources:
        # 过滤 / Filter
        if source_filter and item.get("source") != source_filter:
            continue
        if category_filter and item.get("category") != category_filter:
            continue

        item_id = item["id"]
        name = item.get("name", item_id)
        url = item.get("url", "")
        if not url:
            logger.warning(f"  ✗ {item_id}: 无 URL / no URL，跳过 / skip")
            continue

        # 下载类型仅支持 direct（零素材架构下无其他资产下载器）
        # Download type must be direct (no other asset downloaders under zero-material)
        if item.get("download_type") not in (None, "direct"):
            logger.info(f"  ⊘ {item_id}: 非直链类型 ({item.get('download_type')})，跳过 / non-direct type, skip")
            continue

        # 输出文件名 / Output filename
        ext = ".mp3"
        if "." in url.split("/")[-1]:
            ext = "." + url.split("/")[-1].rsplit(".", 1)[1].lower()
            if ext not in (".mp3", ".ogg", ".wav", ".m4a"):
                ext = ".mp3"
        dest = BGM_DIR / f"{item_id}{ext}"

        # 已存在则跳过 / Skip if exists
        if dest.exists():
            logger.info(f"  ✓ 已存在 / exists: {dest.name}")
            entries.append(_build_entry(item, dest))
            success_count += 1
            continue

        if dry_run:
            logger.info(f"  [dry-run] 将下载 / would download: {item_id} ({name})")
            entries.append(_build_entry(item, dest))
            success_count += 1
            continue

        # 实际下载 / Actual download
        logger.info(f"  ↓ {item_id} ({name}) ...")
        if _http_get(url, dest):
            entries.append(_build_entry(item, dest))
            success_count += 1
        else:
            logger.warning(f"  ✗ {item_id} 下载失败 / download failed")
            fail_count += 1

    logger.info(f"  BGM 下载完成 / BGM done: {success_count} 成功 / success, {fail_count} 失败 / failed")
    return entries


def _build_entry(item: dict, dest: Path) -> dict:
    """构造 manifest 条目 / Build manifest entry"""
    return {
        "id": item["id"],
        "name": item.get("name", item["id"]),
        "filename": dest.name,
        "format": dest.suffix.lstrip("."),
        "source": item.get("source", "unknown"),
        "category": item.get("category", ""),
        "license": item.get("license", ""),
        "description": item.get("description", ""),
        "duration_sec": item.get("duration_sec", 0),
        "attribution": item.get("attribution"),
    }


# ============================================================================
# Manifest 重建 / Manifest Rebuild
# ============================================================================

def sync_manifest(downloaded: list[dict] | None = None) -> int:
    """根据实际文件重建 bgm_manifest.json / Rebuild bgm_manifest.json from actual files

    Args:
        downloaded: 下载过程产生的条目（含更丰富元数据）/ Entries from download

    Returns:
        条目数 / Entry count
    """
    BGM_DIR.mkdir(parents=True, exist_ok=True)
    catalog = _load_sources() if SOURCES_PATH.exists() else {"sources": []}
    catalog_by_id = {s["id"]: s for s in catalog.get("sources", [])}

    # 扫描已有音频文件 / Scan existing audio files
    entries: list[dict] = []
    for f in sorted(BGM_DIR.iterdir()):
        if not f.is_file():
            continue
        ext = f.suffix.lower().lstrip(".")
        if ext not in ("mp3", "ogg", "wav", "m4a"):
            continue
        # 从文件名提取 id（去掉扩展名）/ Extract id from filename
        item_id = f.stem
        item = catalog_by_id.get(item_id, {})
        if item:
            entries.append(_build_entry(item, f))
        else:
            # 清单外文件（可能是用户自定义）/ File not in catalog (maybe user-added)
            entries.append({
                "id": f"local_{item_id}",
                "name": item_id.replace("_", " ").title(),
                "filename": f.name,
                "format": ext,
                "source": "local",
                "category": "",
                "license": "",
                "description": "本地音乐 / Local music",
                "duration_sec": 0,
            })

    # 用 downloaded 的元数据补充 / Enrich with downloaded metadata
    if downloaded:
        dl_by_id = {e["id"]: e for e in downloaded}
        for e in entries:
            if e["id"] in dl_by_id:
                e.update(dl_by_id[e["id"]])

    manifest = {
        "_comment": (
            "game2video BGM 清单 / BGM Manifest - "
            "由 scripts/download_bgm.py 自动生成。/ Auto-generated by download_bgm.py. "
            "全部 BGM 为 CC0 或 CC-BY 协议，可打包入开源项目分发。/ "
            "All tracks are CC0 or CC-BY, safe for open-source distribution."
        ),
        "updated": datetime.now().isoformat(),
        "items": entries,
    }
    MANIFEST_PATH.write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    logger.info(
        f"bgm_manifest.json 已同步 / synced: {len(entries)} 首 / tracks "
        f"→ {MANIFEST_PATH.relative_to(PROJECT_ROOT)}"
    )
    return len(entries)


# ============================================================================
# ATTRIBUTIONS.md 生成 / ATTRIBUTIONS.md Generation
# ============================================================================

def write_attributions() -> None:
    """根据下载结果生成/更新 ATTRIBUTIONS.md（仅 CC-BY 署名）/ Write ATTRIBUTIONS.md for CC-BY assets

    中文：CC0 资产无需署名；CC-BY 资产必须在项目根目录或 NOTICE 文件中署名。
    English: CC0 needs no attribution; CC-BY must be credited in project root or NOTICE file.
    """
    catalog = _load_sources() if SOURCES_PATH.exists() else {"sources": []}
    # 仅含 CC-BY 的 BGM 条目 / Only CC-BY BGM entries
    ccby_bgm = [s for s in catalog.get("sources", [])
                if "CC-BY" in s.get("license", "") and s.get("download_type") == "direct"]

    if not ccby_bgm:
        return

    lines = [
        "# ATTRIBUTIONS / 署名清单",
        "",
        "本项目使用以下 CC-BY 许可的素材，按许可要求署名。/ "
        "This project uses the following CC-BY licensed assets, credited per license terms.",
        "",
        "## 背景音乐 / Background Music",
        "",
    ]
    for item in ccby_bgm:
        lines.append(f"- **{item['name']}** by {item.get('author', '?')}")
        if item.get("homepage"):
            lines.append(f"  - 来源 / Source: {item['homepage']}")
        if item.get("attribution"):
            lines.append(f"  - 署名 / Credit: {item['attribution']}")
        lines.append(f"  - 许可 / License: {item.get('license', 'CC-BY 4.0')}")
        lines.append("")

    # 如果已有 ATTRIBUTIONS.md，更新 BGM 段落；否则创建
    # If exists, update BGM section; else create
    if ATTRIBUTIONS_PATH.exists():
        text = ATTRIBUTIONS_PATH.read_text(encoding="utf-8")
        # 简化：在末尾替换/追加 BGM 段落
        # Simple: append or replace BGM section at end
        marker_start = "## 背景音乐"
        marker_end = "## 背景音乐 END"
        if marker_start in text and marker_end in text:
            pre = text.split(marker_start)[0]
            post = text.split(marker_end)[1]
            new_section = "\n".join(lines[2:-1]) + "\n" + marker_end
            text = pre + new_section + post
        else:
            text = text.rstrip() + "\n\n" + "\n".join(lines[1:]) + "\n"
        ATTRIBUTIONS_PATH.write_text(text, encoding="utf-8")
    else:
        ATTRIBUTIONS_PATH.write_text("\n".join(lines) + "\n", encoding="utf-8")

    logger.info(
        f"ATTRIBUTIONS.md 已更新（CC-BY BGM {len(ccby_bgm)} 条）/ "
        f"updated with {len(ccby_bgm)} CC-BY BGM tracks"
    )


# ============================================================================
# 主入口 / Main Entry
# ============================================================================

def main() -> int:
    parser = argparse.ArgumentParser(
        description="BGM 下载器 / BGM Downloader (CC0 / CC-BY)",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=(
            "示例 / Examples:\n"
            "  python scripts/download_bgm.py                          # 下载全部\n"
            "  python scripts/download_bgm.py --source soundhelix       # 仅 SoundHelix\n"
            "  python scripts/download_bgm.py --category cinematic      # 仅史诗电影风\n"
            "  python scripts/download_bgm.py --category vlog           # 仅短视频流行风\n"
            "  python scripts/download_bgm.py --dry-run                 # 预览\n"
            "  python scripts/download_bgm.py --sync-manifest           # 仅重建 manifest\n"
            "\n风格类别 / Categories: vlog, cinematic, chinese, ambient, electronic, acoustic, corporate, retro\n"
        ),
    )
    parser.add_argument("--source",
                        choices=["soundhelix", "incompetech", "all"],
                        default="all",
                        help="按来源过滤 / Filter by source")
    parser.add_argument("--category",
                        choices=["vlog", "cinematic", "chinese", "ambient",
                                 "electronic", "acoustic", "corporate", "retro", "all"],
                        default="all",
                        help="按风格过滤 / Filter by category")
    parser.add_argument("--sync-manifest", action="store_true",
                        help="仅根据已有文件重建 manifest / Only rebuild manifest")
    parser.add_argument("--dry-run", action="store_true",
                        help="预览不实际下载 / Preview without downloading")
    args = parser.parse_args()

    BGM_DIR.mkdir(parents=True, exist_ok=True)

    # 仅同步 manifest / Sync manifest only
    if args.sync_manifest:
        count = sync_manifest()
        write_attributions()
        print(f"\n✓ bgm_manifest.json 已重建 / rebuilt: {count} 首 / tracks")
        return 0

    source_filter = None if args.source == "all" else args.source
    cat_filter = None if args.category == "all" else args.category

    entries = download_bgm(
        source_filter=source_filter,
        category_filter=cat_filter,
        dry_run=args.dry_run,
    )

    if not args.dry_run:
        sync_manifest(entries)
        write_attributions()

    # 统计 / Summary
    print(f"\n{'='*60}")
    print(f"完成 / Done: {len(entries)} 首 BGM")
    if not args.dry_run:
        total_size = sum(f.stat().st_size for f in BGM_DIR.iterdir() if f.is_file() and f.suffix.lower() in (".mp3", ".ogg", ".wav", ".m4a"))
        print(f"bgm/ 总体积 / total size: {total_size / 1024 / 1024:.1f} MB")
        # 按风格统计 / Count by category
        cat_counts: dict[str, int] = {}
        for e in entries:
            c = e.get("category", "unknown")
            cat_counts[c] = cat_counts.get(c, 0) + 1
        print("按风格统计 / by category:")
        for c, n in sorted(cat_counts.items(), key=lambda x: -x[1]):
            print(f"  {c}: {n}")
    print(f"manifest: {MANIFEST_PATH.relative_to(PROJECT_ROOT)}")
    print(f"{'='*60}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
