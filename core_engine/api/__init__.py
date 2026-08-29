"""
core_engine.api - FastAPI HTTP 接口层 / HTTP API Layer

提供 REST API 与 SSE 进度推送，供 Electron 前端和 CLI remote 模式调用。
Provides REST API and SSE progress streaming for Electron frontend and CLI remote mode.

子模块 / Submodules:
    - middleware:  i18n 中间件与错误响应 / i18n middleware & error response
    - projects:    项目 CRUD / Project CRUD
    - renders:     渲染任务与 SSE / Render tasks & SSE
    - assets:      资产检索 / Asset search
    - settings:    配置管理 / Settings management
    - templates:   场景模板 / Scene templates
    - resources:   资源管理（Runtime+Asset 下载与自定义资产）/ Resource management
    - tts:         TTS 引擎管理与旁白编辑 / TTS engine management & narration editing
    - skills:      Skill 管理 CRUD / Skill management CRUD
    - generation:  资产生成（图片生成 + 需求预览）/ Asset generation (image gen + requirement preview)
"""

# 路由模块 / Router modules
from . import middleware, projects, renders, assets, settings, templates, resources, tts, skills, generation

__all__ = ["middleware", "projects", "renders", "assets", "settings", "templates", "resources", "tts", "skills", "generation"]
