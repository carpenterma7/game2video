"""
core_engine.core.paths - 路径管理模块 / Path Management Module

统一管理系统中所有文件路径，支持开发模式与打包模式。
Manages all file paths in the system, supporting both dev and packaged modes.

路径优先级 / Path priority:
    1. 环境变量 G2V_* / Environment variables G2V_*
       （打包模式由 Electron 注入 resourcesPath 下的内置二进制 /
        packaged mode: injected by Electron pointing to bundled binaries）
    2. config.json 中用户配置的路径 / User-configured paths in config.json
       （power-user 覆盖 / power-user override）
    3. 项目内置运行时 runtimes/ / Project-bundled runtimes runtimes/
       （开发模式自动发现，由 download_runtimes.py 下载 /
        dev-mode auto-discovery, downloaded by download_runtimes.py）
    4. 系统默认路径 / System default (user data directory, or system PATH for binaries)
"""

import os
import sys
from pathlib import Path

# ============================================================================
# 根目录定位 / Root Directory Detection
# ============================================================================

def _find_project_root() -> Path:
    """查找项目根目录 / Find project root directory

    开发模式：包含 pyproject.toml 的目录
    打包模式：可执行文件所在目录的上级

    Dev mode: directory containing pyproject.toml
    Packaged mode: parent of executable directory
    """
    # 开发模式：从当前文件向上查找 pyproject.toml / Dev: search upward for pyproject.toml
    current = Path(__file__).resolve()
    for parent in current.parents:
        if (parent / "pyproject.toml").exists():
            return parent

    # PyInstaller --onefile 打包模式：资源解压到 _MEIPASS 临时目录
    # PyInstaller --onefile mode: resources extracted to _MEIPASS temp dir
    if hasattr(sys, "_MEIPASS"):
        return Path(sys._MEIPASS)

    # PyInstaller --onedir 打包模式：可执行文件目录 / --onedir: executable directory
    if getattr(sys, "frozen", False):
        return Path(sys.executable).parent.parent

    # 回退：当前文件上3级 / Fallback: 3 levels up from this file
    return current.parents[3]


# 项目根目录 / Project root directory
PROJECT_ROOT = _find_project_root()

# ============================================================================
# 核心路径常量 / Core Path Constants
# ============================================================================

# 核心引擎目录 / Core engine directory
CORE_ENGINE_DIR = PROJECT_ROOT / "core_engine"

# 提示词目录 / Prompts directory
PROMPTS_DIR = CORE_ENGINE_DIR / "prompts"

# i18n 翻译文件目录 / i18n locale files directory
LOCALES_DIR = CORE_ENGINE_DIR / "locales"

# 模板目录 / Templates directory
# 模板位于项目根的 godot-templates/（源码目录，不应被 ensure_dirs 创建）
# Templates live in project root godot-templates/ (source dir, not created by ensure_dirs)
TEMPLATES_DIR = PROJECT_ROOT / "godot-templates"

# 资产目录 / Assets directory
# 中文：零素材架构下 assets/ 含 code_assets/（代码素材）与 bgm/（音乐）。
#      轻量版打包后 _MEIPASS/assets/ 只读，需通过 G2V_ASSETS_DIR 指向用户
#      数据目录（可写），供 BGM 下载与自定义代码素材写入。
# English: Under the zero-material architecture, assets/ contains code_assets/
#          (code assets) and bgm/ (music). In lite builds _MEIPASS/assets/ is
#          read-only; G2V_ASSETS_DIR points to a writable user-data dir for
#          BGM downloads and custom code assets.
_env_assets = os.environ.get("G2V_ASSETS_DIR")
ASSETS_DIR = Path(_env_assets) if _env_assets else PROJECT_ROOT / "assets"


def get_custom_assets_dir() -> Path:
    """获取自定义资产目录（可写）/ Get custom assets directory (writable)

    中文：自定义资产存放在可写目录中。打包模式下 ASSETS_DIR（_MEIPASS/assets/）
         只读，自定义资产需写入到 G2V_CUSTOM_ASSETS_DIR 指向的用户数据目录。
         开发模式下回退到 ASSETS_DIR / "custom"。
    English: Custom assets are stored in a writable directory. In packaged mode,
             ASSETS_DIR (_MEIPASS/assets/) is read-only, so custom assets go to
             G2V_CUSTOM_ASSETS_DIR (user data dir). Dev mode falls back to
             ASSETS_DIR / "custom".

    Returns:
        可写的自定义资产目录路径 / Writable custom assets directory path
    """
    env_dir = os.environ.get("G2V_CUSTOM_ASSETS_DIR")
    if env_dir:
        p = Path(env_dir)
        p.mkdir(parents=True, exist_ok=True)
        return p
    # 开发模式回退 / Dev mode fallback
    custom = ASSETS_DIR / "custom"
    custom.mkdir(parents=True, exist_ok=True)
    return custom


# 代码化素材目录 / Code-based assets directory
# 中文：所有素材均为"代码化素材"（每素材一个 JSON 文件，内含 GDScript/Shader 代码），
#      不再依赖任何外部模型/贴图文件。零素材、零版权负担。
# English: All assets are "code assets" (one JSON file per asset containing
#          GDScript/Shader code), no external model/texture files needed.
#          Zero materials, zero licensing burden.
_env_code_assets = os.environ.get("G2V_CODE_ASSETS_DIR")
CODE_ASSETS_DIR = Path(_env_code_assets) if _env_code_assets else ASSETS_DIR / "code_assets"


def get_code_assets_dir() -> Path:
    """获取内置代码化素材目录 / Get built-in code assets directory

    中文：存放随项目分发的内置代码化素材（assets/code_assets/*.json）。
    English: Stores built-in code assets bundled with the project.
    """
    return CODE_ASSETS_DIR


def get_custom_code_assets_dir() -> Path:
    """获取自定义代码化素材目录（可写）/ Get custom code assets directory (writable)

    中文：用户/LLM 新建的代码化素材写入此目录。打包模式下 ASSETS_DIR 只读，
         自定义素材写入 G2V_CUSTOM_ASSETS_DIR/code_assets/；开发模式回退到
         ASSETS_DIR/custom/code_assets/。
    English: User/LLM created code assets go here. In packaged mode ASSETS_DIR is
             read-only, so custom assets go to G2V_CUSTOM_ASSETS_DIR/code_assets/;
             dev mode falls back to ASSETS_DIR/custom/code_assets/.
    """
    env_dir = os.environ.get("G2V_CUSTOM_ASSETS_DIR")
    if env_dir:
        p = Path(env_dir) / "code_assets"
        p.mkdir(parents=True, exist_ok=True)
        return p
    custom = ASSETS_DIR / "custom" / "code_assets"
    custom.mkdir(parents=True, exist_ok=True)
    return custom


def _get_user_data_dir() -> Path:
    """获取用户数据目录 / Get user data directory

    跨平台用户数据目录 / Cross-platform user data directory:
        - macOS: ~/Library/Application Support/game2video
        - Windows: %APPDATA%\\game2video
        - Linux: ~/.local/share/game2video

    优先级 / Priority:
        1. 环境变量 G2V_DATA_DIR / Env var G2V_DATA_DIR
        2. 系统标准路径（若可写）/ System standard path (if writable)
        3. 项目根目录下的 .data/ 目录（回退，确保可写）
           Project root .data/ directory (fallback, ensures writable)

    Note:
        本函数只计算路径，不创建目录（延迟到 ensure_dirs()）。
        This function only computes the path, does NOT create the directory
        (deferred to ensure_dirs()).
    """
    # 1. 环境变量 / Environment variable
    env_data_dir = os.environ.get("G2V_DATA_DIR")
    if env_data_dir:
        return Path(env_data_dir)

    # 2. 系统标准路径 / System standard path
    if sys.platform == "darwin":
        # macOS: ~/Library/Application Support/
        base = Path.home() / "Library" / "Application Support"
    elif sys.platform == "win32":
        # Windows: %APPDATA%
        base = Path(os.environ.get("APPDATA", Path.home() / "AppData" / "Roaming"))
    else:
        # Linux: ~/.local/share/
        base = Path.home() / ".local" / "share"

    data_dir = base / "game2video"

    # 检查是否可写（已存在则测可写，不存在则测父目录可写）
    # Check writability (test dir if exists, else test parent)
    try:
        test_target = data_dir if data_dir.exists() else base
        if test_target.exists():
            # 尝试创建临时文件测试可写 / Try creating temp file to test writability
            test_file = test_target / ".g2v_write_test"
            test_file.touch()
            test_file.unlink()
        return data_dir
    except (OSError, PermissionError):
        # 3. 回退：项目根目录下的 .data/ 目录 / Fallback: project root .data/
        fallback = PROJECT_ROOT / ".data" / "game2video"
        return fallback


# 用户数据目录 / User data directory (配置、数据库、输出等)
USER_DATA_DIR = _get_user_data_dir()


# ============================================================================
# 路径获取函数 / Path Getter Functions
# ============================================================================

def get_config_path() -> Path:
    """获取配置文件路径 / Get config file path

    优先级 / Priority:
        1. 环境变量 G2V_CONFIG / Env var G2V_CONFIG
        2. 用户数据目录/config.json / User data dir/config.json
        3. 项目根目录/config.json (开发模式) / Project root/config.json (dev mode)
    """
    # 1. 环境变量 / Environment variable
    env_config = os.environ.get("G2V_CONFIG")
    if env_config:
        return Path(env_config)

    # 2. 用户数据目录 / User data directory
    user_config = USER_DATA_DIR / "config.json"
    if user_config.exists():
        return user_config

    # 3. 项目根目录（开发模式）/ Project root (dev mode)
    dev_config = PROJECT_ROOT / "config.json"
    if dev_config.exists():
        return dev_config

    # 回退：用户数据目录（即使不存在，也返回这个路径）/ Fallback
    return user_config


def get_projects_dir() -> Path:
    """获取项目存储目录 / Get projects directory

    存放 Godot 项目文件 / Stores Godot project files
    """
    # 环境变量优先 / Environment variable first
    env_dir = os.environ.get("G2V_PROJECTS_DIR")
    if env_dir:
        return Path(env_dir)

    # 从配置读取 / From config
    from .config import get_config
    config = get_config()
    if config.paths.projects_dir:
        return Path(config.paths.projects_dir)

    # 默认：用户数据目录/projects / Default: user data dir/projects
    projects_dir = USER_DATA_DIR / "projects"
    projects_dir.mkdir(parents=True, exist_ok=True)
    return projects_dir


def get_outputs_dir() -> Path:
    """获取输出目录 / Get outputs directory

    存放生成的视频、游戏包 / Stores generated videos and game packages
    """
    # 环境变量优先 / Environment variable first
    env_dir = os.environ.get("G2V_OUTPUTS_DIR")
    if env_dir:
        return Path(env_dir)

    # 从配置读取 / From config
    from .config import get_config
    config = get_config()
    if config.paths.outputs_dir:
        return Path(config.paths.outputs_dir)

    # 默认：用户数据目录/outputs / Default: user data dir/outputs
    outputs_dir = USER_DATA_DIR / "outputs"
    outputs_dir.mkdir(parents=True, exist_ok=True)
    return outputs_dir


def _bundled_runtime_path(
    subdir: str,
    name: str,
    alt_paths: list[Path] | None = None,
) -> str | None:
    """获取项目内置运行时二进制路径 / Get project-bundled runtime binary path

    中文：在 runtimes/<subdir>/ 下查找 <name>（Windows 自动加 .exe）。
         仅当文件存在时返回字符串路径，否则返回 None。
         开发模式下 PROJECT_ROOT 指向项目根，runtimes/ 由
         scripts/download_runtimes.py 下载填充；
         打包模式下 PROJECT_ROOT=_MEIPASS 不含 runtimes/，本函数返回 None
         （由调用方的环境变量层命中 Electron resourcesPath 下的内置二进制）。
         alt_paths 用于 macOS .app bundle 等 non-standard 布局：先检查这些
         候选路径，命中则直接返回（如 Godot.app/Contents/MacOS/Godot）。
    English: Looks for <name> under runtimes/<subdir>/ (auto-appends .exe on Windows).
             Returns the string path only if the file exists, else None.
             In dev mode PROJECT_ROOT is the project root and runtimes/ is populated
             by scripts/download_runtimes.py; in packaged mode PROJECT_ROOT=_MEIPASS
             has no runtimes/ so this returns None (the env-var layer then hits the
             bundled binary under Electron resourcesPath).
             alt_paths handles non-standard layouts like macOS .app bundles: these
             candidates are checked first and returned if found (e.g.
             Godot.app/Contents/MacOS/Godot).

    Args:
        subdir: runtimes 下的子目录名（如 "godot"、"ffmpeg"）/ Subdir under runtimes/
        name: 二进制文件名（不含 .exe，自动按平台补全）/ Binary name (no .exe)
        alt_paths: 优先检查的候选路径（如 macOS .app 内的可执行文件）/ Pre-check paths

    Returns:
        内置二进制的绝对路径字符串，或 None / Absolute path string, or None
    """
    # 先检查候选路径（macOS .app bundle 内的可执行文件等）
    # Check alternate paths first (e.g. executable inside macOS .app bundle)
    if alt_paths:
        for alt in alt_paths:
            if alt.is_file():
                return str(alt)

    # 检查 G2V_RUNTIMES_DIR（轻量版下载目录，用户数据目录下可写）
    # Check G2V_RUNTIMES_DIR (lite version download dir, writable under user data)
    runtimes_dir_env = os.environ.get("G2V_RUNTIMES_DIR")
    if runtimes_dir_env:
        # macOS Godot 以 .app bundle 分发 / macOS Godot ships as .app bundle
        if sys.platform == "darwin" and subdir == "godot":
            app_path = Path(runtimes_dir_env) / subdir / "Godot.app" / "Contents" / "MacOS" / "Godot"
            if app_path.is_file():
                return str(app_path)
        full_name_env = f"{name}.exe" if sys.platform == "win32" else name
        candidate_env = Path(runtimes_dir_env) / subdir / full_name_env
        if candidate_env.is_file():
            return str(candidate_env)

    # 通用查找：runtimes/<subdir>/<name>[.exe]
    # Generic lookup: runtimes/<subdir>/<name>[.exe]
    # Windows 可执行文件需 .exe 后缀 / Windows executables need .exe suffix
    full_name = f"{name}.exe" if sys.platform == "win32" else name
    candidate = PROJECT_ROOT / "runtimes" / subdir / full_name
    if candidate.is_file():
        return str(candidate)
    return None


def get_godot_bin() -> str:
    """获取 Godot 可执行文件路径 / Get Godot executable path

    优先级 / Priority:
        1. 环境变量 G2V_GODOT_BIN / Env var G2V_GODOT_BIN
           （打包模式由 Electron 注入 resourcesPath/godot/godot /
            packaged mode: injected by Electron pointing to resourcesPath/godot/godot）
        2. 配置文件 paths.godot_bin / Config file paths.godot_bin
           （power-user 覆盖，UI 不再暴露 / power-user override, not exposed in UI）
        3. 内置运行时 runtimes/godot/godot / Bundled runtime runtimes/godot/godot
           （开发模式自动发现 / dev-mode auto-discovery）
        4. 系统 PATH 中的 godot / System PATH godot
    """
    # 1. 环境变量 / Environment variable
    env_godot = os.environ.get("G2V_GODOT_BIN")
    if env_godot:
        return env_godot

    # 2. 配置文件 / Config file
    from .config import get_config
    config = get_config()
    if config.paths.godot_bin:
        return config.paths.godot_bin

    # 3. 内置运行时（开发模式）/ Bundled runtime (dev mode)
    #    macOS: Godot 以 .app bundle 分发，可执行文件位于
    #           runtimes/godot/Godot.app/Contents/MacOS/Godot
    #           （从 .app 提取裸二进制会破坏代码签名导致 SIGKILL，必须保持 bundle 完整）
    #    其他平台: runtimes/godot/godot (或 godot.exe)
    #    macOS: Godot ships as a .app bundle; the executable lives at
    #           runtimes/godot/Godot.app/Contents/MacOS/Godot
    #           (extracting a bare binary breaks code signature → SIGKILL; bundle must stay intact)
    #    Others: runtimes/godot/godot (or godot.exe)
    macos_app_paths: list[Path] = []
    if sys.platform == "darwin":
        macos_app_paths.append(
            PROJECT_ROOT / "runtimes" / "godot" / "Godot.app" / "Contents" / "MacOS" / "Godot"
        )
    bundled = _bundled_runtime_path(
        "godot", "godot", alt_paths=macos_app_paths or None
    )
    if bundled:
        return bundled

    # 4. 系统 PATH / System PATH
    # macOS 可能是 godot 或 Godot.app 里的可执行文件 / macOS may use godot or Godot.app
    return "godot"


def get_ffmpeg_bin() -> str:
    """获取 FFmpeg 可执行文件路径 / Get FFmpeg executable path

    优先级 / Priority:
        1. 环境变量 G2V_FFMPEG_BIN / Env var G2V_FFMPEG_BIN
           （打包模式由 Electron 注入 / packaged mode: injected by Electron）
        2. 配置文件 paths.ffmpeg_bin / Config file paths.ffmpeg_bin
        3. 内置运行时 runtimes/ffmpeg/ffmpeg / Bundled runtime runtimes/ffmpeg/ffmpeg
        4. 系统 PATH 中的 ffmpeg / System PATH ffmpeg

    Note:
        ffprobe 路径由 postprocess.py 的 _run_ffprobe() 经
        Path(ffmpeg).with_name("ffprobe") 推导，无需在此处理。
        ffprobe path is derived by postprocess.py via
        Path(ffmpeg).with_name("ffprobe"); not handled here.
    """
    # 1. 环境变量 / Environment variable
    env_ffmpeg = os.environ.get("G2V_FFMPEG_BIN")
    if env_ffmpeg:
        return env_ffmpeg

    # 2. 配置文件 / Config file
    from .config import get_config
    config = get_config()
    if config.paths.ffmpeg_bin:
        return config.paths.ffmpeg_bin

    # 3. 内置运行时（开发模式）/ Bundled runtime (dev mode)
    bundled = _bundled_runtime_path("ffmpeg", "ffmpeg")
    if bundled:
        return bundled

    # 4. 系统 PATH / System PATH
    return "ffmpeg"


def get_runtimes_dir() -> Path:
    """获取运行时根目录 / Get runtimes root directory

    中文：返回 runtimes/ 根目录，存放 Godot/FFmpeg 二进制与 TTS 模型。
         优先级：G2V_RUNTIMES_DIR 环境变量（轻量版下载目录）→ PROJECT_ROOT/runtimes/。
    English: Returns the runtimes/ root dir, storing Godot/FFmpeg binaries and TTS models.
             Priority: G2V_RUNTIMES_DIR env (lite-build download dir) → PROJECT_ROOT/runtimes/.
    """
    env_dir = os.environ.get("G2V_RUNTIMES_DIR")
    if env_dir:
        p = Path(env_dir)
        p.mkdir(parents=True, exist_ok=True)
        return p
    runtimes = PROJECT_ROOT / "runtimes"
    runtimes.mkdir(parents=True, exist_ok=True)
    return runtimes


def get_tts_models_dir() -> Path:
    """获取 TTS 模型目录 / Get TTS models directory

    中文：位于 runtimes/tts_models/，存放 Sherpa-ONNX / CosyVoice 本地 TTS 模型。
         由 scripts/download_tts_models.py 下载填充。
    English: Located at runtimes/tts_models/, stores Sherpa-ONNX / CosyVoice local TTS models.
             Populated by scripts/download_tts_models.py.
    """
    d = get_runtimes_dir() / "tts_models"
    d.mkdir(parents=True, exist_ok=True)
    return d


def get_prompts_dir() -> Path:
    """获取提示词目录 / Get prompts directory"""
    return PROMPTS_DIR


def get_locales_dir() -> Path:
    """获取 i18n 翻译文件目录 / Get i18n locale files directory"""
    return LOCALES_DIR


def get_templates_dir() -> Path:
    """获取场景模板目录 / Get scene templates directory"""
    return TEMPLATES_DIR


def get_assets_dir() -> Path:
    """获取资产目录 / Get assets directory

    中文：零素材架构下返回资产根目录（含 code_assets/ 代码素材与 bgm/ 音乐）。
    English: Under the zero-material architecture, returns the assets root
             (containing code_assets/ code assets and bgm/ music).
    """
    return ASSETS_DIR


def get_database_path() -> Path:
    """获取 SQLite 数据库文件路径 / Get SQLite database file path"""
    return USER_DATA_DIR / "game2video.db"


def get_builtin_bgm_dir() -> Path:
    """获取内置 BGM 目录 / Get built-in BGM directory

    中文：内置 BGM 存放在 assets/bgm/ 目录（与 CC0 资产同级）。
         打包模式下从 G2V_ASSETS_DIR 读取。
    English: Built-in BGM lives in assets/bgm/ (alongside CC0 assets).
             In packaged mode, read from G2V_ASSETS_DIR.
    """
    return ASSETS_DIR / "bgm"


def get_custom_bgm_dir() -> Path:
    """获取自定义 BGM 目录（可写）/ Get custom BGM directory (writable)

    中文：自定义 BGM 存放在可写目录中。打包模式下 G2V_CUSTOM_ASSETS_DIR/bgm/，
         开发模式回退到 ASSETS_DIR/custom/bgm/。
    English: Custom BGM stored in writable dir. Packaged: G2V_CUSTOM_ASSETS_DIR/bgm/,
             dev fallback: ASSETS_DIR/custom/bgm/.
    """
    env_dir = os.environ.get("G2V_CUSTOM_ASSETS_DIR")
    if env_dir:
        p = Path(env_dir) / "bgm"
        p.mkdir(parents=True, exist_ok=True)
        return p
    custom = ASSETS_DIR / "custom" / "bgm"
    custom.mkdir(parents=True, exist_ok=True)
    return custom


def ensure_dirs() -> None:
    """确保所有必要目录存在 / Ensure all necessary directories exist

    在应用启动时调用 / Call at application startup
    """
    dirs = [
        USER_DATA_DIR,
        get_projects_dir(),
        get_outputs_dir(),
        PROMPTS_DIR,
        LOCALES_DIR,
        get_tts_models_dir(),  # TTS 模型目录 / TTS models directory
        get_custom_bgm_dir(),  # 自定义 BGM 目录 / Custom BGM directory
        # 注意：TEMPLATES_DIR 是源码目录（godot-templates/），不应被创建
        # Note: TEMPLATES_DIR is a source dir (godot-templates/), not created here
    ]
    for d in dirs:
        d.mkdir(parents=True, exist_ok=True)
