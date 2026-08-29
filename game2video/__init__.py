"""
game2video - AI驱动游戏引擎互动内容生成系统 / AI-Driven Game Engine Content Generation

用法示例 / Usage examples:

    # Python SDK / Python SDK
    from game2video import Client, ClientSync, models

    # 异步嵌入式 / Async embedded mode
    async with Client.embedded() as client:
        result = await client.generate(models.GenerateRequest(prompt="太阳系"))

    # 同步嵌入式 / Sync embedded mode
    client = ClientSync.embedded()
    result = client.generate(models.GenerateRequest(prompt="solar system"))

    # CLI / Command line
    # $ g2v generate "太阳系" -t education/solar_system
    # $ g2v generate "solar system" --lang en
"""

__version__ = "0.1.0"

from .models import (
    GenerateRequest,
    GenerateResult,
    ProgressEvent,
    RenderStatus,
    Project,
    Asset,
    Template,
)
from .exceptions import (
    Game2VideoError,
    ConfigError,
    LLMError,
    GodotError,
    TimeoutError,
    NetworkError,
    AssetError,
    TemplateError,
    CancelledError,
)
from .client import BaseClient, EmbeddedClient, RemoteClient, Client, ClientSync

__all__ = [
    # 客户端 / Clients
    "Client",
    "ClientSync",
    "BaseClient",
    "EmbeddedClient",
    "RemoteClient",
    # 数据模型 / Data models
    "GenerateRequest",
    "GenerateResult",
    "ProgressEvent",
    "RenderStatus",
    "Project",
    "Asset",
    "Template",
    # 异常 / Exceptions
    "Game2VideoError",
    "ConfigError",
    "LLMError",
    "GodotError",
    "TimeoutError",
    "NetworkError",
    "AssetError",
    "TemplateError",
    "CancelledError",
]
