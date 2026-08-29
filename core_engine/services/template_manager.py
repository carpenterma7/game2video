"""
core_engine.services.template_manager - 场景模板管理 / Scene Template Manager

管理 godot-templates/ 下的场景模板，提供元数据查询与项目文件加载。
Manages scene templates under godot-templates/, providing metadata query and file loading.

中文：模板提供"骨架"（双输出代码 + 预置节点 + GdUnit4 测试），AI 只填充
     # AI_FILL: <key> 标记处，大幅降低生成复杂度。
English: Templates provide "skeleton" (dual-output code + preset nodes + GdUnit4 tests),
         AI only fills # AI_FILL: <key> markers, greatly reducing complexity.

模板结构 / Template structure:
    godot-templates/{category}/{name}/
    ├── template.json     # 元数据（id/name/fill_points/constraints）
    ├── README.md         # 给 AI 的填充指南 / AI filling guide
    ├── project.godot     # Godot 项目配置 / Godot project config
    ├── scenes/main.tscn  # 主场景 / main scene
    ├── scripts/*.gd      # 脚本（含 AI_FILL 标记）/ scripts (with AI_FILL markers)
    └── tests/test_main.gd # GdUnit4 测试 / tests
"""

import json
import logging
from pathlib import Path
from typing import Any

from ..core.paths import TEMPLATES_DIR, PROJECT_ROOT

logger = logging.getLogger(__name__)


# ============================================================================
# 默认模板目录 / Default template directory
# ============================================================================

def _default_templates_dir() -> Path:
    """获取默认模板目录 / Get default templates directory

    优先级 / Priority:
        1. 项目根 godot-templates/ / project root godot-templates/
        2. core_engine/templates/（内置回退）/ core_engine/templates/ (builtin fallback)
    """
    primary = PROJECT_ROOT / "godot-templates"
    if primary.exists() and any(primary.iterdir()):
        return primary
    return TEMPLATES_DIR


# ============================================================================
# TemplateManager / 模板管理器
# ============================================================================

class TemplateManager:
    """场景模板管理器 / Scene Template Manager

    扫描模板目录，加载每个模板的 template.json 元数据。
    Scans template directory, loads each template's template.json metadata.

    Usage:
        tm = TemplateManager()
        tm.load()
        templates = tm.list_templates()
        tpl = tm.get("education/solar_system")
        files = tm.load_project_files("education/solar_system")
    """

    # 模板包含的代码文件扩展名 / Code file extensions to load
    # 注意：.md 不在此列，README.md 等文档由 get_readme() 单独加载
    # Note: .md excluded; docs like README.md are loaded separately by get_readme()
    CODE_EXTENSIONS = {".gd", ".tscn", ".godot", ".cfg", ".tres"}
    # 非项目文件名（跳过加载，避免当作项目代码）/ Non-project filenames to skip
    SKIP_FILES = {"README.md", ".gitkeep", "template.json"}
    # 非项目文件扩展名（跳过加载）/ Non-project extensions to skip
    SKIP_EXTENSIONS = {".md", ".txt"}

    def __init__(self, templates_dir: str | Path | None = None):
        """初始化 / Initialize

        Args:
            templates_dir: 模板根目录，None 用默认 / Template root dir, None for default
        """
        self.templates_dir = Path(templates_dir) if templates_dir else _default_templates_dir()
        # template_id → 元数据 / template_id → metadata
        self._templates: dict[str, dict[str, Any]] = {}
        self._loaded = False

    def load(self) -> None:
        """加载所有模板元数据 / Load all template metadata

        扫描 templates_dir 下的 {category}/{name}/template.json。
        Scans {category}/{name}/template.json under templates_dir.
        """
        self._templates = {}

        if not self.templates_dir.exists():
            logger.info(f"模板目录不存在 / Templates dir not found: {self.templates_dir}")
            self._loaded = True
            return

        # 递归查找 template.json / Recursively find template.json
        for tpl_file in self.templates_dir.rglob("template.json"):
            try:
                with open(tpl_file, "r", encoding="utf-8") as f:
                    meta = json.load(f)
                tid = meta.get("id")
                if not tid:
                    # 用相对路径推断 ID / Infer ID from relative path
                    rel = tpl_file.parent.relative_to(self.templates_dir)
                    tid = str(rel).replace("\\", "/")
                    meta["id"] = tid
                # 记录模板目录路径 / Record template directory path
                meta["_dir"] = str(tpl_file.parent)
                self._templates[tid] = meta
            except (json.JSONDecodeError, OSError) as e:
                logger.warning(f"模板加载失败 / Template load failed {tpl_file}: {e}")

        self._loaded = True
        logger.info(f"已加载 {len(self._templates)} 个模板 / Loaded {len(self._templates)} templates")

    def _ensure_loaded(self) -> None:
        """确保已加载 / Ensure loaded"""
        if not self._loaded:
            self.load()

    def reload(self) -> None:
        """重新加载 / Reload"""
        self._loaded = False
        self.load()

    # ===== 查询 / Query =====

    def list_templates(self, category: str | None = None) -> list[dict[str, Any]]:
        """列出所有模板 / List all templates

        Args:
            category: 可选分类过滤 / Optional category filter

        Returns:
            模板元数据列表（含 id/name/category/description 等）
            Template metadata list
        """
        self._ensure_loaded()
        templates = list(self._templates.values())
        if category:
            templates = [t for t in templates if t.get("category") == category]
        return templates

    def get(self, template_id: str) -> dict[str, Any] | None:
        """获取模板元数据 / Get template metadata by ID"""
        self._ensure_loaded()
        return self._templates.get(template_id)

    def list_categories(self) -> list[str]:
        """列出所有分类 / List all categories"""
        self._ensure_loaded()
        cats = sorted({t.get("category", "other") for t in self._templates.values()})
        return cats

    def count(self) -> int:
        """模板总数 / Total template count"""
        self._ensure_loaded()
        return len(self._templates)

    # ===== 文件加载 / File Loading =====

    def load_project_files(self, template_id: str) -> dict[str, str]:
        """加载模板的所有项目文件 / Load all project files of a template

        用于模板合并：将模板文件作为基础，AI 填充 AI_FILL 标记处。
        Used for template merging: template files as base, AI fills AI_FILL markers.

        Args:
            template_id: 模板 ID / Template ID

        Returns:
            {res://路径: 文件内容} / {res://path: file content}
        """
        self._ensure_loaded()
        tpl = self._templates.get(template_id)
        if not tpl:
            return {}

        tpl_dir = Path(tpl["_dir"])
        files: dict[str, str] = {}

        # 遍历模板目录下的所有代码文件 / Walk all code files under template dir
        for path in tpl_dir.rglob("*"):
            if not path.is_file():
                continue
            # 跳过非项目文件（README.md/.gitkeep/.txt 等）/ Skip non-project files
            if path.name in self.SKIP_FILES:
                continue
            if path.suffix in self.SKIP_EXTENSIONS:
                continue
            if path.suffix not in self.CODE_EXTENSIONS:
                continue
            # 转换为 res:// 路径 / Convert to res:// path
            rel = path.relative_to(tpl_dir)
            res_path = "res://" + str(rel).replace("\\", "/")
            try:
                content = path.read_text(encoding="utf-8")
                files[res_path] = content
            except (OSError, UnicodeDecodeError) as e:
                logger.warning(f"读取模板文件失败 / Failed to read template file {path}: {e}")

        return files

    def get_readme(self, template_id: str) -> str:
        """获取模板的 README 填充指南 / Get template README (AI filling guide)

        Args:
            template_id: 模板 ID / Template ID

        Returns:
            README 内容，不存在返回空串 / README content, empty if not found
        """
        self._ensure_loaded()
        tpl = self._templates.get(template_id)
        if not tpl:
            return ""
        readme_path = Path(tpl["_dir"]) / "README.md"
        if readme_path.exists():
            return readme_path.read_text(encoding="utf-8")
        return ""

    def get_fill_points(self, template_id: str) -> list[dict[str, Any]]:
        """获取模板的填充点定义 / Get template fill points

        Args:
            template_id: 模板 ID / Template ID

        Returns:
            填充点列表 [{name, type, description}] / Fill point list
        """
        self._ensure_loaded()
        tpl = self._templates.get(template_id)
        if not tpl:
            return []
        return tpl.get("fill_points", [])


# ============================================================================
# 模块级单例 / Module-level Singleton
# ============================================================================

_tm: TemplateManager | None = None


def get_template_manager() -> TemplateManager:
    """获取全局 TemplateManager 单例 / Get global TemplateManager singleton"""
    global _tm
    if _tm is None:
        _tm = TemplateManager()
        _tm.load()
    return _tm
