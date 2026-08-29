"""
core_engine.api.settings - 配置管理接口 / Settings Management API

中文：提供系统配置的查询、更新接口，以及 LLM Provider 的测试接口。
English: Provides endpoints for querying/updating system config and testing LLM providers.

接口 / Endpoints:
    GET  /api/settings           获取完整配置 / Get full config
    PATCH /api/settings          更新配置 / Update config
    GET  /api/settings/llm       列出 LLM Provider / List LLM providers
    POST /api/settings/llm/test  测试 LLM 连接 / Test LLM connection
    POST /api/settings/llm/use   切换默认 Provider / Switch default provider
    GET  /api/settings/health    系统健康检查 / System health check
"""

import logging
from typing import Any

from fastapi import APIRouter, HTTPException, Request
from pydantic import BaseModel

from ..core.config import get_config, save_config, reload_config, AppConfig
from ..services.llm.manager import list_providers, test_provider, use_provider
# 多 LLM 角色映射 / Multi-LLM role mapping
from ..services.llm.roles import (
    get_roles_description,
    get_all_roles_mapping,
    ALL_ROLES,
)
from .middleware import error_response

logger = logging.getLogger(__name__)

router = APIRouter(prefix="/settings", tags=["settings"])


# ============================================================================
# 配置键白名单 / Config Key Whitelist
# ============================================================================
# 中文：允许通过 PATCH 接口修改的配置键集合，防止 setattr 注入任意属性。
# English: Sets of config keys allowed to be modified via PATCH endpoint,
#          preventing arbitrary attribute injection via setattr.

# LLMProviderConfig 可改字段 / Mutable LLMProviderConfig fields
_ALLOWED_LLM_PROVIDER_KEYS: frozenset[str] = frozenset({
    "type", "base_url", "api_key", "model", "name",
    "litellm_prefix", "api_key_env", "region", "features", "docs_url", "is_local",
})
# PathsConfig 可改字段 / Mutable PathsConfig fields
_ALLOWED_PATHS_KEYS: frozenset[str] = frozenset({
    "godot_bin", "ffmpeg_bin", "projects_dir", "outputs_dir",
})
# RenderConfig 可改字段 / Mutable RenderConfig fields
_ALLOWED_RENDER_KEYS: frozenset[str] = frozenset({
    "default_resolution", "default_fps", "timeout_seconds",
})
# TTSConfig 可改字段 / Mutable TTSConfig fields（扩展）/ Extended TTSConfig fields
_ALLOWED_TTS_KEYS: frozenset[str] = frozenset({
    "voice_zh", "voice_en",
    "engine", "rate", "pitch", "volume", "enable_ssml",
    "cloud_provider", "cloud_api_key", "cloud_region",
    "cosyvoice_model_path", "cosyvoice_device", "cosyvoice_voice",
    "narration_source", "scene_voices",
})
# I18nConfig 可改字段 / Mutable I18nConfig fields
_ALLOWED_I18N_KEYS: frozenset[str] = frozenset({
    "language",
})


def _safe_setattr(obj: Any, key: str, value: Any, allowed: frozenset[str], section: str) -> None:
    """白名单校验后再 setattr / setattr only after whitelist check

    中文：若 key 不在白名单中则拒绝并记录告警，防止注入任意属性。
    English: Rejects and logs a warning if key is not in the whitelist,
             preventing arbitrary attribute injection.
    """
    if key not in allowed:
        logger.warning(
            f"拒绝修改配置项 / Rejected config key: {section}.{key} 不在白名单 / not in whitelist"
        )
        return
    setattr(obj, key, value)


# ============================================================================
# 请求模型 / Request Models
# ============================================================================

class UpdateConfigRequest(BaseModel):
    """更新配置请求 / Update config request

    中文：部分更新配置，仅提供需要修改的字段。
         支持嵌套更新：如 {"llm": {"provider": "glm"}}。
    English: Partial config update, only provides fields to modify.
             Supports nested updates: e.g. {"llm": {"provider": "glm"}}.
    """
    llm: dict | None = None
    paths: dict | None = None
    render: dict | None = None
    tts: dict | None = None
    i18n: dict | None = None


class TestProviderRequest(BaseModel):
    """测试 LLM Provider 请求 / Test LLM provider request"""
    provider: str | None = None  # None 测试当前 / None = test current


class UseProviderRequest(BaseModel):
    """切换默认 Provider 请求 / Switch default provider request"""
    provider: str


class UpdateLLMRolesRequest(BaseModel):
    """更新 LLM 角色映射请求 / Update LLM role mapping request

    中文：将角色键（story_prompt/engine_code/asset_2d/asset_3d/image）
         映射到 providers 中的 Provider 名称。
    English: Maps role keys (story_prompt/engine_code/asset_2d/asset_3d/image)
             to provider names in providers.
    """
    roles: dict[str, str]


# ============================================================================
# 接口 / Endpoints
# ============================================================================

@router.get("", summary="获取完整配置 / Get full config")
async def get_settings(request: Request) -> dict[str, Any]:
    """获取系统完整配置 / Get full system config

    中文：返回当前配置（API Key 会脱敏）。
         当 config 中 godot_bin/ffmpeg_bin 未显式配置时，动态填充
         get_godot_bin()/get_ffmpeg_bin() 解析的实际路径，使前端能正确
         判断运行时是否就绪（如通过资源管理页面下载的内置运行时）。
    English: Returns current config (API keys masked).
             When godot_bin/ffmpeg_bin not explicitly configured, dynamically
             fills in the resolved path from get_godot_bin()/get_ffmpeg_bin()
             so the frontend can correctly detect runtime readiness (e.g.
             bundled runtimes downloaded via the Resources page).
    """
    cfg = get_config()
    data = cfg.model_dump()

    # 动态填充解析后的运行时路径 / Dynamically fill resolved runtime paths
    # 中文：config 中未显式配置时，用 get_godot_bin()/get_ffmpeg_bin() 解析实际路径。
    #      "godot"/"ffmpeg" 是系统 PATH 回退值，不代表实际已安装，不填充。
    # English: When not explicitly configured, resolve actual path via
    #          get_godot_bin()/get_ffmpeg_bin(). "godot"/"ffmpeg" are system
    #          PATH fallbacks, not actual installs, so they are not filled.
    from ..core.paths import get_godot_bin, get_ffmpeg_bin
    if not data.get("paths", {}).get("godot_bin"):
        resolved_godot = get_godot_bin()
        if resolved_godot and resolved_godot not in ("godot", "ffmpeg"):
            data.setdefault("paths", {})["godot_bin"] = resolved_godot
    if not data.get("paths", {}).get("ffmpeg_bin"):
        resolved_ffmpeg = get_ffmpeg_bin()
        if resolved_ffmpeg and resolved_ffmpeg not in ("godot", "ffmpeg"):
            data.setdefault("paths", {})["ffmpeg_bin"] = resolved_ffmpeg

    # 脱敏 API Key / Mask API keys
    for pname, pcfg in data.get("llm", {}).get("providers", {}).items():
        if pcfg.get("api_key"):
            # 仅显示前4位和后4位 / Show first 4 and last 4 chars only
            key = pcfg["api_key"]
            if len(key) > 8:
                pcfg["api_key"] = key[:4] + "*" * (len(key) - 8) + key[-4:]
            else:
                pcfg["api_key"] = "****"
    return data


@router.patch("", summary="更新配置 / Update config")
async def update_settings(req: UpdateConfigRequest, request: Request) -> dict[str, Any]:
    """更新系统配置 / Update system config

    中文：部分更新配置并保存到 config.json。
         修改 LLM 配置后会清空 Provider 缓存，下次调用重建。
    English: Partially updates config and saves to config.json.
             Modifying LLM config clears provider cache, rebuilt on next call.
    """
    cfg = get_config()

    # 应用更新 / Apply updates
    if req.llm:
        for k, v in req.llm.items():
            if k == "provider":
                cfg.llm.provider = v
            elif k == "roles":
                # 多 LLM 角色映射 / Multi-LLM role mapping
                # 中文：v 为 {role: provider_name}，直接赋值；非 dict 时忽略。
                # English: v is {role: provider_name}, assign directly; ignore if not dict.
                if isinstance(v, dict):
                    cfg.llm.roles = {str(rk): str(rv) for rk, rv in v.items()}
            elif k == "providers":
                # 合并 Provider 配置 / Merge provider configs
                for pname, pcfg in v.items():
                    if pname in cfg.llm.providers:
                        # 更新已有 Provider / Update existing provider
                        existing = cfg.llm.providers[pname]
                        for pk, pv in pcfg.items():
                            if pv is not None and pv != "":
                                _safe_setattr(existing, pk, pv, _ALLOWED_LLM_PROVIDER_KEYS, f"llm.providers.{pname}")
                    else:
                        # 新增 Provider / Add new provider
                        from ..core.config import LLMProviderConfig
                        cfg.llm.providers[pname] = LLMProviderConfig(**pcfg)

    if req.paths:
        for k, v in req.paths.items():
            if v is not None and v != "":
                _safe_setattr(cfg.paths, k, v, _ALLOWED_PATHS_KEYS, "paths")

    if req.render:
        for k, v in req.render.items():
            if v is not None:
                _safe_setattr(cfg.render, k, v, _ALLOWED_RENDER_KEYS, "render")

    if req.tts:
        for k, v in req.tts.items():
            if v is not None and v != "":
                _safe_setattr(cfg.tts, k, v, _ALLOWED_TTS_KEYS, "tts")

    if req.i18n:
        for k, v in req.i18n.items():
            if v is not None:
                _safe_setattr(cfg.i18n, k, v, _ALLOWED_I18N_KEYS, "i18n")

    # 保存配置 / Save config
    save_config(cfg)

    # 清空 LLM Provider 缓存以使新配置生效 / Clear LLM cache to apply new config
    from ..services.llm.manager import clear_cache
    clear_cache()

    logger.info("配置已更新 / Config updated")
    return {"updated": True}


@router.get("/llm", summary="列出 LLM Provider / List LLM providers")
async def list_llm_providers(request: Request) -> dict[str, Any]:
    """列出所有已配置的 LLM Provider / List all configured LLM providers

    中文：返回 Provider 列表，含名称、类型、模型、是否激活等信息。
    English: Returns provider list with name, type, model, active status.
    """
    providers = list_providers()
    return {"providers": providers, "total": len(providers)}


@router.get("/llm/catalog", summary="获取 Provider 目录 / Get provider catalog")
async def get_llm_catalog(request: Request) -> dict[str, Any]:
    """获取预置 LLM Provider 目录 / Get preset LLM provider catalog

    中文：返回所有预置 Provider 模板（50+ 服务商），按区域分组（云端/本地）。
         用户可直接选择配置，无需手动查找 base_url 和模型名。
    English: Returns all preset provider templates (50+ providers), grouped by region (cloud/local).
             Users can select and configure directly without manual base_url/model lookup.
    """
    from ..services.llm.catalog import list_providers_catalog
    catalog = list_providers_catalog()
    # 按区域分组（云端/本地）/ Group by region (cloud/local)
    by_region: dict[str, list] = {"cloud": [], "local": []}
    for entry in catalog:
        region = entry.get("region", "cloud")
        by_region.setdefault(region, []).append(entry)
    return {
        "providers": catalog,
        "by_region": by_region,
        "total": len(catalog),
    }


@router.get("/llm/models/{provider}", summary="获取 Provider 模型列表 / Get provider models")
async def get_llm_models(provider: str, request: Request) -> dict[str, Any]:
    """获取指定 Provider 支持的模型列表 / Get supported models for a provider

    中文：从目录查询指定 Provider 的模型列表和默认模型。
    English: Queries the catalog for supported models and default model.

    Args:
        provider: Provider 名称（如 "glm"）/ Provider name
    """
    from ..services.llm.catalog import get_provider_catalog_entry, get_models_for_provider
    try:
        models, default = get_models_for_provider(provider)
        entry = get_provider_catalog_entry(provider)
        return {
            "provider": provider,
            "models": models,
            "default": default,
            "display_name": entry.get("display_name", "") if entry else "",
            "docs_url": entry.get("docs_url", "") if entry else "",
        }
    except ValueError as e:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", str(e)),
        )


@router.post("/llm/test", summary="测试 LLM 连接 / Test LLM connection")
async def test_llm_connection(req: TestProviderRequest, request: Request) -> dict[str, Any]:
    """测试 LLM Provider 连接 / Test LLM provider connection

    中文：发送一个简单消息验证 API Key 与网络是否正常。
    English: Sends a simple message to verify API key and network.
    """
    try:
        ok, msg = await test_provider(req.provider)
        return {"success": ok, "message": msg, "provider": req.provider}
    except Exception as e:
        logger.error(f"LLM 测试失败 / LLM test failed: {e}")
        return {"success": False, "message": str(e), "provider": req.provider}


@router.post("/llm/use", summary="切换默认 Provider / Switch default provider")
async def use_llm_provider(req: UseProviderRequest, request: Request) -> dict[str, Any]:
    """切换默认 LLM Provider / Switch default LLM provider

    中文：修改配置中的默认 Provider 并保存，清空缓存。
    English: Modifies default provider in config and saves, clears cache.
    """
    try:
        use_provider(req.provider)
        return {"switched": True, "provider": req.provider}
    except ValueError as e:
        raise HTTPException(
            status_code=404,
            detail=error_response("NOT_FOUND", str(e)),
        )


@router.get("/llm/roles", summary="获取 LLM 角色映射 / Get LLM role mapping")
async def get_llm_roles(request: Request) -> dict[str, Any]:
    """获取多 LLM 角色映射 / Get multi-LLM role mapping

    中文：返回角色定义列表、当前角色→Provider 映射、可用 Provider 列表，
         供前端配置"多 LLM 协作"时分配各角色的 Provider。
    English: Returns role definitions, current role→provider mapping,
             and available providers list, for frontend to assign providers
             to each role in "multi-LLM collaboration".
    """
    cfg = get_config()
    providers = list_providers()
    return {
        "role_definitions": get_roles_description(),
        "current_mapping": get_all_roles_mapping(),
        "available_providers": providers,
        "total_roles": len(ALL_ROLES),
    }


@router.patch("/llm/roles", summary="更新 LLM 角色映射 / Update LLM role mapping")
async def update_llm_roles(req: UpdateLLMRolesRequest, request: Request) -> dict[str, Any]:
    """更新多 LLM 角色映射 / Update multi-LLM role mapping

    中文：将角色键映射到 Provider 名称并保存。校验：角色键必须在 ALL_ROLES 中，
         Provider 名称必须在已配置 providers 中。保存后清空 Provider 缓存。
    English: Maps role keys to provider names and saves. Validates: role keys must be
             in ALL_ROLES, provider names must be in configured providers.
             Clears provider cache after saving.
    """
    cfg = get_config()

    # 校验角色键 / Validate role keys
    invalid_roles = [k for k in req.roles.keys() if k not in ALL_ROLES]
    if invalid_roles:
        raise HTTPException(
            status_code=400,
            detail=error_response(
                "INVALID_ROLE",
                f"未知角色键 / Unknown role keys: {invalid_roles}. "
                f"可用 / Available: {ALL_ROLES}",
            ),
        )

    # 校验 Provider 名称 / Validate provider names
    available_provider_names = set(cfg.llm.providers.keys())
    invalid_providers = [v for v in req.roles.values() if v not in available_provider_names]
    if invalid_providers:
        raise HTTPException(
            status_code=400,
            detail=error_response(
                "INVALID_PROVIDER",
                f"未知 Provider / Unknown providers: {invalid_providers}. "
                f"可用 / Available: {list(available_provider_names)}",
            ),
        )

    # 赋值并保存 / Assign and save
    cfg.llm.roles = dict(req.roles)
    save_config(cfg)

    # 清空 Provider 缓存 / Clear provider cache
    from ..services.llm.manager import clear_cache
    clear_cache()

    logger.info(f"LLM 角色映射已更新 / LLM role mapping updated: {req.roles}")
    return {"updated": True, "roles": cfg.llm.roles}


@router.get("/health", summary="系统健康检查 / System health check")
async def health_check(request: Request) -> dict[str, Any]:
    """系统健康检查 / System health check

    中文：检查 Godot、FFmpeg、LLM、数据库等核心依赖是否可用。
    English: Checks if Godot, FFmpeg, LLM, database core deps are available.
    """
    from ..services.godot_runner import get_godot_runner
    from ..core.paths import get_ffmpeg_bin, get_godot_bin
    import shutil

    # 检查 Godot / Check Godot
    runner = get_godot_runner()
    godot_version = await runner.check_version()
    godot_bin = get_godot_bin()  # 解析后的实际路径 / Resolved actual path

    # 检查 FFmpeg / Check FFmpeg
    ffmpeg_bin = get_ffmpeg_bin()
    ffmpeg_ok = shutil.which(ffmpeg_bin) is not None

    # 检查 LLM Provider 配置 / Check LLM provider config
    cfg = get_config()
    llm_configured = bool(cfg.llm.providers) and cfg.llm.provider in cfg.llm.providers

    # 检查数据库 / Check database
    try:
        from ..db.database import get_db
        db = await get_db()
        await db.execute("SELECT 1")
        db_ok = True
    except Exception:
        db_ok = False

    return {
        "godot": {
            "available": godot_version is not None,
            "version": godot_version,
            "path": godot_bin,
        },
        "ffmpeg": {
            "available": ffmpeg_ok,
            "path": ffmpeg_bin,
        },
        "llm": {
            "configured": llm_configured,
            "provider": cfg.llm.provider if llm_configured else None,
        },
        "database": {
            "available": db_ok,
        },
        "all_ready": godot_version is not None and ffmpeg_ok and llm_configured and db_ok,
    }
