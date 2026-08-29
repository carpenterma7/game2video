"""
core_engine.api.resources - 资源管理接口（Runtime + Asset）/ Resource Management API

中文：提供运行时（Godot/FFmpeg）状态查询与下载、BGM 下载、代码化素材
     （Code Asset）增删改查等接口。下载任务通过 SSE 实时推送进度日志。
     本项目为"零素材"架构：所有素材均为代码（GDScript/Shader），无文件下载。
English: Provides runtime (Godot/FFmpeg) status & download, BGM download, and
         code asset CRUD endpoints. Download tasks push real-time progress logs
         via SSE. Zero-material architecture: every asset is code
         (GDScript/Shader), no file downloads.

接口 / Endpoints:
    GET   /api/resources/runtime/status             运行时状态 / Runtime status
    POST  /api/resources/runtime/download            启动运行时下载 / Start runtime download
    POST  /api/resources/bgm/download                启动 BGM 下载 / Start BGM download
    GET   /api/resources/download/{task_id}/events   SSE 下载进度流 / SSE download progress
    POST  /api/resources/download/{task_id}/cancel   取消下载 / Cancel download
    GET   /api/resources/assets                      列出代码素材 / List code assets
    GET   /api/resources/assets/categories           素材分类统计 / Asset category stats
    POST  /api/resources/assets/code                 创建代码素材 / Create code asset
    DELETE /api/resources/assets/{asset_id}          删除自定义素材 / Delete custom asset
    PATCH  /api/resources/assets/{asset_id}           更新素材（含代码）/ Update asset (incl. code)

技术要点 / Technical notes:
    - 下载任务由 download_runner.create_download_task() 异步执行
    - SSE 消费 download_runner 的 asyncio.Queue，推送 log/done 事件
    - 运行时状态复用 godot_runner.check_version() 与 shutil.which(ffmpeg)
    - 代码素材管理复用 AssetManager 的 create_code_asset/update_code_asset/remove_asset
"""

import asyncio
import json
import logging
import os
import shutil
import subprocess
from typing import Any

from fastapi import APIRouter, HTTPException, Query, Request
from pydantic import BaseModel, Field
from sse_starlette.sse import EventSourceResponse

from ..core.paths import get_ffmpeg_bin, get_godot_bin
from ..services.asset_manager import get_asset_manager
from ..services.download_runner import (
    cancel_download,
    create_download_task,
    get_queue,
    get_task_status,
)
from .middleware import error_response

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/resources", tags=["resources"])


# ============================================================================
# 请求模型 / Request Models
# ============================================================================

class RuntimeDownloadRequest(BaseModel):
    """运行时下载请求 / Runtime download request"""
    target: str = Field(
        "all",
        description='下载目标: "godot" | "ffmpeg" | "all" / Download target',
    )
    force: bool = Field(False, description="强制重新下载 / Force re-download")


class BgmDownloadRequest(BaseModel):
    """BGM 下载请求 / BGM download request"""
    source: str = Field("all", description='BGM 源: "soundhelix" | "incompetech" | "all"')
    category: str = Field(
        "all",
        description='风格: "vlog" | "cinematic" | "chinese" | "ambient" | "electronic" | "acoustic" | "corporate" | "retro" | "all"',
    )
    dry_run: bool = Field(False, description="预览不实际下载 / Preview without downloading")


class CreateCodeAssetRequest(BaseModel):
    """创建代码化素材请求 / Create code asset request"""
    name: str = Field(..., min_length=1, description="素材名称 / Asset name")
    code: str = Field(..., min_length=1, description="GDScript/Shader 代码 / GDScript or Shader code")
    code_type: str = Field(
        "gdscript_procedural",
        description="代码类型: gdscript_procedural | sdf_shader | draw2d / Code type",
    )
    category: str = Field(
        "prop",
        description="分类: character | prop | environment | effect / Category",
    )
    asset_id: str | None = Field(None, description="自定义 ID，None 自动生成 / Custom ID, auto if None")
    tags: list[str] | None = Field(None, description="标签 / Tags")
    description: str = Field("", description="描述 / Description")
    params: dict[str, Any] | None = Field(None, description="默认参数 / Default params")
    usage: str = Field("", description="调用方式说明 / Usage instructions")


class UpdateCodeAssetRequest(BaseModel):
    """更新代码化素材请求 / Update code asset request"""
    name: str | None = Field(None, description="新名称 / New name")
    code: str | None = Field(None, description="新代码 / New code")
    code_type: str | None = Field(None, description="新代码类型 / New code type")
    category: str | None = Field(None, description="新分类 / New category")
    tags: list[str] | None = Field(None, description="新标签 / New tags")
    description: str | None = Field(None, description="新描述 / New description")
    params: dict[str, Any] | None = Field(None, description="新默认参数 / New default params")
    usage: str | None = Field(None, description="新调用方式 / New usage")


class ModuleInstallRequest(BaseModel):
    """模块安装请求 / Module install request"""
    module: str = Field(..., description="模块 ID / Module ID")


# ============================================================================
# 模块定义 / Module Definitions
# ============================================================================

def _check_python_package(package: str) -> tuple[bool, str | None]:
    """检测 Python 包是否已安装 / Check if Python package is installed

    Args:
        package: import 名称（如 "litellm"）/ import name
    Returns:
        (是否安装, 版本) / (installed, version)
    """
    import importlib
    import importlib.metadata
    try:
        mod = importlib.import_module(package)
        # 尝试获取版本 / Try to get version
        try:
            ver = getattr(mod, "__version__", None)
            if not ver:
                # 包名可能与 import 名不同 / Package name may differ from import name
                ver = importlib.metadata.version(package)
            return True, ver
        except Exception:
            return True, None
    except ImportError:
        return False, None


def _get_modules_status() -> list[dict[str, Any]]:
    """获取所有系统模块的状态 / Get status of all system modules

    中文：检测引擎二进制、Python 包、Node.js 等系统运行所需模块。
    English: Checks engine binaries, Python packages, Node.js, etc.
    """
    from ..services.godot_runner import get_godot_runner

    modules: list[dict[str, Any]] = []

    # ---- 引擎二进制 / Engine binaries ----

    # Godot
    runner = get_godot_runner()
    # 中文：check_version 是 async，但在同步上下文中我们用缓存的路径判断
    # English: check_version is async; in sync context we use cached path
    godot_path = get_godot_bin()
    godot_available = godot_path and shutil.which(godot_path) is not None
    modules.append({
        "id": "godot",
        "name": "Godot 引擎 / Godot Engine",
        "description": "游戏引擎，用于渲染和执行 Godot 场景 / Game engine for rendering and executing scenes",
        "category": "engine",
        "installed": bool(godot_available),
        "version": None,
        "install_type": "download",
        "install_target": "godot",
    })

    # FFmpeg
    ffmpeg_bin = get_ffmpeg_bin()
    ffmpeg_available = bool(ffmpeg_bin and shutil.which(ffmpeg_bin))
    modules.append({
        "id": "ffmpeg",
        "name": "FFmpeg",
        "description": "视频处理工具，用于视频编码和合成 / Video processing tool for encoding and compositing",
        "category": "engine",
        "installed": ffmpeg_available,
        "version": None,
        "install_type": "download",
        "install_target": "ffmpeg",
    })

    # ---- Python 包 / Python packages ----

    # litellm - LLM 统一接口 / LLM unified gateway
    litellm_ok, litellm_ver = _check_python_package("litellm")
    modules.append({
        "id": "litellm",
        "name": "litellm",
        "description": "LLM 统一接口（100+ 服务商）/ Unified LLM gateway (100+ providers)",
        "category": "python",
        "installed": litellm_ok,
        "version": litellm_ver,
        "install_type": "pip",
        "install_target": "litellm",
    })

    # python-multipart - 文件上传 / File upload
    multipart_ok, multipart_ver = _check_python_package("multipart")
    modules.append({
        "id": "python-multipart",
        "name": "python-multipart",
        "description": "multipart 表单解析（文件上传）/ Multipart form parsing (file upload)",
        "category": "python",
        "installed": multipart_ok,
        "version": multipart_ver,
        "install_type": "pip",
        "install_target": "python-multipart",
    })

    # edge-tts - 免费 TTS / Free TTS
    edge_ok, edge_ver = _check_python_package("edge_tts")
    modules.append({
        "id": "edge-tts",
        "name": "edge-tts",
        "description": "免费微软在线 TTS 语音合成 / Free Microsoft online TTS",
        "category": "python",
        "installed": edge_ok,
        "version": edge_ver,
        "install_type": "pip",
        "install_target": "edge-tts",
    })

    # py3-tts-wrapper - 统一 TTS 接口 / Unified TTS wrapper
    tts_wrapper_ok, tts_wrapper_ver = _check_python_package("tts_wrapper")
    modules.append({
        "id": "py3-tts-wrapper",
        "name": "py3-tts-wrapper",
        "description": "统一 TTS 接口（14+ 引擎）/ Unified TTS wrapper (14+ engines)",
        "category": "python",
        "installed": tts_wrapper_ok,
        "version": tts_wrapper_ver,
        "install_type": "pip",
        "install_target": "py3-tts-wrapper",
    })

    # sherpa-onnx - 离线 TTS（可选）/ Offline TTS (optional)
    sherpa_ok, sherpa_ver = _check_python_package("sherpa_onnx")
    modules.append({
        "id": "sherpa-onnx",
        "name": "sherpa-onnx",
        "description": "轻量离线 TTS（Piper/Kokoro）/ Lightweight offline TTS (optional)",
        "category": "python",
        "installed": sherpa_ok,
        "version": sherpa_ver,
        "install_type": "pip",
        "install_target": "sherpa-onnx",
    })

    # 全部 Python 依赖 / All Python deps
    # 中文：检查 pyproject.toml 中声明的核心依赖是否全部安装
    # English: Check if core deps from pyproject.toml are all installed
    core_deps = ["fastapi", "uvicorn", "httpx", "pydantic", "aiofiles", "aiosqlite"]
    all_python_ok = all(_check_python_package(d)[0] for d in core_deps)
    modules.append({
        "id": "python-deps",
        "name": "Python 依赖 / Python Dependencies",
        "description": "安装 pyproject.toml 全部 Python 依赖 / Install all pyproject.toml Python deps",
        "category": "python",
        "installed": all_python_ok,
        "version": None,
        "install_type": "pip-all",
        "install_target": "all",
    })

    # ---- Node.js ----

    # Node.js
    node_path = shutil.which("node")
    node_version = None
    if node_path:
        try:
            result = subprocess.run(
                [node_path, "--version"],
                capture_output=True, text=True, timeout=5,
            )
            if result.returncode == 0:
                node_version = result.stdout.strip()
        except Exception:
            pass
    modules.append({
        "id": "node",
        "name": "Node.js",
        "description": "JavaScript 运行时（前端构建）/ JavaScript runtime (frontend build)",
        "category": "nodejs",
        "installed": bool(node_path),
        "version": node_version,
        "install_type": "check-only",
        "install_target": "node",
    })

    # npm 依赖 / npm dependencies
    from ..core.paths import PROJECT_ROOT
    node_modules = PROJECT_ROOT / "frontend" / "node_modules"
    npm_deps_installed = node_modules.exists() and (node_modules / ".package-lock.json").exists()
    modules.append({
        "id": "npm-deps",
        "name": "npm 依赖 / npm Dependencies",
        "description": "前端 npm 包依赖（React/Antd/Vite）/ Frontend npm packages (React/Antd/Vite)",
        "category": "nodejs",
        "installed": npm_deps_installed,
        "version": None,
        "install_type": "npm",
        "install_target": "frontend",
    })

    return modules


# ============================================================================
# 运行时管理 / Runtime Management
# ============================================================================

@router.get("/runtime/status", summary="运行时状态 / Runtime status")
async def runtime_status(request: Request) -> dict[str, Any]:
    """运行时状态 / Runtime status

    中文：返回 Godot/FFmpeg 的可用性、版本、路径，以及是否轻量版模式。
    English: Returns Godot/FFmpeg availability, version, path, and lite-build flag.
    """
    from ..services.godot_runner import get_godot_runner

    # 检查 Godot / Check Godot
    runner = get_godot_runner()
    godot_version = await runner.check_version()
    godot_path = get_godot_bin()

    # 检查 FFmpeg / Check FFmpeg
    ffmpeg_bin = get_ffmpeg_bin()
    ffmpeg_ok = shutil.which(ffmpeg_bin) is not None

    # 是否轻量版 / Is lite build
    # 中文：轻量版通过 G2V_RUNTIMES_DIR 环境变量指向用户数据目录（未打包 runtime）
    # English: Lite build sets G2V_RUNTIMES_DIR to user data dir (runtimes not bundled)
    runtimes_dir = os.environ.get("G2V_RUNTIMES_DIR")
    is_lite = bool(runtimes_dir)

    return {
        "godot": {
            "available": godot_version is not None,
            "version": godot_version,
            "path": godot_path,
        },
        "ffmpeg": {
            "available": ffmpeg_ok,
            "path": ffmpeg_bin,
        },
        "is_lite": is_lite,
        "runtimes_dir": runtimes_dir,
    }


@router.post("/runtime/download", summary="启动运行时下载 / Start runtime download")
async def start_runtime_download(
    body: RuntimeDownloadRequest,
    request: Request,
) -> dict[str, Any]:
    """启动运行时下载 / Start runtime download

    中文：异步下载 Godot/FFmpeg 到运行时目录。开发模式下载到项目根 runtimes/，
         轻量版下载到 G2V_RUNTIMES_DIR 指向的用户数据目录。返回 task_id 供 SSE 订阅。
    English: Async downloads Godot/FFmpeg to runtime dir. Dev mode → project root runtimes/;
             lite mode → G2V_RUNTIMES_DIR (user data). Returns task_id for SSE subscription.
    """
    # 构建脚本参数 / Build script args
    args: list[str] = []
    if body.target == "godot":
        args.append("--godot")
    elif body.target == "ffmpeg":
        args.append("--ffmpeg")
    # target == "all" 时不加过滤参数（下载全部）/ "all" → no filter (download all)
    if body.force:
        args.append("--force")

    # 透传轻量版环境变量 / Pass through lite-build env vars to subprocess
    env: dict[str, str] = {}
    for key in ("G2V_RUNTIMES_DIR", "G2V_ASSETS_DIR", "G2V_CUSTOM_ASSETS_DIR"):
        val = os.environ.get(key)
        if val:
            env[key] = val

    task_id = create_download_task("download_runtimes", args, env=env or None)

    return {
        "task_id": task_id,
        "events_url": f"/api/resources/download/{task_id}/events",
        "target": body.target,
    }


# ============================================================================
# 模块管理 / Module Management
# ============================================================================

@router.get("/modules/status", summary="模块状态 / Module status")
async def modules_status(request: Request) -> dict[str, Any]:
    """模块状态 / Module status

    中文：返回所有系统模块（Godot/FFmpeg/Python 包/Node.js/npm 依赖）的安装状态。
    English: Returns installation status of all system modules (Godot/FFmpeg/Python/Node.js/npm).
    """
    # 中文：_get_modules_status 是同步函数，在异步端点中用 run_in_executor 避免阻塞
    # English: _get_modules_status is sync; use run_in_executor to avoid blocking
    loop = asyncio.get_event_loop()
    modules = await loop.run_in_executor(None, _get_modules_status)
    installed_count = sum(1 for m in modules if m["installed"])
    return {
        "modules": modules,
        "total": len(modules),
        "installed": installed_count,
        "missing": len(modules) - installed_count,
    }


@router.post("/modules/install", summary="安装模块 / Install module")
async def install_module(
    body: ModuleInstallRequest,
    request: Request,
) -> dict[str, Any]:
    """安装模块 / Install module

    中文：根据模块 ID 启动安装。Godot/FFmpeg 使用下载脚本，Python 包使用 pip，
         npm 依赖使用 npm install。返回 task_id 供 SSE 订阅。
    English: Starts installation by module ID. Godot/FFmpeg use download script,
             Python packages use pip, npm deps use npm install. Returns task_id for SSE.
    """
    # 获取模块定义 / Get module definition
    loop = asyncio.get_event_loop()
    modules = await loop.run_in_executor(None, _get_modules_status)
    module_def = next((m for m in modules if m["id"] == body.module), None)

    if module_def is None:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"未知模块 / Unknown module: {body.module}"),
        )

    install_type = module_def["install_type"]
    install_target = module_def["install_target"]

    # 根据安装类型构建任务 / Build task based on install type
    if install_type == "download":
        # Godot/FFmpeg 下载 / Godot/FFmpeg download
        args = [f"--{install_target}"]
        env: dict[str, str] = {}
        for key in ("G2V_RUNTIMES_DIR", "G2V_ASSETS_DIR", "G2V_CUSTOM_ASSETS_DIR"):
            val = os.environ.get(key)
            if val:
                env[key] = val
        task_id = create_download_task("download_runtimes", args, env=env or None)
    elif install_type == "pip":
        # 单个 Python 包 / Single Python package
        args = ["--type", "pip", "--package", install_target]
        task_id = create_download_task("install_module", args)
    elif install_type == "pip-all":
        # 全部 Python 依赖 / All Python deps
        args = ["--type", "pip", "--all"]
        task_id = create_download_task("install_module", args)
    elif install_type == "npm":
        # npm 依赖 / npm dependencies
        args = ["--type", "npm", "--cwd", install_target]
        task_id = create_download_task("install_module", args)
    elif install_type == "check-only":
        # 仅检测（如 Node.js），无法自动安装 / Check only (e.g. Node.js), cannot auto-install
        args = ["--type", "node-check"]
        task_id = create_download_task("install_module", args)
    else:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_TYPE", f"不支持的安装类型 / Unsupported install type: {install_type}"),
        )

    return {
        "task_id": task_id,
        "events_url": f"/api/resources/download/{task_id}/events",
        "module": body.module,
        "module_name": module_def["name"],
    }


# ============================================================================
# 资产管理 / Asset Management
# ============================================================================

@router.post("/bgm/download", summary="启动 BGM 下载 / Start BGM download")
async def start_bgm_download(
    body: BgmDownloadRequest,
    request: Request,
) -> dict[str, Any]:
    """启动 BGM 背景音乐下载 / Start BGM download

    中文：异步下载 BGM 到 assets/bgm 目录。曲目来源均为 CC0 或 CC-BY，可安全打包分发。
         source 可选：all/soundhelix/incompetech
         category 过滤风格：vlog（短视频流行）/cinematic（史诗电影）/chinese（国风古风）/
         ambient/electronic/acoustic/corporate/retro
    English: Async downloads BGM to assets/bgm. All tracks CC0/CC-BY, safe to bundle.
             source: all/soundhelix/incompetech
             category filter by style: vlog/cinematic/chinese/ambient/electronic/acoustic/corporate/retro
    """
    args: list[str] = []
    if body.source and body.source != "all":
        args.extend(["--source", body.source])
    if body.category and body.category != "all":
        args.extend(["--category", body.category])
    if body.dry_run:
        args.append("--dry-run")

    # 透传轻量版环境变量 / Pass through lite-build env vars
    env: dict[str, str] = {}
    for key in ("G2V_ASSETS_DIR", "G2V_CUSTOM_ASSETS_DIR"):
        val = os.environ.get(key)
        if val:
            env[key] = val

    task_id = create_download_task("download_bgm", args, env=env or None)

    return {
        "task_id": task_id,
        "events_url": f"/api/resources/download/{task_id}/events",
        "source": body.source,
        "category": body.category,
    }


@router.get("/asset-sources", summary="列出可下载资源源 / List downloadable sources")
async def list_asset_sources(request: Request) -> dict[str, Any]:
    """列出所有可下载资源源清单 / List all downloadable sources

    中文：零素材架构下仅返回 bgm_sources.json 的 BGM 曲目清单，供前端展示。
         素材已全面代码化，不再有模型/贴图资产源。
    English: Under the zero-material architecture, only returns the BGM catalog
             from bgm_sources.json. Assets are fully code-based now.
    """
    from ..core.paths import ASSETS_DIR
    bgm_catalog_path = ASSETS_DIR / "bgm" / "bgm_sources.json"

    bgm_sources: list[dict] = []
    manual_bgm_sources: list[dict] = []
    if bgm_catalog_path.exists():
        try:
            data = json.loads(bgm_catalog_path.read_text(encoding="utf-8"))
            bgm_sources = data.get("sources", [])
            manual_bgm_sources = data.get("manual_sources", [])
        except (json.JSONDecodeError, OSError) as e:
            logger.warning(f"读取 bgm_sources.json 失败 / Failed: {e}")

    return {
        "assets": [],
        "assets_manual": [],
        "bgm": bgm_sources,
        "bgm_manual": manual_bgm_sources,
        "total_packs": 0,
        "total_tracks": len(bgm_sources),
    }


@router.get("/assets", summary="列出代码素材 / List code assets")
async def list_assets(
    request: Request,
    source: str = Query("all", description='来源: "all" | "builtin" | "custom"'),
    q: str = Query("", description="检索关键词 / Search keywords"),
    type: str | None = Query(None, description="分类过滤（category/code_type）/ Category filter"),
    limit: int = Query(100, ge=1, le=500, description="最多返回数量 / Max results"),
) -> dict[str, Any]:
    """列出代码素材 / List code assets

    中文：按来源（builtin/custom/all）和关键词检索代码化素材。
    English: Search code assets by source (builtin/custom/all) and keywords.
    """
    am = get_asset_manager()

    if source == "custom":
        # 仅自定义素材 / Custom assets only
        results = am.list_custom_assets()
        if type:
            results = [
                a for a in results
                if a.get("category") == type or a.get("code_type") == type
            ]
        results = results[:limit]
    elif source == "builtin":
        # 仅内置素材（排除 source=custom）/ Built-in only (exclude custom)
        all_assets = am.search(q, asset_type=type, limit=limit * 2)
        results = [a for a in all_assets if a.get("source") != "custom"]
        results = results[:limit]
    else:
        # 全部 / All
        results = am.search(q, asset_type=type, limit=limit)

    return {
        "items": results,
        "total": len(results),
        "source": source,
        "query": q,
        "type": type,
    }


@router.get("/assets/categories", summary="素材分类统计 / Asset categories")
async def asset_categories(request: Request) -> dict[str, Any]:
    """素材分类统计 / Asset category statistics

    中文：按 category 统计代码素材数量（含内置与自定义）。
    English: Counts code assets by category (builtin and custom).
    """
    am = get_asset_manager()
    cats = am.get_categories()
    # 追加来源统计 / Add source statistics
    custom_count = len(am.list_custom_assets())
    total = am.count()
    return {
        "by_type": cats,
        "custom_count": custom_count,
        "builtin_count": total - custom_count,
        "total": total,
    }


@router.post("/assets/code", summary="创建代码素材 / Create code asset")
async def create_code_asset(
    body: CreateCodeAssetRequest,
    request: Request,
) -> dict[str, Any]:
    """创建代码化素材 / Create a code asset

    中文：将一段 GDScript/Shader 代码保存为代码素材（写入自定义素材目录）。
    English: Saves a GDScript/Shader snippet as a code asset (written to the
             custom assets dir).
    """
    am = get_asset_manager()
    try:
        entry = am.create_code_asset(
            name=body.name,
            code=body.code,
            code_type=body.code_type,
            category=body.category,
            asset_id=body.asset_id,
            tags=body.tags,
            description=body.description,
            params=body.params,
            usage=body.usage,
        )
        return {"asset": entry, "success": True}
    except ValueError as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_ASSET", str(e)),
        )
    except Exception as e:
        logger.exception(f"创建代码素材失败 / Create code asset failed: {e}")
        raise HTTPException(
            status_code=500,
            detail=error_response("CREATE_FAILED", f"创建失败 / Create failed: {e}"),
        )


@router.delete("/assets/{asset_id}", summary="删除自定义素材 / Delete custom asset")
async def delete_asset(asset_id: str, request: Request) -> dict[str, Any]:
    """删除代码素材 / Delete a code asset

    中文：仅自定义素材（source=custom）可删除，内置素材不可删。
    English: Only custom assets (source=custom) can be deleted; builtin assets cannot.
    """
    am = get_asset_manager()
    try:
        am.remove_asset(asset_id)
        return {"success": True, "asset_id": asset_id}
    except ValueError as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("DELETE_FAILED", str(e)),
        )


@router.patch("/assets/{asset_id}", summary="更新素材（含代码）/ Update asset (incl. code)")
async def update_asset(
    asset_id: str,
    body: UpdateCodeAssetRequest,
    request: Request,
) -> dict[str, Any]:
    """更新代码素材 / Update a code asset

    中文：修改素材的名称/代码/类型/分类/标签等字段。内置素材的修改会写入
         自定义目录（覆盖生效）。
    English: Modifies asset name/code/type/category/tags etc. Edits to builtin
             assets are written to the custom dir (overriding).
    """
    am = get_asset_manager()
    try:
        result = am.update_code_asset(
            asset_id=asset_id,
            name=body.name,
            code=body.code,
            code_type=body.code_type,
            category=body.category,
            tags=body.tags,
            description=body.description,
            params=body.params,
            usage=body.usage,
        )
    except ValueError as e:
        raise HTTPException(
            status_code=400,
            detail=error_response("INVALID_ASSET", str(e)),
        )
    if result is None:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", f"素材不存在 / Asset not found: {asset_id}"),
        )
    return {"asset": result, "success": True}


# ============================================================================
# SSE 下载进度流 / SSE Download Progress Stream
# ============================================================================

@router.get("/download/{task_id}/events", summary="SSE 下载进度流 / SSE download progress")
async def download_events(task_id: str, request: Request):
    """SSE 下载进度流 / SSE download progress stream

    中文：通过 Server-Sent Events 实时推送下载进度和日志。
         事件类型：log（日志/进度）、done（完成/失败）。
    English: Pushes download progress and logs in real-time via SSE.
             Event types: log (log/progress), done (completed/failed).
    """
    queue = get_queue(task_id)
    if queue is None:
        # 任务不存在或已清理 / Task not found or already cleaned up
        status = get_task_status(task_id)
        if status == "not_found":
            raise HTTPException(
                status_code=404,
                detail=error_response(
                    "NOT_FOUND",
                    f"下载任务不存在 / Download task not found: {task_id}",
                ),
            )

    async def event_generator():
        """SSE 事件生成器 / SSE event generator

        中文：从 Queue 消费事件，映射为 SSE log/done 事件。
             跟踪 last_error 以在 done 事件中标注成功/失败。
             处理取消场景（download_runner 取消时不推 done 事件）。
        English: Consumes events from Queue, maps to SSE log/done events.
                 Tracks last_error to mark success/failure in done event.
                 Handles cancel case (download_runner doesn't push done on cancel).
        """
        last_error: str | None = None  # 跟踪最近的错误消息 / Track last error message

        try:
            while True:
                # 检测客户端断连 / Check client disconnect
                if await request.is_disconnected():
                    logger.info(f"SSE 客户端断连 / SSE client disconnected: {task_id}")
                    break

                try:
                    # 带超时的 get，便于周期性检查断连 / Timeout-based get for disconnect check
                    event = await asyncio.wait_for(queue.get(), timeout=15.0)
                except asyncio.TimeoutError:
                    # 超时：检查任务是否已结束（取消场景）/ Timeout: check if task ended (cancel case)
                    status = get_task_status(task_id)
                    if status == "done" and queue.empty():
                        # 中文：任务已结束但未推送 done（取消场景），手动补发
                        # English: Task ended without done event (cancelled), synthesize one
                        done_data = json.dumps({
                            "success": False,
                            "message": last_error or "下载已取消 / Download cancelled",
                            "cancelled": True,
                        })
                        yield {"event": "done", "data": done_data}
                        break
                    # 发送心跳 / Send heartbeat
                    yield {"event": "ping", "data": ""}
                    continue

                event_type = event.get("type", "log")
                message = event.get("message", "")
                progress = event.get("progress")
                detail = event.get("detail")
                timestamp = event.get("timestamp", "")

                if event_type == "error":
                    # 记录错误消息 / Record error message
                    last_error = message

                if event_type == "done":
                    # 下载完成事件 / Download completion event
                    # 中文：根据是否有错误事件决定 success / Determine success by error tracking
                    # English: Success determined by whether an error event preceded done
                    done_data = json.dumps({
                        "success": last_error is None,
                        "message": last_error or message or "下载完成 / Download completed",
                        "timestamp": timestamp,
                    })
                    yield {"event": "done", "data": done_data}
                    break
                else:
                    # 日志/进度事件 → 统一为 log 事件 / Log/progress → unified log event
                    # 中文：detail 字段在 log 类型时为级别（info/warning/error/success），
                    #      在 progress 类型时为 "XKB / YKB" 详情
                    # English: detail is log level (info/...) for log type,
                    #          or "XKB / YKB" for progress type
                    if event_type == "error":
                        level = "error"
                    elif event_type == "progress":
                        level = "info"
                    elif event_type == "status":
                        level = "info"
                    else:
                        # log 类型，detail 即为级别 / log type, detail is the level
                        level = detail or "info"

                    log_data = json.dumps({
                        "level": level,
                        "message": message,
                        "progress": progress,
                        "stage": event_type,  # "log" | "progress" | "status" | "error"
                        "detail": detail if event_type == "progress" else None,
                        "timestamp": timestamp,
                    })
                    yield {"event": "log", "data": log_data}

        except asyncio.CancelledError:
            logger.info(f"SSE 生成器被取消 / SSE generator cancelled: {task_id}")
            raise

    return EventSourceResponse(event_generator())


@router.post("/download/{task_id}/cancel", summary="取消下载 / Cancel download")
async def cancel_download_task(task_id: str, request: Request) -> dict[str, Any]:
    """取消下载任务 / Cancel download task

    中文：发送取消信号，子进程读取循环检测到后 kill 进程。
    English: Sends cancel signal; subprocess read loop detects it and kills process.
    """
    success = cancel_download(task_id)
    if not success:
        raise HTTPException(
            status_code=404,
            detail=error_response(
                "NOT_FOUND",
                f"下载任务不存在 / Download task not found: {task_id}",
            ),
        )
    return {"success": True, "task_id": task_id}
