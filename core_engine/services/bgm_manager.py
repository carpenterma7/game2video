"""
core_engine.services.bgm_manager - BGM 背景音乐管理器 / BGM Manager

中文：管理内置和自定义 BGM 背景音乐文件。支持列表、导入、删除、获取路径。
     内置 BGM 存放在 assets/bgm/，自定义 BGM 存放在可写目录。
     使用 manifest JSON 文件记录 BGM 元数据（名称、时长、分类等）。
English: Manages built-in and custom BGM files. Supports list, import, delete, get path.
         Built-in BGM in assets/bgm/, custom BGM in writable dir.
         Uses a manifest JSON to track BGM metadata (name, duration, category, etc.).
"""

import json
import logging
import shutil
from pathlib import Path
from typing import Any

from ..core.paths import get_builtin_bgm_dir, get_custom_bgm_dir

logger = logging.getLogger(__name__)

# 支持的音频格式 / Supported audio formats
SUPPORTED_AUDIO_FORMATS = {".mp3", ".wav", ".ogg", ".m4a", ".aac", ".flac", ".opus"}

# 内置 BGM manifest 文件名 / Built-in BGM manifest filename
BUILTIN_MANIFEST = "bgm_manifest.json"

# 自定义 BGM manifest 文件名 / Custom BGM manifest filename
CUSTOM_MANIFEST = "custom_bgm_manifest.json"


class BgmManager:
    """BGM 背景音乐管理器 / BGM Manager

    中文：管理内置和自定义 BGM 文件，提供统一的列表/导入/删除/获取接口。
         内置 BGM 不可删除，自定义 BGM 可导入和删除。
    English: Manages built-in and custom BGM files with unified list/import/delete/get API.
             Built-in BGM cannot be deleted; custom BGM can be imported and deleted.

    Usage:
        mgr = get_bgm_manager()
        bgm_list = mgr.list_bgm()
        path = mgr.get_bgm_path("bgm_001")
        entry = mgr.add_custom_bgm("/path/to/music.mp3", name="My BGM")
    """

    def __init__(self) -> None:
        """初始化 / Initialize"""
        self._builtin_cache: list[dict[str, Any]] | None = None
        self._custom_cache: list[dict[str, Any]] | None = None

    # ===== 内置 BGM / Built-in BGM =====

    def _load_builtin_manifest(self) -> list[dict[str, Any]]:
        """加载内置 BGM manifest / Load built-in BGM manifest

        中文：从 assets/bgm/bgm_manifest.json 加载内置 BGM 列表。
             若 manifest 不存在，扫描目录中的音频文件并生成 manifest。
        English: Load built-in BGM from assets/bgm/bgm_manifest.json.
                 If manifest missing, scan directory for audio files and generate manifest.
        """
        if self._builtin_cache is not None:
            return self._builtin_cache

        bgm_dir = get_builtin_bgm_dir()
        manifest_path = bgm_dir / BUILTIN_MANIFEST

        if manifest_path.exists():
            try:
                data = json.loads(manifest_path.read_text(encoding="utf-8"))
                bgm_list = data.get("items", []) if isinstance(data, dict) else data
                # 验证文件是否存在 / Validate file existence
                valid = []
                for item in bgm_list:
                    file_path = bgm_dir / item.get("filename", "")
                    if file_path.exists():
                        item["source"] = "builtin"
                        item["path"] = str(file_path)
                        valid.append(item)
                self._builtin_cache = valid
                return valid
            except (json.JSONDecodeError, OSError) as e:
                logger.warning(f"加载内置 BGM manifest 失败 / Failed to load builtin BGM manifest: {e}")

        # Manifest 不存在，扫描目录 / Manifest missing, scan directory
        self._builtin_cache = self._scan_builtin_dir(bgm_dir)
        return self._builtin_cache

    def _scan_builtin_dir(self, bgm_dir: Path) -> list[dict[str, Any]]:
        """扫描内置 BGM 目录，自动生成 manifest / Scan built-in BGM dir, auto-generate manifest

        中文：扫描目录中的音频文件，为每个文件创建 BGM 条目。
             尝试生成 manifest 文件以便后续快速加载。
        English: Scans directory for audio files, creates BGM entry for each.
                 Attempts to generate manifest file for faster subsequent loading.
        """
        items: list[dict[str, Any]] = []
        if not bgm_dir.exists():
            return items

        for f in sorted(bgm_dir.iterdir()):
            if f.is_file() and f.suffix.lower() in SUPPORTED_AUDIO_FORMATS:
                entry = {
                    "id": f"builtin_{f.stem.lower()[:40]}",
                    "name": f.stem,
                    "filename": f.name,
                    "format": f.suffix.lstrip("."),
                    "source": "builtin",
                    "path": str(f),
                    "category": self._guess_category(f.stem),
                    "description": f"内置 BGM / Built-in BGM: {f.stem}",
                }
                items.append(entry)

        # 尝试写入 manifest / Try to write manifest
        try:
            manifest_path = bgm_dir / BUILTIN_MANIFEST
            manifest_path.write_text(
                json.dumps({"items": items}, ensure_ascii=False, indent=2),
                encoding="utf-8",
            )
            logger.info(f"内置 BGM manifest 已生成 / Builtin BGM manifest generated: {len(items)} items")
        except OSError as e:
            logger.warning(f"无法写入内置 BGM manifest / Cannot write builtin BGM manifest: {e}")

        return items

    def _guess_category(self, name: str) -> str:
        """根据文件名猜测 BGM 分类 / Guess BGM category from filename

        中文：根据文件名关键词推断分类（calm/upbeat/inspiring/emotional/cinematic/technology）。
        English: Infer category from filename keywords.
        """
        name_lower = name.lower()
        if any(k in name_lower for k in ("calm", "peaceful", "relax", "ambient", "soft")):
            return "calm"
        if any(k in name_lower for k in ("upbeat", "energetic", "fast", "dance")):
            return "upbeat"
        if any(k in name_lower for k in ("inspire", "inspiring", "motiv", "corporate")):
            return "inspiring"
        if any(k in name_lower for k in ("cinematic", "dramatic", "epic", "orchestra")):
            return "cinematic"
        if any(k in name_lower for k in ("emotion", "sad", "piano", "romantic")):
            return "emotional"
        if any(k in name_lower for k in ("tech", "electronic", "synth", "future", "digital")):
            return "technology"
        return "general"

    # ===== 自定义 BGM / Custom BGM =====

    def _load_custom_manifest(self) -> list[dict[str, Any]]:
        """加载自定义 BGM manifest / Load custom BGM manifest

        中文：从自定义 BGM 目录加载 custom_bgm_manifest.json。
             若 manifest 不存在，扫描目录中的音频文件。
        English: Load custom_bgm_manifest.json from custom BGM directory.
                 If missing, scan directory for audio files.
        """
        if self._custom_cache is not None:
            return self._custom_cache

        custom_dir = get_custom_bgm_dir()
        manifest_path = custom_dir / CUSTOM_MANIFEST

        if manifest_path.exists():
            try:
                data = json.loads(manifest_path.read_text(encoding="utf-8"))
                bgm_list = data.get("items", []) if isinstance(data, dict) else data
                # 验证文件是否存在 / Validate file existence
                valid = []
                for item in bgm_list:
                    file_path = custom_dir / item.get("filename", "")
                    if file_path.exists():
                        item["source"] = "custom"
                        item["path"] = str(file_path)
                        valid.append(item)
                self._custom_cache = valid
                return valid
            except (json.JSONDecodeError, OSError) as e:
                logger.warning(f"加载自定义 BGM manifest 失败 / Failed to load custom BGM manifest: {e}")

        # Manifest 不存在，扫描目录 / Scan directory
        self._custom_cache = self._scan_custom_dir(custom_dir)
        return self._custom_cache

    def _scan_custom_dir(self, custom_dir: Path) -> list[dict[str, Any]]:
        """扫描自定义 BGM 目录 / Scan custom BGM directory"""
        items: list[dict[str, Any]] = []
        if not custom_dir.exists():
            return items

        for f in sorted(custom_dir.iterdir()):
            if f.is_file() and f.suffix.lower() in SUPPORTED_AUDIO_FORMATS:
                entry = {
                    "id": f"custom_{f.stem.lower()[:40]}",
                    "name": f.stem,
                    "filename": f.name,
                    "format": f.suffix.lstrip("."),
                    "source": "custom",
                    "path": str(f),
                    "category": self._guess_category(f.stem),
                    "description": f"自定义 BGM / Custom BGM: {f.stem}",
                }
                items.append(entry)

        # 写入 manifest / Write manifest
        try:
            manifest_path = custom_dir / CUSTOM_MANIFEST
            manifest_path.write_text(
                json.dumps({"items": items}, ensure_ascii=False, indent=2),
                encoding="utf-8",
            )
        except OSError as e:
            logger.warning(f"无法写入自定义 BGM manifest / Cannot write custom BGM manifest: {e}")

        return items

    def _save_custom_manifest(self) -> None:
        """保存自定义 BGM manifest / Save custom BGM manifest"""
        custom_dir = get_custom_bgm_dir()
        manifest_path = custom_dir / CUSTOM_MANIFEST
        try:
            manifest_path.write_text(
                json.dumps({"items": self._custom_cache or []}, ensure_ascii=False, indent=2),
                encoding="utf-8",
            )
        except OSError as e:
            logger.warning(f"保存自定义 BGM manifest 失败 / Failed to save custom BGM manifest: {e}")

    # ===== 公共接口 / Public API =====

    def list_bgm(
        self,
        source: str = "all",
        category: str | None = None,
    ) -> list[dict[str, Any]]:
        """列出 BGM / List BGM

        中文：返回 BGM 列表，可按来源和分类筛选。
        English: Returns BGM list, filterable by source and category.

        Args:
            source: "all" | "builtin" | "custom" / Source filter
            category: 分类过滤（calm/upbeat/inspiring/emotional/technology/general）/ Category filter

        Returns:
            BGM 条目列表 / BGM entry list
        """
        items: list[dict[str, Any]] = []
        if source in ("all", "builtin"):
            items.extend(self._load_builtin_manifest())
        if source in ("all", "custom"):
            items.extend(self._load_custom_manifest())

        if category and category != "all":
            items = [i for i in items if i.get("category") == category]

        return items

    def get_bgm_path(self, bgm_id: str) -> str | None:
        """获取 BGM 文件路径 / Get BGM file path by ID

        Args:
            bgm_id: BGM ID / BGM ID

        Returns:
            文件路径，不存在则 None / File path, None if not found
        """
        for item in self.list_bgm():
            if item.get("id") == bgm_id:
                path = item.get("path", "")
                if path and Path(path).exists():
                    return path
        return None

    def get_bgm_by_id(self, bgm_id: str) -> dict[str, Any] | None:
        """获取 BGM 详情 / Get BGM by ID

        Args:
            bgm_id: BGM ID / BGM ID

        Returns:
            BGM 条目，不存在则 None / BGM entry, None if not found
        """
        for item in self.list_bgm():
            if item.get("id") == bgm_id:
                return item
        return None

    def add_custom_bgm(
        self,
        source_path: str | Path,
        name: str | None = None,
        category: str = "general",
        description: str = "",
    ) -> dict[str, Any]:
        """导入自定义 BGM / Import custom BGM

        中文：将外部音频文件复制到自定义 BGM 目录，生成 manifest 条目。
        English: Copies external audio file to custom BGM directory, generates manifest entry.

        Args:
            source_path: 源文件路径 / Source file path
            name: 显示名称，None 则用文件名 / Display name, None for filename
            category: 分类 / Category
            description: 描述 / Description

        Returns:
            新建的 BGM 条目 / Newly created BGM entry

        Raises:
            FileNotFoundError: 源文件不存在 / Source file not found
            ValueError: 不支持的格式或文件在 BGM 目录内 / Unsupported format or file inside BGM dir
        """
        src = Path(source_path).resolve()
        if not src.is_file():
            raise FileNotFoundError(f"源文件不存在 / Source file not found: {src}")

        if src.suffix.lower() not in SUPPORTED_AUDIO_FORMATS:
            raise ValueError(
                f"不支持的音频格式 / Unsupported audio format: {src.suffix}. "
                f"支持 / Supported: {', '.join(sorted(SUPPORTED_AUDIO_FORMATS))}"
            )

        # 安全校验：防止源路径在 BGM 目录内 / Prevent self-reference
        custom_dir = get_custom_bgm_dir().resolve()
        builtin_dir = get_builtin_bgm_dir().resolve()
        if str(src).startswith(str(custom_dir)) or str(src).startswith(str(builtin_dir)):
            raise ValueError(
                f"源文件已在 BGM 目录内 / Source already in BGM dir: {src}"
            )

        # 目标路径（避免文件重名）/ Destination path (avoid collision)
        custom_dir = get_custom_bgm_dir()
        dest_name = src.name
        dest = custom_dir / dest_name
        if dest.exists():
            stem, suffix = dest_name.rsplit(".", 1) if "." in dest_name else (dest_name, "")
            counter = 1
            while dest.exists():
                dest_name = f"{stem}_{counter}.{suffix}" if suffix else f"{stem}_{counter}"
                dest = custom_dir / dest_name
                counter += 1

        # 复制文件 / Copy file
        shutil.copy2(src, dest)

        # 生成条目 / Generate entry
        display_name = name or src.stem
        bgm_id = f"custom_{dest.stem.lower()[:40]}"
        # 确保 ID 唯一 / Ensure unique ID
        existing_ids = {i["id"] for i in self._load_custom_manifest()}
        original_id = bgm_id
        counter = 1
        while bgm_id in existing_ids:
            bgm_id = f"{original_id}_{counter}"
            counter += 1

        entry: dict[str, Any] = {
            "id": bgm_id,
            "name": display_name,
            "filename": dest.name,
            "format": dest.suffix.lstrip("."),
            "source": "custom",
            "path": str(dest),
            "category": category,
            "description": description or f"自定义 BGM / Custom BGM: {display_name}",
        }

        # 更新缓存和 manifest / Update cache and manifest
        if self._custom_cache is None:
            self._custom_cache = self._load_custom_manifest()
        self._custom_cache.append(entry)
        self._save_custom_manifest()

        logger.info(f"自定义 BGM 已导入 / Custom BGM imported: {bgm_id} ({dest.name})")
        return entry

    def remove_bgm(self, bgm_id: str) -> bool:
        """删除自定义 BGM / Remove custom BGM

        中文：仅自定义 BGM 可删除，内置 BGM 不可删。
        English: Only custom BGM can be deleted; built-in BGM cannot.

        Args:
            bgm_id: BGM ID / BGM ID

        Returns:
            是否删除成功 / Whether deleted

        Raises:
            ValueError: 尝试删除内置 BGM / Attempting to delete built-in BGM
        """
        bgm = self.get_bgm_by_id(bgm_id)
        if not bgm:
            raise ValueError(f"BGM 不存在 / BGM not found: {bgm_id}")

        if bgm.get("source") == "builtin":
            raise ValueError(
                f"内置 BGM 不可删除 / Cannot delete built-in BGM: {bgm_id}"
            )

        # 删除文件 / Delete file
        file_path = Path(bgm.get("path", ""))
        if file_path.exists():
            file_path.unlink()

        # 从缓存和 manifest 中移除 / Remove from cache and manifest
        if self._custom_cache is not None:
            self._custom_cache = [i for i in self._custom_cache if i.get("id") != bgm_id]
            self._save_custom_manifest()

        logger.info(f"自定义 BGM 已删除 / Custom BGM deleted: {bgm_id}")
        return True

    def get_categories(self) -> list[str]:
        """获取所有 BGM 分类 / Get all BGM categories

        中文：返回所有出现的分类列表。
        English: Returns all category names that appear in the BGM list.
        """
        cats = sorted({i.get("category", "general") for i in self.list_bgm()})
        return cats

    def refresh(self) -> None:
        """刷新缓存（重新扫描目录）/ Refresh cache (re-scan directories)

        中文：清除内存缓存，下次调用 list_bgm 时重新扫描。
        English: Clears in-memory cache; next list_bgm call re-scans.
        """
        self._builtin_cache = None
        self._custom_cache = None


# ===== 单例 / Singleton =====

_bgm_manager: BgmManager | None = None


def get_bgm_manager() -> BgmManager:
    """获取 BGM 管理器单例 / Get BGM manager singleton

    Returns:
        BgmManager 单例 / BgmManager singleton
    """
    global _bgm_manager
    if _bgm_manager is None:
        _bgm_manager = BgmManager()
    return _bgm_manager
