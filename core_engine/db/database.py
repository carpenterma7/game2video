"""
core_engine.db.database - SQLite 数据库连接与表结构 / SQLite DB Connection & Schema

使用 aiosqlite 提供异步 SQLite 访问，自动建表与索引。
Provides async SQLite access via aiosqlite, auto-creating tables and indexes.

表结构 / Tables (见06文档第7章 / See chapter 7 of dev doc):
    - projects: 项目 / Projects
    - renders: 渲染任务 / Render tasks
    - cost_logs: 成本日志 / Cost logs
    - llm_calls: LLM 调用日志 / LLM call logs
    - assets: 资产索引 / Asset index (运行时从 manifest 加载)

设计要点 / Design notes:
    - 单文件 SQLite，零配置，适合单机 MVP / Single-file SQLite, zero-config, MVP-friendly
    - 全部异步（aiosqlite），与 FastAPI/asyncio 集成 / Fully async, integrates with FastAPI
    - 建表用 IF NOT EXISTS，可重复执行 / Uses IF NOT EXISTS, idempotent
    - 连接池：模块级单例连接，复用 / Module-level singleton connection, reused
"""

import asyncio
import aiosqlite
import logging
from typing import Any

from ..core.paths import get_database_path

logger = logging.getLogger(__name__)


# ============================================================================
# 建表 SQL / Schema SQL
# ============================================================================

# 项目表 / Projects table
# 中文：新增列 story/dimension/llm_roles/skill_config/asset_config 支持创作工作台
#       （故事线、2D/3D 维度、多 LLM 角色、技能配置、资产生成配置）
# English: Added columns story/dimension/llm_roles/skill_config/asset_config to support
#          the Studio workspace (storyline, 2D/3D dimension, multi-LLM roles, skill config, asset gen config)
SQL_CREATE_PROJECTS = """
CREATE TABLE IF NOT EXISTS projects (
    id TEXT PRIMARY KEY,
    name VARCHAR(200),
    prompt TEXT NOT NULL,
    template_id VARCHAR(100),
    content_graph TEXT,
    code_path TEXT,
    status VARCHAR(20) DEFAULT 'draft',
    created_at TEXT DEFAULT (datetime('now')),
    updated_at TEXT DEFAULT (datetime('now')),
    story TEXT,
    dimension VARCHAR(8) DEFAULT '3d',
    llm_roles TEXT,
    skill_config TEXT,
    asset_config TEXT,
    generated_code TEXT,
    story_options TEXT
);
"""

# 渲染任务表 / Renders table
SQL_CREATE_RENDERS = """
CREATE TABLE IF NOT EXISTS renders (
    id TEXT PRIMARY KEY,
    project_id TEXT REFERENCES projects(id) ON DELETE CASCADE,
    output_modes VARCHAR(50),
    resolution VARCHAR(20),
    fps INTEGER,
    status VARCHAR(20) DEFAULT 'queued',
    stage VARCHAR(20),
    progress REAL DEFAULT 0,
    video_path TEXT,
    game_path TEXT,
    play_url TEXT,
    cost_cny REAL,
    token_input INTEGER,
    token_output INTEGER,
    error_log TEXT,
    repair_attempts INTEGER DEFAULT 0,
    created_at TEXT DEFAULT (datetime('now')),
    completed_at TEXT
);
"""

# 成本日志表 / Cost logs table
SQL_CREATE_COST_LOGS = """
CREATE TABLE IF NOT EXISTS cost_logs (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    render_id TEXT REFERENCES renders(id),
    component VARCHAR(50),
    cost_cny REAL,
    detail TEXT,
    created_at TEXT DEFAULT (datetime('now'))
);
"""

# LLM 调用日志表 / LLM call logs table
SQL_CREATE_LLM_CALLS = """
CREATE TABLE IF NOT EXISTS llm_calls (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    render_id TEXT,
    provider VARCHAR(50),
    model VARCHAR(50),
    input_tokens INTEGER,
    output_tokens INTEGER,
    cost_cny REAL,
    duration_ms INTEGER,
    success INTEGER,
    created_at TEXT DEFAULT (datetime('now'))
);
"""

# 资产索引表（运行时缓存）/ Asset index table (runtime cache)
SQL_CREATE_ASSETS = """
CREATE TABLE IF NOT EXISTS assets (
    id TEXT PRIMARY KEY,
    type VARCHAR(50),
    format VARCHAR(20),
    path TEXT,
    tags TEXT,
    license VARCHAR(20) DEFAULT 'CC0',
    metadata TEXT
);
"""

# 索引 / Indexes
SQL_INDEXES = [
    "CREATE INDEX IF NOT EXISTS idx_projects_created ON projects(created_at DESC);",
    "CREATE INDEX IF NOT EXISTS idx_renders_project ON renders(project_id);",
    "CREATE INDEX IF NOT EXISTS idx_renders_status ON renders(status);",
    "CREATE INDEX IF NOT EXISTS idx_llm_calls_render ON llm_calls(render_id);",
    "CREATE INDEX IF NOT EXISTS idx_cost_logs_render ON cost_logs(render_id);",
]

# 全部建表语句 / All schema statements
SCHEMA_STATEMENTS = [
    SQL_CREATE_PROJECTS,
    SQL_CREATE_RENDERS,
    SQL_CREATE_COST_LOGS,
    SQL_CREATE_LLM_CALLS,
    SQL_CREATE_ASSETS,
] + SQL_INDEXES


# ============================================================================
# 幂等列迁移 / Idempotent Column Migrations
# ============================================================================
# 中文：旧库升级用 ALTER TABLE ADD COLUMN 补齐新列，新库由 CREATE TABLE 直接建全。
# English: Legacy DBs upgraded via ALTER TABLE ADD COLUMN; new DBs get columns from CREATE TABLE.
# 每项: (表, 列名, 列定义) / Each item: (table, column_name, column_definition)
PROJECT_COLUMN_MIGRATIONS: list[tuple[str, str, str]] = [
    ("projects", "story", "TEXT"),
    ("projects", "dimension", "VARCHAR(8) DEFAULT '3d'"),
    ("projects", "llm_roles", "TEXT"),
    ("projects", "skill_config", "TEXT"),
    ("projects", "asset_config", "TEXT"),
    ("projects", "generated_code", "TEXT"),
    ("projects", "story_options", "TEXT"),
]


async def column_exists(db: aiosqlite.Connection, table: str, column: str) -> bool:
    """检查表是否存在指定列 / Check whether a column exists in a table

    中文：用 PRAGMA table_info 查询列名，返回是否存在。
    English: Queries column names via PRAGMA table_info, returns existence.
    """
    cursor = await db.execute(f"PRAGMA table_info({table})")
    rows = await cursor.fetchall()
    # PRAGMA table_info 第 2 列为列名 / PRAGMA table_info column index 1 is the name
    return any(row[1] == column for row in rows)


async def _apply_column_migrations(db: aiosqlite.Connection) -> None:
    """对旧库执行幂等列迁移 / Apply idempotent column migrations to legacy DBs

    中文：遍历迁移清单，仅当列不存在时执行 ALTER TABLE ADD COLUMN。
    English: Iterates migration list, runs ALTER TABLE ADD COLUMN only when column missing.
    """
    for table, column, definition in PROJECT_COLUMN_MIGRATIONS:
        if not await column_exists(db, table, column):
            try:
                await db.execute(
                    f"ALTER TABLE {table} ADD COLUMN {column} {definition}"
                )
                logger.info(
                    f"列迁移 / Column migration: {table}.{column} 已添加 / added"
                )
            except Exception as e:
                # 列已存在或其他错误，跳过 / Column exists or other error, skip
                logger.warning(
                    f"列迁移失败 / Column migration failed {table}.{column}: {e}"
                )
    await db.commit()


# ============================================================================
# 连接管理 / Connection Management
# ============================================================================

# 模块级连接单例 / Module-level connection singleton
_db: aiosqlite.Connection | None = None
# 初始化锁，防止并发首次调用导致重复连接与连接泄漏
# Init lock, prevents concurrent first-calls from creating duplicate/leaked connections
_db_lock: asyncio.Lock = asyncio.Lock()


async def get_db() -> aiosqlite.Connection:
    """获取数据库连接（单例）/ Get database connection (singleton)

    首次调用时打开连接并初始化表结构。
    使用 asyncio.Lock + double-check 保护并发首次调用，避免重复建连与连接泄漏。
    Opens connection and initializes schema on first call.
    Uses asyncio.Lock + double-check to guard concurrent first calls, avoiding
    duplicate connections and connection leaks.

    Returns:
        aiosqlite.Connection 实例 / aiosqlite.Connection instance
    """
    global _db
    if _db is None:
        async with _db_lock:
            # double-check：拿到锁后再次确认，避免重复初始化
            # double-check: re-verify after acquiring lock to avoid duplicate init
            if _db is None:
                db_path = get_database_path()
                # 确保父目录存在 / Ensure parent directory exists
                db_path.parent.mkdir(parents=True, exist_ok=True)
                logger.info(f"打开数据库 / Opening database: {db_path}")
                _db = await aiosqlite.connect(str(db_path))
                # 开启外键约束 / Enable foreign keys
                await _db.execute("PRAGMA foreign_keys = ON;")
                # WAL 模式提升并发读 / WAL mode for better concurrent reads
                await _db.execute("PRAGMA journal_mode = WAL;")
                # 初始化表结构 / Initialize schema
                await init_db(_db)
    return _db


async def init_db(db: aiosqlite.Connection | None = None) -> None:
    """初始化数据库表结构 / Initialize database schema

    幂等：重复执行不会报错。Idempotent: safe to call multiple times.

    Args:
        db: 已有连接，None 则用单例 / Existing connection, None for singleton
    """
    conn = db or await get_db()
    for stmt in SCHEMA_STATEMENTS:
        await conn.execute(stmt)
    await conn.commit()
    # 对旧库执行幂等列迁移（补齐新列）/ Apply idempotent column migrations to legacy DBs
    await _apply_column_migrations(conn)
    logger.info("数据库表结构已初始化 / Database schema initialized")


async def close_db() -> None:
    """关闭数据库连接 / Close database connection"""
    global _db
    if _db is not None:
        await _db.close()
        _db = None
        logger.info("数据库连接已关闭 / Database connection closed")


# ============================================================================
# 通用查询辅助 / Generic Query Helpers
# ============================================================================

async def execute(sql: str, params: tuple = ()) -> int:
    """执行写操作（INSERT/UPDATE/DELETE），返回影响行数

    Execute a write operation (INSERT/UPDATE/DELETE), returns affected rows.
    """
    db = await get_db()
    cursor = await db.execute(sql, params)
    await db.commit()
    return cursor.rowcount


async def executemany(sql: str, params_list: list[tuple]) -> int:
    """批量执行写操作 / Execute batch write operation"""
    db = await get_db()
    cursor = await db.executemany(sql, params_list)
    await db.commit()
    return cursor.rowcount


async def fetchone(sql: str, params: tuple = ()) -> dict[str, Any] | None:
    """查询单行，返回 dict 或 None / Query single row, returns dict or None"""
    db = await get_db()
    db.row_factory = aiosqlite.Row
    cursor = await db.execute(sql, params)
    row = await cursor.fetchone()
    return dict(row) if row else None


async def fetchall(sql: str, params: tuple = ()) -> list[dict[str, Any]]:
    """查询多行，返回 dict 列表 / Query multiple rows, returns list of dicts"""
    db = await get_db()
    db.row_factory = aiosqlite.Row
    cursor = await db.execute(sql, params)
    rows = await cursor.fetchall()
    return [dict(row) for row in rows]
