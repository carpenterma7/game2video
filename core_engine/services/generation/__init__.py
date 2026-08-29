"""
core_engine.services.generation - 素材编排模块 / Asset Orchestration Module

中文：零素材架构下，本包仅保留素材编排器（AssetGenerationOrchestrator），
     用于将 Pass 1 的资产需求匹配到现有代码化素材。原图片/3D 文件生成
     Provider 已随"零素材"重构移除。
English: Under the zero-material architecture this package keeps only the
         asset orchestrator, matching Pass 1 asset requirements to existing
         code assets. The former image/3D file generation providers were
         removed with the zero-material refactor.

公共接口 / Public interface:
    AssetGenerationOrchestrator — 素材编排器 / Asset orchestrator
"""

from .orchestrator import AssetGenerationOrchestrator

__all__ = [
    "AssetGenerationOrchestrator",
]
