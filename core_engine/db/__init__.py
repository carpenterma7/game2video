"""
core_engine.db - 数据库层 / Database Layer

SQLite 异步数据访问，提供项目/渲染/成本/LLM调用日志的持久化。
Async SQLite data access, providing persistence for projects/renders/costs/LLM call logs.

中文：本包封装 aiosqlite，自动建表（见第7章 schema），并提供仓储函数。
English: This package wraps aiosqlite, auto-creates tables (chapter 7 schema),
         and provides repository functions.
"""

# 连接管理 / Connection management
from .database import (
    get_db,
    init_db,
    close_db,
    execute,
    fetchone,
    fetchall,
)

# 项目仓储 / Project repository
from .repositories import (
    create_project,
    get_project,
    update_project,
    list_projects,
    delete_project,
)

# 渲染任务仓储 / Render repository
from .repositories import (
    create_render,
    get_render,
    update_render,
    list_renders,
)

# LLM 调用日志 / LLM call logs
from .repositories import (
    log_llm_call,
    get_llm_calls,
    log_cost,
    get_cost_summary,
)

__all__ = [
    # 连接 / Connection
    "get_db", "init_db", "close_db", "execute", "fetchone", "fetchall",
    # 项目 / Projects
    "create_project", "get_project", "update_project", "list_projects", "delete_project",
    # 渲染 / Renders
    "create_render", "get_render", "update_render", "list_renders",
    # 日志 / Logs
    "log_llm_call", "get_llm_calls", "log_cost", "get_cost_summary",
]
