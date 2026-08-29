"""
core_engine.services.llm.roles - 多 LLM 角色映射 / Multi-LLM Role Mapping

中文：将不同任务（故事提示词生成、引擎代码编写、2D/3D 素材编排、图片生成）绑定到
     不同 LLM Provider，实现"多 LLM 协作"。每个角色独立配置，互不干扰。
English: Binds different tasks (story prompt generation, engine code writing,
         2D/3D asset orchestration, image generation) to different LLM providers,
         enabling "multi-LLM collaboration". Each role is configured independently.

角色定义 / Role definitions:
    - story_prompt: 根据故事线+资源条件+引擎接口，生成送给代码 LLM 的精炼提示词
                    Generate refined code-gen prompt from story + resources + engine API
    - engine_code:  写驱动引擎代码（Godot GDScript）/ Write engine code (Godot GDScript)
    - asset_2d:     生成 2D 素材（精灵/贴图）的提示词编排 / Orchestrate 2D asset prompts
    - asset_3d:     生成 3D 素材的提示词编排 / Orchestrate 3D asset prompts
    - image:        调用图片生成 API 产出实际图片 / Call image generation API to produce images

优先级 / Priority:
    项目级 llm_roles[role] > 全局 cfg.llm.roles[role] > cfg.llm.provider
    Project-level llm_roles[role] > global cfg.llm.roles[role] > cfg.llm.provider

用法 / Usage:
    from core_engine.services.llm.roles import get_role_provider, ROLE_ENGINE_CODE
    provider = get_role_provider(ROLE_ENGINE_CODE, project_roles={"engine_code": "glm"})
    resp = await provider.chat(messages)
"""

import logging
from typing import Any

from ...core.config import get_config
from .provider import LLMProvider

logger = logging.getLogger(__name__)


# ============================================================================
# 角色常量 / Role Constants
# ============================================================================

# 故事提示词 LLM：根据故事线生成精炼的代码生成提示词 / Story prompt LLM
ROLE_STORY_PROMPT = "story_prompt"

# 引擎代码 LLM：写驱动引擎代码（Godot GDScript）/ Engine code LLM
ROLE_ENGINE_CODE = "engine_code"

# 2D 素材编排 LLM：生成 2D 素材（精灵/贴图）的提示词 / 2D asset orchestration LLM
ROLE_ASSET_2D = "asset_2d"

# 3D 素材编排 LLM：生成 3D 素材的提示词 / 3D asset orchestration LLM
ROLE_ASSET_3D = "asset_3d"

# 图片生成 LLM：调用图片生成 API 产出实际图片 / Image generation LLM
ROLE_IMAGE = "image"

# 全部角色 / All roles（顺序即展示顺序 / order = display order）
ALL_ROLES: list[str] = [
    ROLE_STORY_PROMPT,
    ROLE_ENGINE_CODE,
    ROLE_ASSET_2D,
    ROLE_ASSET_3D,
    ROLE_IMAGE,
]

# 角色 → 双语描述 / Role → bilingual description
ROLE_DESCRIPTIONS: dict[str, dict[str, str]] = {
    ROLE_STORY_PROMPT: {
        "zh": "故事提示词 LLM：根据故事线+资源条件+引擎接口，生成精炼的代码生成提示词",
        "en": "Story prompt LLM: generate refined code-gen prompt from story + resources + engine API",
    },
    ROLE_ENGINE_CODE: {
        "zh": "引擎代码 LLM：写驱动引擎代码（Godot GDScript）",
        "en": "Engine code LLM: write engine code (Godot GDScript)",
    },
    ROLE_ASSET_2D: {
        "zh": "2D 素材 LLM：编排 2D 素材（精灵/贴图）的生成提示词",
        "en": "2D asset LLM: orchestrate 2D asset (sprite/texture) generation prompts",
    },
    ROLE_ASSET_3D: {
        "zh": "3D 素材 LLM：编排 3D 素材的生成提示词",
        "en": "3D asset LLM: orchestrate 3D asset generation prompts",
    },
    ROLE_IMAGE: {
        "zh": "图片生成 LLM：调用图片生成 API 产出实际图片",
        "en": "Image generation LLM: call image generation API to produce images",
    },
}


# ============================================================================
# 角色解析 / Role Resolution
# ============================================================================

def resolve_role_provider_name(
    role: str,
    project_roles: dict[str, str] | None = None,
) -> str:
    """解析角色对应的 Provider 名称 / Resolve provider name for a role

    中文：按优先级解析角色 → Provider 名称。
         1. project_roles[role]（项目级覆盖）/ Project-level override
         2. cfg.llm.roles[role]（全局角色映射）/ Global role mapping
         3. cfg.llm.provider（默认活跃 Provider）/ Default active provider
    English: Resolves role → provider name by priority.
             1. project_roles[role] (project-level override)
             2. cfg.llm.roles[role] (global role mapping)
             3. cfg.llm.provider (default active provider)

    Args:
        role: 角色键（见 ALL_ROLES）/ Role key (see ALL_ROLES)
        project_roles: 项目级角色映射，None 则仅用全局 / Project-level mapping, None for global only

    Returns:
        Provider 名称（如 "glm_coding"）/ Provider name (e.g. "glm_coding")
    """
    # 1. 项目级覆盖 / Project-level override
    if project_roles and role in project_roles and project_roles[role]:
        return project_roles[role]

    # 2. 全局角色映射 / Global role mapping
    cfg = get_config()
    if role in cfg.llm.roles and cfg.llm.roles[role]:
        return cfg.llm.roles[role]

    # 3. 默认活跃 Provider / Default active provider
    return cfg.llm.provider


def get_role_provider(
    role: str,
    project_roles: dict[str, str] | None = None,
) -> LLMProvider:
    """获取角色对应的 LLM Provider（带成本追踪）/ Get LLM provider for a role (with cost tracking)

    中文：解析角色 → Provider 名称，复用 manager.get_provider(name) 获取实例。
         实例已包装 CostTrackingProxy，调用成本自动归因到当前 render_id。
    English: Resolves role → provider name, reuses manager.get_provider(name) to get instance.
             Instance is wrapped with CostTrackingProxy; call costs auto-attribute to current render_id.

    Args:
        role: 角色键 / Role key
        project_roles: 项目级角色映射 / Project-level mapping

    Returns:
        LLMProvider 实例（带成本追踪）/ LLMProvider instance (with cost tracking)
    """
    # 延迟导入避免循环依赖 / Lazy import to avoid circular dependency
    from .manager import get_provider

    provider_name = resolve_role_provider_name(role, project_roles)
    return get_provider(provider_name)


def get_all_roles_mapping(project_roles: dict[str, str] | None = None) -> dict[str, str]:
    """获取全部角色的当前映射 / Get current mapping for all roles

    中文：返回每个角色解析后的 Provider 名称，供前端展示与确认。
    English: Returns resolved provider name for each role, for frontend display/confirmation.

    Args:
        project_roles: 项目级覆盖，None 则仅全局 / Project-level override, None for global only

    Returns:
        {role: provider_name} 字典 / Dict of {role: provider_name}
    """
    return {role: resolve_role_provider_name(role, project_roles) for role in ALL_ROLES}


def get_roles_description() -> list[dict[str, Any]]:
    """获取角色定义列表（供前端展示）/ Get role definition list for frontend display

    Returns:
        [{key, zh, en}, ...] 按展示顺序 / In display order
    """
    return [
        {
            "key": role,
            "zh": ROLE_DESCRIPTIONS[role]["zh"],
            "en": ROLE_DESCRIPTIONS[role]["en"],
        }
        for role in ALL_ROLES
    ]
