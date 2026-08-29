"""
core_engine.services.generation.orchestrator - 素材编排器 / Asset Orchestrator

中文：零素材架构下，所有素材均为代码化素材（Code Asset）。
     编排器根据 Pass 1 产出的 asset_requirements 清单匹配现有代码素材；
     未匹配的需求回退为程序化生成提示（由代码生成 LLM 用 SurfaceTool/
     ArrayMesh、Shader 或 _draw() 现场编写），不再有文件类素材下载/生成。
English: Under the zero-material architecture every asset is a code asset.
         The orchestrator matches asset_requirements from Pass 1 against
         existing code assets; unmatched requirements fall back to on-the-fly
         procedural generation by the code-gen LLM (SurfaceTool/ArrayMesh,
         Shader or _draw()), with no file-based asset downloads/generation.
"""

import logging
from typing import Any, Callable

from ..asset_manager import get_asset_manager

logger = logging.getLogger(__name__)


class AssetGenerationOrchestrator:
    """素材编排器 / Asset Orchestrator

    中文：根据资产需求清单，决定每个素材如何获取：
         1. 匹配现有代码素材（按名称/描述检索）
         2. 未匹配 → 程序化回退（提示 LLM 现场生成代码）
    English: Decides how to obtain each asset:
             1. Match an existing code asset (search by name/description)
             2. No match → procedural fallback (LLM generates code on the fly)
    """

    async def fulfill(
        self,
        requirements: list[dict[str, Any]],
        asset_config: dict[str, Any] | None = None,
        project_roles: dict[str, str] | None = None,
        progress_cb: Callable[[str, float], None] | None = None,
    ) -> list[dict[str, Any]]:
        """满足资产需求清单 / Fulfill asset requirements list

        Args:
            requirements: 资产需求清单 [{kind, name, desc, prompt}, ...]
            asset_config: 保留参数（兼容旧调用方）/ Kept for caller compatibility
            project_roles: 保留参数（兼容旧调用方）/ Kept for caller compatibility
            progress_cb: 进度回调 (message, progress) / Progress callback

        Returns:
            满足结果列表 [{name, asset_id, source, code_type}, ...]
        """
        am = get_asset_manager()
        am._ensure_loaded()
        results: list[dict[str, Any]] = []

        total = len(requirements) if requirements else 0
        for idx, req in enumerate(requirements or []):
            name = req.get("name", f"asset_{idx}")
            desc = req.get("desc", req.get("prompt", name))

            if progress_cb:
                progress_cb(f"处理素材 {name} / Processing asset {name}", (idx + 1) / max(total, 1))

            # 1. 匹配现有代码素材 / Match an existing code asset
            existing = am.search(f"{name} {desc}", limit=1)
            if existing:
                asset = existing[0]
                results.append({
                    "name": name,
                    "asset_id": asset.get("id"),
                    "source": "existing",
                    "code_type": asset.get("code_type", ""),
                })
                logger.debug(
                    f"素材 {name} 命中现有代码素材 / Asset {name} matched existing: "
                    f"{asset.get('id')}"
                )
                continue

            # 2. 程序化回退：由代码生成 LLM 现场编写生成代码
            # Procedural fallback: the code-gen LLM writes generation code on the fly
            proc_id = f"procedural_{name}"
            results.append({
                "name": name,
                "asset_id": proc_id,
                "source": "procedural",
                "code_type": "gdscript_procedural",
            })
            logger.info(f"素材 {name} 使用程序化回退 / Asset {name} uses procedural fallback")

        if progress_cb:
            progress_cb("素材处理完成 / Assets processed", 1.0)
        return results
