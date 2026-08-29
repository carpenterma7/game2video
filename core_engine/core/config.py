"""
core_engine.core.config - 配置管理模块 / Configuration Management Module

加载、解析、保存 config.json，提供全局配置访问。
Loads, parses, and saves config.json, providing global config access.

配置优先级（高→低）/ Config priority (high→low):
    1. 环境变量 G2V_* / Environment variables G2V_*
    2. 用户配置文件 config.json / User config file config.json
    3. 默认值 / Default values
"""

import json
import logging
import os
from pathlib import Path
from typing import Literal

from pydantic import BaseModel, Field

from .paths import get_config_path

logger = logging.getLogger(__name__)


# ============================================================================
# 配置数据模型 / Configuration Data Models
# ============================================================================

class LLMProviderConfig(BaseModel):
    """单个 LLM Provider 的配置 / Configuration for a single LLM Provider

    中文：支持三种 Provider 类型，litellm 为默认主力，其余为高级自定义回退。
    English: Supports three provider types; litellm is the default primary,
             others are advanced custom fallbacks.

    Attributes:
        type: Provider 类型 / Provider type
              - "litellm":           LiteLLM 统一接口（默认，100+ 服务商）/ Unified (default)
              - "openai_compatible": OpenAI 兼容接口（高级回退）/ OpenAI-compatible (fallback)
              - "anthropic":         Anthropic 原生接口（高级回退）/ Anthropic native (fallback)
        base_url: API 基础 URL（空则用 LiteLLM 默认）/ API base URL
        api_key: API 密钥（空则从 api_key_env 环境变量读取）/ API key
        model: 模型名称 / Model name
        name: 显示名称 / Display name
        litellm_prefix: LiteLLM 模型前缀（如 "glm"）/ LiteLLM model prefix
        api_key_env: API Key 环境变量名（如 "GLM_API_KEY"）/ API key env var name
        region: 区域 ("china" / "international" / "local") / Region
        features: 支持的特性列表（如 ["function_calling", "vision"]）/ Supported features
        docs_url: 文档/定价链接 / Documentation/pricing URL
        is_local: 是否本地模型（无需 API Key）/ Is local model
    """
    type: Literal["litellm", "openai_compatible", "anthropic"] = "litellm"
    base_url: str = ""
    api_key: str = ""
    model: str = ""
    name: str = ""
    # 新增字段 / New fields
    litellm_prefix: str = ""        # LiteLLM 模型前缀 / LiteLLM model prefix (e.g. "glm")
    api_key_env: str = ""           # 环境变量名 / Env var name for API key
    region: str = ""                # 区域 / Region (china/international/local)
    features: list[str] = Field(default_factory=list)  # 支持的特性 / Supported features
    docs_url: str = ""              # 文档链接 / Documentation URL
    is_local: bool = False          # 是否本地模型 / Is local model


class LLMConfig(BaseModel):
    """LLM 配置 / LLM configuration

    中文：provider 为默认活跃 Provider；providers 为全部已配置 Provider；
         roles 为多 LLM 角色映射，将不同任务（故事提示词/引擎代码/2D/3D/图片）
         绑定到不同 Provider，实现"多 LLM 协作"。项目级 llm_roles 可覆盖此全局配置。
    English: provider is the default active provider; providers are all configured providers;
             roles maps multiple LLM roles (story prompt / engine code / 2D / 3D / image)
             to different providers, enabling "multi-LLM collaboration".
             Project-level llm_roles can override this global mapping.
    """
    provider: str = "glm"  # 当前使用的 Provider key / Current provider key
    providers: dict[str, LLMProviderConfig] = Field(default_factory=dict)
    # 多 LLM 角色映射 / Multi-LLM role mapping
    # 角色键 / Role keys: story_prompt, engine_code, asset_2d, asset_3d, image
    # 值为 providers 中的 key，缺失时回退到 provider / Value is a key in providers, falls back to provider
    roles: dict[str, str] = Field(default_factory=dict)


class PathsConfig(BaseModel):
    """路径配置 / Paths configuration"""
    godot_bin: str = ""       # Godot 可执行文件路径 / Godot executable path
    ffmpeg_bin: str = ""      # FFmpeg 可执行文件路径 / FFmpeg executable path
    projects_dir: str = ""    # 项目存储目录 / Projects directory
    outputs_dir: str = ""     # 输出目录 / Outputs directory


class RenderConfig(BaseModel):
    """渲染配置 / Render configuration"""
    default_resolution: Literal["720p", "1080p", "4k"] = "1080p"
    default_fps: int = 30
    timeout_seconds: int = 600  # Godot 执行超时 / Godot execution timeout


class TTSConfig(BaseModel):
    """TTS 语音合成配置（扩展）/ TTS configuration (extended)

    中文：支持多引擎（Edge-TTS/CosyVoice/Sherpa-ONNX/云端）、语速音调音量控制、
         SSML、按场景语音映射、旁白文本来源选择。
    English: Supports multi-engine (Edge-TTS/CosyVoice/Sherpa-ONNX/cloud),
             rate/pitch/volume control, SSML, per-scene voice mapping,
             narration text source selection.
    """
    # 现有字段保留 / Keep existing
    voice_zh: str = "zh-CN-XiaoxiaoNeural"  # 中文语音 / Chinese voice
    voice_en: str = "en-US-JennyNeural"      # 英文语音 / English voice

    # 引擎与参数控制 / Engine and parameter control
    engine: str = "edge_tts"              # 引擎名称 / Engine name
    rate: str = "+0%"                      # 默认语速 / Default rate
    pitch: str = "+0Hz"                    # 默认音调 / Default pitch
    volume: str = "+0%"                    # 默认音量 / Default volume
    enable_ssml: bool = False              # 启用 SSML / Enable SSML

    # 云端 TTS 配置 / Cloud TTS config
    cloud_provider: str = ""               # azure/polly/elevenlabs/openai_tts
    cloud_api_key: str = ""                # 云端 API Key / Cloud API key
    cloud_region: str = ""                 # Azure region 等 / Azure region etc.

    # CosyVoice 配置 / CosyVoice config
    cosyvoice_model_path: str = ""         # 模型路径 / Model path
    cosyvoice_device: str = "auto"         # auto/cuda/cpu
    cosyvoice_voice: str = ""              # 语音 ID / Voice ID

    # 旁白文本来源 / Narration text source
    # llm: 仅 LLM 生成 / LLM generated only
    # user_upload: 用户上传脚本 / User uploaded script
    # editable: LLM 生成 + 可编辑（默认）/ LLM generated + editable (default)
    narration_source: Literal["llm", "user_upload", "editable"] = "editable"

    # 按场景语音映射 / Per-scene voice mapping
    scene_voices: dict[str, str] = Field(default_factory=dict)  # {scene_id: voice_name}


class I18nConfig(BaseModel):
    """国际化配置 / i18n configuration"""
    language: str = ""  # 空字符串=跟随系统locale / Empty=follow system locale


class AppConfig(BaseModel):
    """应用总配置 / Application configuration root"""
    llm: LLMConfig = Field(default_factory=LLMConfig)
    paths: PathsConfig = Field(default_factory=PathsConfig)
    render: RenderConfig = Field(default_factory=RenderConfig)
    tts: TTSConfig = Field(default_factory=TTSConfig)
    i18n: I18nConfig = Field(default_factory=I18nConfig)


# ============================================================================
# 全局配置管理 / Global Config Management
# ============================================================================

# 全局配置单例 / Global config singleton
_config: AppConfig | None = None


def get_config() -> AppConfig:
    """获取全局配置（单例）/ Get global configuration (singleton)

    首次调用时从 config.json 加载 / Loads from config.json on first call

    Returns:
        AppConfig 实例 / AppConfig instance
    """
    global _config
    if _config is None:
        _config = load_config()
    return _config


def load_config(config_path: str | Path | None = None) -> AppConfig:
    """从文件加载配置 / Load configuration from file

    Args:
        config_path: 配置文件路径，None 则用默认路径 / Config file path, None for default

    Returns:
        AppConfig 实例 / AppConfig instance
    """
    path = Path(config_path) if config_path else get_config_path()

    if not path.exists():
        # 配置文件不存在，返回默认配置 / Return default config if file doesn't exist
        return _create_default_config(path)

    # 读取并解析 JSON / Read and parse JSON
    with open(path, "r", encoding="utf-8") as f:
        # 跳过 _comment 字段 / Skip _comment fields
        raw = {k: v for k, v in json.load(f).items() if not k.startswith("_")}

    try:
        config = AppConfig.model_validate(raw)
    except Exception as e:
        # 配置解析失败，用默认值并记录警告 / Use defaults on parse failure, log warning
        logger.warning(
            f"配置解析失败，使用默认值 / Config parse failed, using defaults: {e}"
        )
        config = AppConfig()

    return config


def save_config(config: AppConfig, config_path: str | Path | None = None) -> Path:
    """保存配置到文件 / Save configuration to file

    Args:
        config: 要保存的配置 / Configuration to save
        config_path: 目标路径，None 则用默认路径 / Target path, None for default

    Returns:
        实际保存的路径 / Actually saved path
    """
    path = Path(config_path) if config_path else get_config_path()
    path.parent.mkdir(parents=True, exist_ok=True)

    # 序列化为 JSON（保留中文可读）/ Serialize to JSON (UTF-8 readable)
    data = config.model_dump()
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)

    # 更新全局单例 / Update global singleton
    global _config
    _config = config

    return path


def _create_default_config(path: Path) -> AppConfig:
    """创建默认配置文件 / Create default config file

    从项目根目录的 config.json 模板复制 / Copies from project root config.json template
    """
    # 尝试从项目根目录的 config.json 读取 / Try reading from project root config.json
    from .paths import PROJECT_ROOT
    template_path = PROJECT_ROOT / "config.json"

    if template_path.exists():
        with open(template_path, "r", encoding="utf-8") as f:
            raw = {k: v for k, v in json.load(f).items() if not k.startswith("_")}
        try:
            config = AppConfig.model_validate(raw)
        except Exception as e:
            # 模板配置解析失败，记录警告并回退默认值 / Log warning and fallback to defaults
            logger.warning(
                f"默认配置模板解析失败，使用默认值 / "
                f"Default config template parse failed, using defaults: {e}"
            )
            config = AppConfig()
    else:
        config = AppConfig()

    # 保存到目标路径 / Save to target path
    path.parent.mkdir(parents=True, exist_ok=True)
    data = config.model_dump()
    with open(path, "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)

    return config


def reload_config() -> AppConfig:
    """重新加载配置 / Reload configuration

    强制重新从文件读取 / Force re-read from file
    """
    global _config
    _config = None
    return get_config()


def get_llm_provider_config(provider_name: str | None = None) -> LLMProviderConfig:
    """获取指定 LLM Provider 的配置 / Get config for a specific LLM Provider

    Args:
        provider_name: Provider 名称（如 "glm"），None 则用当前激活的 / Provider name, None for active

    Returns:
        LLMProviderConfig 实例 / LLMProviderConfig instance

    Raises:
        ValueError: Provider 不存在 / Provider not found
    """
    config = get_config()
    name = provider_name or config.llm.provider

    if name not in config.llm.providers:
        raise ValueError(
            f"LLM Provider '{name}' 未找到 / not found. "
            f"可用 / Available: {list(config.llm.providers.keys())}"
        )

    return config.llm.providers[name]
