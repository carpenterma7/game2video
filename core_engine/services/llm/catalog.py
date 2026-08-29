"""
core_engine.services.llm.catalog - LLM Provider 预置目录 / LLM Provider Catalog

中文：预置 50+ 个 LLM 服务商模板，包含模型列表、base_url、区域、特性等。
     涵盖 litellm 支持的所有主流服务商，用户可直接选择配置，无需手动查找 base_url 和模型名。
English: Preset 50+ LLM provider templates with model lists, base_url, region, features.
         Covers all major litellm-supported providers; users can select and configure directly.

数据来源 / Data sources:
    - 各服务商官方文档 / Provider official docs
    - LiteLLM 支持的 provider 列表 / LiteLLM supported provider list
    - 定价页面（用于 docs_url）/ Pricing pages (for docs_url)

维护说明 / Maintenance notes:
    - 新服务商上线后在此添加条目 / Add entry when new provider launches
    - 模型列表随服务商更新而更新 / Update model lists as providers update
    - LiteLLM prefix 需与 litellm 支持的 prefix 一致 / LiteLLM prefix must match litellm's
"""

import logging
from typing import Any

logger = logging.getLogger(__name__)


# ============================================================================
# Provider 目录 / Provider Catalog
# ============================================================================
# 每个条目字段说明 / Entry field descriptions:
#   litellm_prefix:   LiteLLM 模型前缀（如 "glm" → model="glm/glm-5.2"）
#                     LiteLLM model prefix (e.g. "glm" → model="glm/glm-5.2")
#   display_name:     显示名称（中英双语）/ Display name (bilingual)
#   supported_models: 支持的模型列表 / Supported model list
#   default_model:    默认模型 / Default model
#   api_key_env:      API Key 环境变量名 / API key env var name
#   base_url:         API 基础 URL（空字符串表示由 LiteLLM 内部处理）
#                     API base URL (empty = handled by LiteLLM internally)
#   docs_url:         定价/文档链接 / Pricing/docs URL
#   region:           区域 ("china" / "international" / "local")
#                     Region ("china" / "international" / "local")
#   features:         支持的特性列表 / Supported features list
#                     - function_calling: 函数调用 / Function calling
#                     - vision: 视觉理解 / Vision
#                     - coding_plan: 代码计划 / Coding plan
#                     - streaming: 流式输出 / Streaming
#                     - json_mode: JSON 模式 / JSON mode
#   is_local:         是否本地模型（无需 API Key）/ Is local model (no API key needed)

PROVIDER_CATALOG: dict[str, dict[str, Any]] = {
    # ========================================================================
    # 云端服务商 / Cloud Providers
    # ========================================================================

    "glm": {
        # litellm 前缀为 zai（智谱 AI / Zhipu AI）/ LiteLLM prefix is "zai"
        # 智谱 BigModel 平台与 BigModel Coding Plan 共用此前缀，仅模型名不同
        # Zhipu BigModel platform and BigModel Coding Plan share this prefix, only model names differ
        "litellm_prefix": "zai",
        "display_name": "智谱 GLM / Zhipu GLM (BigModel)",
        "supported_models": [
            # GLM-5 系列（含 Coding Plan）/ GLM-5 series (incl. Coding Plan)
            "glm-5.2", "glm-5.1", "glm-5", "glm-5-code",
            # GLM-4.x 系列 / GLM-4.x series
            "glm-4.7", "glm-4.7-flash", "glm-4.6", "glm-4.5",
            "glm-4.5-air", "glm-4.5-airx", "glm-4.5-flash", "glm-4.5-x",
            "glm-4.5v", "glm-4-plus", "glm-4-air", "glm-4-flash",
            "glm-4v", "glm-4v-plus",
            "glm-4-32b-0414-128k",
        ],
        "default_model": "glm-4.6",
        "api_key_env": "GLM_API_KEY",
        # 国内域名 open.bigmodel.cn，国际域名 api.z.ai（litellm 默认）/ China: open.bigmodel.cn, Intl: api.z.ai
        "base_url": "https://open.bigmodel.cn/api/paas/v4/",
        "docs_url": "https://open.bigmodel.cn/pricing",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming", "json_mode", "coding_plan"],
        "is_local": False,
    },

    "glm_coding": {
        # 智谱 BigModel Coding Plan（编程套餐，独立端点）
        # Zhipu BigModel Coding Plan (separate endpoint for coding subscription)
        # litellm 无内置区分，使用相同 zai 前缀但不同 base_url
        # litellm has no built-in distinction; same zai prefix but different base_url
        "litellm_prefix": "zai",
        "display_name": "智谱 GLM (Coding Plan 编程套餐)",
        "supported_models": [
            "glm-5-code", "glm-5.2", "glm-5.1", "glm-5",
            "glm-4.7", "glm-4.6", "glm-4.5",
            "glm-4.5-flash", "glm-4.5-air",
        ],
        "default_model": "glm-5-code",
        "api_key_env": "GLM_API_KEY",
        # Coding Plan 专用端点 / Coding Plan dedicated endpoint
        "base_url": "https://open.bigmodel.cn/api/coding/paas/v4",
        "docs_url": "https://open.bigmodel.cn/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode", "coding_plan"],
        "is_local": False,
    },

    "deepseek": {
        "litellm_prefix": "deepseek",
        "display_name": "DeepSeek 深度求索",
        "supported_models": ["deepseek-chat", "deepseek-reasoner", "deepseek-coder"],
        "default_model": "deepseek-chat",
        "api_key_env": "DEEPSEEK_API_KEY",
        "base_url": "https://api.deepseek.com/v1/",
        "docs_url": "https://www.deepseek.com/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode", "coding_plan"],
        "is_local": False,
    },

    "qwen": {
        "litellm_prefix": "qwen",
        "display_name": "通义千问 Qwen / Alibaba Qwen",
        "supported_models": [
            "qwen-max", "qwen-plus", "qwen-turbo", "qwen-long",
            "qwen-vl-max", "qwen-vl-plus",
            "qwen-coder-turbo", "qwen2.5-72b-instruct",
        ],
        "default_model": "qwen-plus",
        "api_key_env": "DASHSCOPE_API_KEY",
        "base_url": "https://dashscope.aliyuncs.com/compatible-mode/v1/",
        "docs_url": "https://help.aliyun.com/zh/dashscope/product-overview/what-is-dashscope",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming", "json_mode", "coding_plan"],
        "is_local": False,
    },

    "wenxin": {
        "litellm_prefix": "wenxin",
        "display_name": "文心一言 ERNIE / Baidu ERNIE",
        "supported_models": [
            "ernie-4.0-turbo-8k", "ernie-4.0-8k-latest", "ernie-3.5-8k",
            "ernie-speed-128k", "ernie-lite-8k",
        ],
        "default_model": "ernie-4.0-turbo-8k",
        "api_key_env": "ERNIE_API_KEY",
        "base_url": "",
        "docs_url": "https://cloud.baidu.com/doc/WENXINWORKSHOP/s/hGdqm2brf",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    "moonshot": {
        "litellm_prefix": "moonshot",
        "display_name": "月之暗面 Kimi / Moonshot AI",
        "supported_models": [
            "moonshot-v1-8k", "moonshot-v1-32k", "moonshot-v1-128k",
        ],
        "default_model": "moonshot-v1-8k",
        "api_key_env": "MOONSHOT_API_KEY",
        "base_url": "https://api.moonshot.cn/v1/",
        "docs_url": "https://platform.moonshot.cn/docs/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    "minimax": {
        "litellm_prefix": "minimax",
        "display_name": "MiniMax 稀宇科技",
        "supported_models": [
            "abab6.5s-chat", "abab6.5g-chat", "abab6.5t-chat",
            "abab6-chat", "abab5.5s-chat",
        ],
        "default_model": "abab6.5s-chat",
        "api_key_env": "MINIMAX_API_KEY",
        "base_url": "",
        "docs_url": "https://platform.minimaxi.com/document/Price",
        "region": "cloud",
        "features": ["function_calling", "streaming"],
        "is_local": False,
    },

    "yi": {
        "litellm_prefix": "yi",
        "display_name": "零一万物 Yi / 01.AI Yi",
        "supported_models": [
            "yi-large", "yi-medium", "yi-small", "yi-large-turbo",
            "yi-vision",
        ],
        "default_model": "yi-large",
        "api_key_env": "YI_API_KEY",
        "base_url": "https://api.lingyiwanwu.com/v1/",
        "docs_url": "https://platform.lingyiwanwu.com/docs",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming"],
        "is_local": False,
    },

    "baichuan": {
        "litellm_prefix": "baichuan",
        "display_name": "百川 Baichuan / Baichuan AI",
        "supported_models": [
            "baichuan4-turbo", "baichuan4-air", "baichuan3-turbo",
            "baichuan2-turbo",
        ],
        "default_model": "baichuan4-turbo",
        "api_key_env": "BAICHUAN_API_KEY",
        "base_url": "",
        "docs_url": "https://platform.baichuan-ai.com/docs/price",
        "region": "cloud",
        "features": ["function_calling", "streaming"],
        "is_local": False,
    },

    "spark": {
        "litellm_prefix": "spark",
        "display_name": "讯飞星火 Spark / iFlyTek Spark",
        "supported_models": [
            "spark-v4.0-ultra", "spark-v3.5-max", "spark-v3.5",
            "spark-v3.1", "spark-v2.1",
        ],
        "default_model": "spark-v3.5",
        "api_key_env": "SPARK_API_KEY",
        "base_url": "",
        "docs_url": "https://xinghuo.xfyun.cn/sparkapi",
        "region": "cloud",
        "features": ["function_calling", "streaming"],
        "is_local": False,
    },

    "hunyuan": {
        "litellm_prefix": "hunyuan",
        "display_name": "腾讯混元 Hunyuan / Tencent Hunyuan",
        "supported_models": [
            "hunyuan-turbo", "hunyuan-standard", "hunyuan-lite",
            "hunyuan-vision",
        ],
        "default_model": "hunyuan-standard",
        "api_key_env": "HUNYUAN_API_KEY",
        "base_url": "",
        "docs_url": "https://cloud.tencent.com/document/product/1729/111007",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming"],
        "is_local": False,
    },

    "doubao": {
        "litellm_prefix": "volcengine",
        "display_name": "豆包 Doubao / ByteDance Volcengine",
        "supported_models": [
            "doubao-pro-256k", "doubao-pro-128k", "doubao-pro-32k",
            "doubao-lite-128k", "doubao-lite-32k",
            "doubao-vision-pro-32k",
        ],
        "default_model": "doubao-pro-32k",
        "api_key_env": "VOLCENGINE_API_KEY",
        "base_url": "https://ark.cn-beijing.volces.com/api/v3/",
        "docs_url": "https://www.volcengine.com/docs/82379/1099320",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming", "json_mode"],
        "is_local": False,
    },

    "siliconflow": {
        "litellm_prefix": "siliconflow",
        "display_name": "硅基流动 SiliconFlow",
        "supported_models": [
            "deepseek-ai/DeepSeek-V3",
            "deepseek-ai/DeepSeek-R1",
            "Qwen/Qwen2.5-72B-Instruct",
            "Qwen/Qwen2.5-Coder-32B-Instruct",
            "meta-llama/Meta-Llama-3.1-405B-Instruct",
        ],
        "default_model": "deepseek-ai/DeepSeek-V3",
        "api_key_env": "SILICONFLOW_API_KEY",
        "base_url": "https://api.siliconflow.cn/v1/",
        "docs_url": "https://siliconflow.cn/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    # --- 新增云端服务商 / Additional Cloud Providers ---

    "tencent": {
        # 腾讯云 TokenHub（与 hunyuan 不同：hunyuan 是混元原生 API，tencent 是云 API 聚合）
        # Tencent Cloud TokenHub (differs from hunyuan: hunyuan = native API, tencent = cloud API hub)
        "litellm_prefix": "tencent",
        "display_name": "腾讯云 TokenHub / Tencent Cloud",
        "supported_models": [
            "hunyuan-turbo", "hunyuan-standard", "hunyuan-lite",
            "hunyuan-vision", "hunyuan-code",
        ],
        "default_model": "hunyuan-turbo",
        "api_key_env": "TENCENTCLOUD_SECRET_ID",
        "base_url": "",
        "docs_url": "https://cloud.tencent.com/document/product/1729/111007",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming"],
        "is_local": False,
    },

    "xiaomi_mimo": {
        "litellm_prefix": "xiaomi_mimo",
        "display_name": "小米 MiMo / Xiaomi MiMo",
        "supported_models": [
            "mimo-7b-rl", "mimo-7b-base",
        ],
        "default_model": "mimo-7b-rl",
        "api_key_env": "XIAOMI_API_KEY",
        "base_url": "",
        "docs_url": "https://github.com/XiaomiMimo/MiMo",
        "region": "cloud",
        "features": ["streaming"],
        "is_local": False,
    },

    "modelscope": {
        # 魔搭社区（阿里达摩院）/ ModelScope (Alibaba DAMO Academy)
        "litellm_prefix": "modelscope",
        "display_name": "魔搭 ModelScope / Alibaba ModelScope",
        "supported_models": [
            "Qwen/Qwen2.5-72B-Instruct", "Qwen/Qwen2.5-32B-Instruct",
            "Qwen/Qwen2.5-Coder-32B-Instruct",
            "deepseek-ai/DeepSeek-V3", "deepseek-ai/DeepSeek-R1",
        ],
        "default_model": "Qwen/Qwen2.5-72B-Instruct",
        "api_key_env": "MODELSCOPE_API_KEY",
        "base_url": "",
        "docs_url": "https://www.modelscope.cn/docs/model-service/API-Inference/intro",
        "region": "cloud",
        "features": ["function_calling", "streaming"],
        "is_local": False,
    },

    "openrouter": {
        "litellm_prefix": "openrouter",
        "display_name": "OpenRouter (聚合平台 / Aggregator)",
        "supported_models": [
            "openai/gpt-4o", "openai/gpt-4o-mini",
            "anthropic/claude-3.5-sonnet", "anthropic/claude-3.5-haiku",
            "google/gemini-2.0-flash-exp", "meta-llama/llama-3.3-70b-instruct",
            "deepseek/deepseek-chat", "qwen/qwen-2.5-72b-instruct",
        ],
        "default_model": "openai/gpt-4o",
        "api_key_env": "OPENROUTER_API_KEY",
        "base_url": "https://openrouter.ai/api/v1",
        "docs_url": "https://openrouter.ai/models",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode", "coding_plan"],
        "is_local": False,
    },

    "fireworks": {
        "litellm_prefix": "fireworks_ai",
        "display_name": "Fireworks AI",
        "supported_models": [
            "accounts/fireworks/models/llama-v3p3-70b-instruct",
            "accounts/fireworks/models/llama-v3p1-8b-instruct",
            "accounts/fireworks/models/qwen2p5-72b-instruct",
            "accounts/fireworks/models/deepseek-v3",
        ],
        "default_model": "accounts/fireworks/models/llama-v3p3-70b-instruct",
        "api_key_env": "FIREWORKS_API_KEY",
        "base_url": "",
        "docs_url": "https://fireworks.ai/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    "deepinfra": {
        "litellm_prefix": "deepinfra",
        "display_name": "DeepInfra",
        "supported_models": [
            "meta-llama/Llama-3.3-70B-Instruct",
            "meta-llama/Meta-Llama-3.1-8B-Instruct",
            "Qwen/Qwen2.5-72B-Instruct",
            "deepseek-ai/DeepSeek-V3",
        ],
        "default_model": "meta-llama/Llama-3.3-70B-Instruct",
        "api_key_env": "DEEPINFRA_API_KEY",
        "base_url": "",
        "docs_url": "https://deepinfra.com/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    # ========================================================================
    # 云端服务商（续）/ Cloud Providers (continued)
    # ========================================================================

    "openai": {
        "litellm_prefix": "openai",
        "display_name": "OpenAI GPT",
        "supported_models": [
            "gpt-4o", "gpt-4o-mini", "gpt-4-turbo", "gpt-4",
            "o1", "o1-mini", "o3-mini",
            "gpt-3.5-turbo",
        ],
        "default_model": "gpt-4o",
        "api_key_env": "OPENAI_API_KEY",
        "base_url": "",
        "docs_url": "https://openai.com/api/pricing/",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming", "json_mode", "coding_plan"],
        "is_local": False,
    },

    "anthropic": {
        "litellm_prefix": "anthropic",
        "display_name": "Anthropic Claude",
        "supported_models": [
            "claude-sonnet-4-5-20250514", "claude-opus-4-20250514",
            "claude-3-5-sonnet-20241022", "claude-3-5-haiku-20241022",
            "claude-3-opus-20240229",
        ],
        "default_model": "claude-sonnet-4-5-20250514",
        "api_key_env": "ANTHROPIC_API_KEY",
        "base_url": "",
        "docs_url": "https://www.anthropic.com/pricing",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming", "coding_plan"],
        "is_local": False,
    },

    "gemini": {
        "litellm_prefix": "gemini",
        "display_name": "Google Gemini",
        "supported_models": [
            "gemini-2.0-flash", "gemini-2.0-flash-lite",
            "gemini-1.5-pro", "gemini-1.5-flash", "gemini-1.5-flash-8b",
        ],
        "default_model": "gemini-2.0-flash",
        "api_key_env": "GEMINI_API_KEY",
        "base_url": "",
        "docs_url": "https://ai.google.dev/pricing",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming", "json_mode"],
        "is_local": False,
    },

    "azure": {
        "litellm_prefix": "azure",
        "display_name": "Azure OpenAI",
        "supported_models": [
            "gpt-4o", "gpt-4o-mini", "gpt-4-turbo", "gpt-35-turbo",
        ],
        "default_model": "gpt-4o",
        "api_key_env": "AZURE_API_KEY",
        "base_url": "",
        "docs_url": "https://azure.microsoft.com/en-us/pricing/details/cognitive-services/openai-service/",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming", "json_mode"],
        "is_local": False,
    },

    "mistral": {
        "litellm_prefix": "mistral",
        "display_name": "Mistral AI",
        "supported_models": [
            "mistral-large-latest", "mistral-small-latest",
            "codestral-latest", "open-mistral-nemo",
            "open-mixtral-8x7b", "open-mixtral-8x22b",
        ],
        "default_model": "mistral-large-latest",
        "api_key_env": "MISTRAL_API_KEY",
        "base_url": "",
        "docs_url": "https://mistral.ai/products/la-plateforme#pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode", "coding_plan"],
        "is_local": False,
    },

    "cohere": {
        "litellm_prefix": "cohere",
        "display_name": "Cohere Command",
        "supported_models": [
            "command-r-plus", "command-r", "command",
        ],
        "default_model": "command-r-plus",
        "api_key_env": "COHERE_API_KEY",
        "base_url": "",
        "docs_url": "https://cohere.com/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming"],
        "is_local": False,
    },

    "groq": {
        "litellm_prefix": "groq",
        "display_name": "Groq (超快推理 / Ultra-fast)",
        "supported_models": [
            "llama-3.3-70b-versatile", "llama-3.1-8b-instant",
            "mixtral-8x7b-32768", "gemma2-9b-it",
        ],
        "default_model": "llama-3.3-70b-versatile",
        "api_key_env": "GROQ_API_KEY",
        "base_url": "",
        "docs_url": "https://groq.com/pricing/",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    "perplexity": {
        "litellm_prefix": "perplexity",
        "display_name": "Perplexity Online",
        "supported_models": [
            "llama-3.1-sonar-large-128k-online",
            "llama-3.1-sonar-small-128k-online",
        ],
        "default_model": "llama-3.1-sonar-large-128k-online",
        "api_key_env": "PERPLEXITYAI_API_KEY",
        "base_url": "",
        "docs_url": "https://docs.perplexity.ai/guides/getting-started",
        "region": "cloud",
        "features": ["streaming"],
        "is_local": False,
    },

    "together": {
        "litellm_prefix": "together_ai",
        "display_name": "Together AI",
        "supported_models": [
            "meta-llama/Llama-3.3-70B-Instruct-Turbo",
            "meta-llama/Meta-Llama-3.1-8B-Instruct-Turbo",
            "Qwen/Qwen2.5-72B-Instruct-Turbo",
        ],
        "default_model": "meta-llama/Llama-3.3-70B-Instruct-Turbo",
        "api_key_env": "TOGETHERAI_API_KEY",
        "base_url": "",
        "docs_url": "https://www.together.ai/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    "anthropic_bedrock": {
        "litellm_prefix": "bedrock",
        "display_name": "AWS Bedrock",
        "supported_models": [
            "anthropic.claude-3-5-sonnet-20241022-v2:0",
            "anthropic.claude-3-5-haiku-20241022-v1:0",
            "meta.llama3-3-70b-instruct-v1:0",
        ],
        "default_model": "anthropic.claude-3-5-sonnet-20241022-v2:0",
        "api_key_env": "AWS_ACCESS_KEY_ID",
        "base_url": "",
        "docs_url": "https://aws.amazon.com/bedrock/pricing/",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming"],
        "is_local": False,
    },

    "vertex_ai": {
        "litellm_prefix": "vertex_ai",
        "display_name": "Google Vertex AI",
        "supported_models": [
            "gemini-1.5-pro", "gemini-1.5-flash",
            "claude-3-5-sonnet@20241022",
        ],
        "default_model": "gemini-1.5-pro",
        "api_key_env": "GOOGLE_APPLICATION_CREDENTIALS",
        "base_url": "",
        "docs_url": "https://cloud.google.com/vertex-ai/pricing",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming"],
        "is_local": False,
    },

    # --- 新增云端服务商（续）/ Additional Cloud Providers (continued) ---

    "xai": {
        # xAI Grok（Elon Musk 旗下）/ xAI Grok (Elon Musk's company)
        "litellm_prefix": "xai",
        "display_name": "xAI Grok",
        "supported_models": [
            "grok-4", "grok-4-fast", "grok-3", "grok-3-fast",
            "grok-2-vision", "grok-2",
        ],
        "default_model": "grok-4",
        "api_key_env": "XAI_API_KEY",
        "base_url": "",
        "docs_url": "https://x.ai/api",
        "region": "cloud",
        "features": ["function_calling", "vision", "streaming", "json_mode"],
        "is_local": False,
    },

    "cerebras": {
        # Cerebras（超快推理，基于 WSE 芯片）/ Cerebras (ultra-fast inference, WSE chips)
        "litellm_prefix": "cerebras",
        "display_name": "Cerebras (超快推理 / Ultra-fast)",
        "supported_models": [
            "llama-3.3-70b", "llama-3.1-8b",
            "qwen-3-32b", "gpt-oss-120b", "gpt-oss-20b",
            "zai-glm-4.6", "zai-glm-4.7",
        ],
        "default_model": "llama-3.3-70b",
        "api_key_env": "CEREBRAS_API_KEY",
        "base_url": "",
        "docs_url": "https://inference.cerebras.ai/",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    "sambanova": {
        # SambaNova（超快推理）/ SambaNova (ultra-fast inference)
        "litellm_prefix": "sambanova",
        "display_name": "SambaNova (超快推理 / Ultra-fast)",
        "supported_models": [
            "Meta-Llama-3.3-70B-Instruct", "Meta-Llama-3.1-8B-Instruct",
            "Qwen2.5-72B-Instruct", "Qwen2.5-Coder-32B-Instruct",
            "DeepSeek-R1", "DeepSeek-V3",
        ],
        "default_model": "Meta-Llama-3.3-70B-Instruct",
        "api_key_env": "SAMBANOVA_API_KEY",
        "base_url": "",
        "docs_url": "https://docs.sambanova.ai/cloud/docs/get-started/supported-models",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    "nvidia_nim": {
        # NVIDIA NIM（NVIDIA 推理微服务）/ NVIDIA NIM (NVIDIA Inference Microservice)
        "litellm_prefix": "nvidia_nim",
        "display_name": "NVIDIA NIM",
        "supported_models": [
            "meta/llama-3.3-70b-instruct", "meta/llama-3.1-405b-instruct",
            "meta/llama-3.1-8b-instruct",
            "nvidia/llama-3.1-nemotron-70b-instruct",
            "qwen/qwen2.5-coder-32b-instruct",
            "deepseek-ai/deepseek-r1", "deepseek-ai/deepseek-v3",
        ],
        "default_model": "meta/llama-3.3-70b-instruct",
        "api_key_env": "NVIDIA_API_KEY",
        "base_url": "https://integrate.api.nvidia.com/v1",
        "docs_url": "https://build.nvidia.com/explore/discover",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    "github": {
        # GitHub Models（微软旗下）/ GitHub Models (Microsoft)
        "litellm_prefix": "github",
        "display_name": "GitHub Models",
        "supported_models": [
            "gpt-4o", "gpt-4o-mini", "gpt-4-turbo",
            "Meta-Llama-3.3-70B-Instruct", "Meta-Llama-3.1-8B-Instruct",
            "Mistral-large", "Phi-3.5-mini-instruct",
            "cohere-command-r", "AI21-Jamba-1.5-Large",
        ],
        "default_model": "gpt-4o",
        "api_key_env": "GITHUB_API_KEY",
        "base_url": "https://models.inference.ai.azure.com",
        "docs_url": "https://docs.github.com/en/github-models",
        "region": "cloud",
        "features": ["function_calling", "streaming"],
        "is_local": False,
    },

    "codestral": {
        # Codestral（Mistral 旗下编程模型服务）/ Codestral (Mistral's coding model service)
        "litellm_prefix": "codestral",
        "display_name": "Codestral (Mistral 编程 / Coding)",
        "supported_models": [
            "codestral-latest", "codestral-2501",
        ],
        "default_model": "codestral-latest",
        "api_key_env": "CODESTRAL_API_KEY",
        "base_url": "https://api.codestral.ai/v1",
        "docs_url": "https://docs.mistral.ai/capabilities/code_generation/",
        "region": "cloud",
        "features": ["function_calling", "streaming", "coding_plan"],
        "is_local": False,
    },

    "ai21": {
        # AI21 Labs（Jamba 模型）/ AI21 Labs (Jamba models)
        "litellm_prefix": "ai21",
        "display_name": "AI21 Labs Jamba",
        "supported_models": [
            "jamba-1.6-large", "jamba-1.6-mini",
            "jamba-instruct", "j2-ultra", "j2-mid",
        ],
        "default_model": "jamba-1.6-large",
        "api_key_env": "AI21_API_KEY",
        "base_url": "",
        "docs_url": "https://www.ai21.com/pricing/",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    "huggingface": {
        # Hugging Face Inference Endpoints / Hugging Face 推理端点
        "litellm_prefix": "huggingface",
        "display_name": "Hugging Face",
        "supported_models": [
            "meta-llama/Meta-Llama-3.1-70B-Instruct",
            "meta-llama/Meta-Llama-3.1-8B-Instruct",
            "Qwen/Qwen2.5-72B-Instruct",
            "mistralai/Mistral-7B-Instruct-v0.3",
            "google/gemma-2-9b-it",
        ],
        "default_model": "meta-llama/Meta-Llama-3.1-70B-Instruct",
        "api_key_env": "HUGGINGFACE_API_KEY",
        "base_url": "",
        "docs_url": "https://huggingface.co/docs/api-inference/index",
        "region": "cloud",
        "features": ["streaming"],
        "is_local": False,
    },

    "databricks": {
        # Databricks Foundation Model API / Databricks 基础模型 API
        "litellm_prefix": "databricks",
        "display_name": "Databricks",
        "supported_models": [
            "databricks-dbrx-instruct", "databricks-mixtral-8x7b-instruct",
            "databricks-llama-3-70b-instruct",
        ],
        "default_model": "databricks-dbrx-instruct",
        "api_key_env": "DATABRICKS_API_KEY",
        "base_url": "",
        "docs_url": "https://docs.databricks.com/en/machine-learning/foundation-models/index.html",
        "region": "cloud",
        "features": ["function_calling", "streaming", "json_mode"],
        "is_local": False,
    },

    "snowflake": {
        # Snowflake Cortex / Snowflake Cortex
        "litellm_prefix": "snowflake",
        "display_name": "Snowflake Cortex",
        "supported_models": [
            "snowflake-arctic", "llama3.1-405b", "llama3.1-70b",
            "mixtral-8x7b", "mistral-large2", "reka-flash",
        ],
        "default_model": "snowflake-arctic",
        "api_key_env": "SNOWFLAKE_API_KEY",
        "base_url": "",
        "docs_url": "https://docs.snowflake.com/en/user-guide/snowflake-cortex/llm-functions",
        "region": "cloud",
        "features": ["streaming"],
        "is_local": False,
    },

    "watsonx": {
        # IBM watsonx.ai / IBM watsonx.ai
        "litellm_prefix": "watsonx",
        "display_name": "IBM watsonx.ai",
        "supported_models": [
            "meta-llama/llama-3-405b-instruct",
            "meta-llama/llama-3-70b-instruct",
            "meta-llama/llama-3-8b-instruct",
            "mistralai/mistral-large",
            "ibm/granite-3-8b-instruct",
        ],
        "default_model": "meta-llama/llama-3-405b-instruct",
        "api_key_env": "WATSONX_API_KEY",
        "base_url": "",
        "docs_url": "https://www.ibm.com/products/watsonx-ai",
        "region": "cloud",
        "features": ["function_calling", "streaming"],
        "is_local": False,
    },

    "cloudflare": {
        # Cloudflare Workers AI / Cloudflare Workers AI
        "litellm_prefix": "cloudflare",
        "display_name": "Cloudflare Workers AI",
        "supported_models": [
            "@cf/meta/llama-3.3-70b-instruct-fp8-fast",
            "@cf/meta/llama-3.1-8b-instruct",
            "@cf/qwen/qwen2.5-coder-32b-instruct",
            "@cf/zai-org/glm-4.7-flash", "@cf/zai-org/glm-5.2",
        ],
        "default_model": "@cf/meta/llama-3.3-70b-instruct-fp8-fast",
        "api_key_env": "CLOUDFLARE_API_KEY",
        "base_url": "",
        "docs_url": "https://developers.cloudflare.com/workers-ai/models/",
        "region": "cloud",
        "features": ["streaming"],
        "is_local": False,
    },

    "novita": {
        # Novita AI（高性价比 GPU 推理）/ Novita AI (cost-effective GPU inference)
        "litellm_prefix": "novita",
        "display_name": "Novita AI",
        "supported_models": [
            "meta-llama/llama-3.3-70b-instruct",
            "meta-llama/llama-3.1-8b-instruct",
            "qwen/qwen2.5-72b-instruct",
            "deepseek/deepseek-r1", "deepseek/deepseek-v3",
        ],
        "default_model": "meta-llama/llama-3.3-70b-instruct",
        "api_key_env": "NOVITA_API_KEY",
        "base_url": "",
        "docs_url": "https://novita.ai/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming"],
        "is_local": False,
    },

    "nebius": {
        # Nebius AI（欧洲云 GPU 平台）/ Nebius AI (European cloud GPU platform)
        "litellm_prefix": "nebius",
        "display_name": "Nebius AI",
        "supported_models": [
            "meta-llama/Meta-Llama-3.1-405B-Instruct",
            "meta-llama/Meta-Llama-3.1-70B-Instruct",
            "Qwen/Qwen2.5-72B-Instruct",
            "deepseek-ai/DeepSeek-V3",
        ],
        "default_model": "meta-llama/Meta-Llama-3.1-405B-Instruct",
        "api_key_env": "NEBIUS_API_KEY",
        "base_url": "",
        "docs_url": "https://studio.nebius.ai/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming"],
        "is_local": False,
    },

    "hyperbolic": {
        # Hyperbolic（去中心化 GPU 推理）/ Hyperbolic (decentralized GPU inference)
        "litellm_prefix": "hyperbolic",
        "display_name": "Hyperbolic",
        "supported_models": [
            "meta-llama/Meta-Llama-3.1-405B-Instruct",
            "meta-llama/Meta-Llama-3.1-70B-Instruct",
            "Qwen/Qwen2.5-72B-Instruct",
            "deepseek-ai/DeepSeek-V3",
        ],
        "default_model": "meta-llama/Meta-Llama-3.1-405B-Instruct",
        "api_key_env": "HYPERBOLIC_API_KEY",
        "base_url": "",
        "docs_url": "https://hyperbolic.xyz/pricing",
        "region": "cloud",
        "features": ["function_calling", "streaming"],
        "is_local": False,
    },

    # ========================================================================
    # 本地模型 / Local Models
    # ========================================================================

    "ollama": {
        "litellm_prefix": "ollama",
        "display_name": "Ollama (本地 / Local)",
        "supported_models": [
            "qwen2.5:32b", "qwen2.5:14b", "qwen2.5:7b",
            "llama3.1:70b", "llama3.1:8b",
            "deepseek-r1:14b", "deepseek-r1:7b",
            "glm4:9b", "mistral:7b", "gemma2:9b",
        ],
        "default_model": "qwen2.5:32b",
        "api_key_env": "OLLAMA_API_KEY",
        "base_url": "http://localhost:11434",
        "docs_url": "https://ollama.com/library",
        "region": "local",
        "features": ["function_calling", "streaming"],
        "is_local": True,
    },

    "vllm": {
        "litellm_prefix": "vllm",
        "display_name": "vLLM (本地 / Local)",
        "supported_models": [
            "meta-llama/Llama-3.3-70B-Instruct",
            "meta-llama/Meta-Llama-3.1-8B-Instruct",
            "Qwen/Qwen2.5-72B-Instruct",
        ],
        "default_model": "meta-llama/Llama-3.3-70B-Instruct",
        "api_key_env": "VLLM_API_KEY",
        "base_url": "http://localhost:8000/v1",
        "docs_url": "https://docs.vllm.ai/",
        "region": "local",
        "features": ["function_calling", "streaming"],
        "is_local": True,
    },

    "lmstudio": {
        "litellm_prefix": "lm_studio",
        "display_name": "LM Studio (本地 / Local)",
        "supported_models": [
            "custom-model",  # LM Studio 使用用户加载的模型 / Uses user-loaded model
        ],
        "default_model": "custom-model",
        "api_key_env": "LM_STUDIO_API_KEY",
        "base_url": "http://localhost:1234/v1",
        "docs_url": "https://lmstudio.ai/docs",
        "region": "local",
        "features": ["function_calling", "streaming"],
        "is_local": True,
    },

    "llama_cpp": {
        "litellm_prefix": "llama_cpp",
        "display_name": "llama.cpp (本地 / Local)",
        "supported_models": [
            "custom-model",  # 用户指定 GGUF 模型路径 / User specifies GGUF model path
        ],
        "default_model": "custom-model",
        "api_key_env": "",
        "base_url": "",
        "docs_url": "https://github.com/ggerganov/llama.cpp",
        "region": "local",
        "features": ["streaming"],
        "is_local": True,
    },

    # --- 新增本地模型 / Additional Local Models ---

    "xinference": {
        # Xorbits Inference（开源模型推理平台）/ Xorbits Inference (open-source model serving)
        "litellm_prefix": "xinference",
        "display_name": "Xinference (本地 / Local)",
        "supported_models": [
            "qwen2.5-instruct", "llama-3.3-instruct",
            "deepseek-v3", "glm-4",
        ],
        "default_model": "qwen2.5-instruct",
        "api_key_env": "XINFERENCE_API_KEY",
        "base_url": "http://localhost:9997/v1",
        "docs_url": "https://inference.readthedocs.io/",
        "region": "local",
        "features": ["function_calling", "streaming"],
        "is_local": True,
    },

    "llamafile": {
        # llamafile（单文件本地模型）/ llamafile (single-file local model)
        "litellm_prefix": "llamafile",
        "display_name": "llamafile (本地 / Local)",
        "supported_models": [
            "custom-model",  # 用户运行 .llamafile 后指定 / User specifies after running .llamafile
        ],
        "default_model": "custom-model",
        "api_key_env": "",
        "base_url": "http://localhost:8080",
        "docs_url": "https://github.com/Mozilla-Ocho/llamafile",
        "region": "local",
        "features": ["streaming"],
        "is_local": True,
    },

    "oobabooga": {
        # Oobabooga text-generation-webui / Oobabooga 文本生成 WebUI
        "litellm_prefix": "oobabooga",
        "display_name": "Oobabooga (本地 / Local)",
        "supported_models": [
            "custom-model",  # 用户在 WebUI 中加载的模型 / User-loaded model in WebUI
        ],
        "default_model": "custom-model",
        "api_key_env": "",
        "base_url": "http://localhost:5000/v1",
        "docs_url": "https://github.com/oobabooga/text-generation-webui",
        "region": "local",
        "features": ["streaming"],
        "is_local": True,
    },
}


# ============================================================================
# 查询函数 / Query Functions
# ============================================================================

def list_providers_catalog() -> list[dict[str, Any]]:
    """列出所有目录中的 Provider / List all providers in catalog

    Returns:
        Provider 目录列表（含所有字段）/ Provider catalog list (all fields)
    """
    result: list[dict[str, Any]] = []
    for name, info in PROVIDER_CATALOG.items():
        entry = {"name": name}
        entry.update(info)
        result.append(entry)
    return result


def get_provider_catalog_entry(name: str) -> dict[str, Any] | None:
    """获取指定 Provider 的目录条目 / Get catalog entry for a specific provider

    Args:
        name: Provider 名称（如 "glm"）/ Provider name

    Returns:
        目录条目字典，不存在返回 None / Catalog entry dict, None if not found
    """
    entry = PROVIDER_CATALOG.get(name)
    if entry is None:
        return None
    result = {"name": name}
    result.update(entry)
    return result


def get_models_for_provider(name: str) -> tuple[list[str], str]:
    """获取指定 Provider 支持的模型列表 / Get supported models for a provider

    Args:
        name: Provider 名称 / Provider name

    Returns:
        (模型列表, 默认模型) / (model list, default model)

    Raises:
        ValueError: Provider 不在目录中 / Provider not in catalog
    """
    entry = PROVIDER_CATALOG.get(name)
    if entry is None:
        raise ValueError(
            f"Provider '{name}' 不在目录中 / not in catalog. "
            f"可用 / Available: {list(PROVIDER_CATALOG.keys())}"
        )
    return entry["supported_models"], entry["default_model"]


def get_providers_by_region(region: str) -> dict[str, dict[str, Any]]:
    """按区域筛选 Provider / Filter providers by region

    Args:
        region: 区域 ("cloud" / "local") / Region

    Returns:
        {provider_name: catalog_entry} / Provider dict matching region
    """
    return {
        name: info for name, info in PROVIDER_CATALOG.items()
        if info.get("region") == region
    }


def get_cloud_providers() -> dict[str, dict[str, Any]]:
    """获取云端服务商列表 / Get cloud providers"""
    return get_providers_by_region("cloud")


def get_local_providers() -> dict[str, dict[str, Any]]:
    """获取本地模型列表 / Get local model providers"""
    return get_providers_by_region("local")


def build_litellm_model_string(prefix: str, model: str) -> str:
    """构建 LiteLLM 模型字符串 / Build LiteLLM model string

    中文：LiteLLM 使用 "prefix/model" 格式路由到不同服务商。
         本地模型（如 ollama）直接使用 "ollama/model"。
    English: LiteLLM uses "prefix/model" format to route to different providers.
             Local models (e.g. ollama) use "ollama/model" directly.

    Args:
        prefix: LiteLLM 前缀（如 "glm"）/ LiteLLM prefix
        model: 模型名（如 "glm-5.2"）/ Model name

    Returns:
        LiteLLM 模型字符串（如 "glm/glm-5.2"）/ LiteLLM model string

    Examples:
        >>> build_litellm_model_string("glm", "glm-5.2")
        'glm/glm-5.2'
        >>> build_litellm_model_string("ollama", "qwen2.5:32b")
        'ollama/qwen2.5:32b'
    """
    # 如果 model 已包含 prefix/，直接返回 / If model already has prefix, return as-is
    if "/" in model:
        return model
    return f"{prefix}/{model}"
