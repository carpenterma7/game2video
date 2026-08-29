"""
core_engine.schemas - 核心数据结构定义 / Core Data Schema Definitions

定义系统中所有跨模块共享的数据模型（Pydantic）。
Defines all cross-module shared data models (Pydantic).

模块结构 / Module structure:
    - content_graph.py:  内容图谱（故事板中间表示）/ Content Graph (storyboard IR)
"""

from .content_graph import (
    Vec3,
    Action,
    CameraSpec,
    Scene,
    ContentGraph,
)

__all__ = [
    "Vec3",
    "Action",
    "CameraSpec",
    "Scene",
    "ContentGraph",
]
