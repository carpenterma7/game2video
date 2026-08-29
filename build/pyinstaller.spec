# -*- mode: python ; coding: utf-8 -*-
# ============================================================================
# PyInstaller 打包配置 / PyInstaller Packaging Spec
# ----------------------------------------------------------------------------
# 中文：将 Python 核心引擎打包成独立可执行文件，随 Electron 应用分发。
#      产出 game2video-engine 可执行文件，包含 FastAPI 服务 + 全部业务逻辑。
# English: Packages the Python core engine into a standalone executable,
#          distributed with the Electron app. Produces game2video-engine
#          binary containing the FastAPI server + all business logic.
#
# 用法 / Usage:
#   cd core_engine
#   pyinstaller ../build/pyinstaller.spec --distpath ../build/python-dist
#
# 产出 / Output:
#   build/python-dist/game2video-engine  (单文件可执行 / single-file executable)
#
# 体积估算 / Size estimate: ~60MB
# ============================================================================

import os
import sys
from PyInstaller.utils.hooks import collect_submodules, collect_data_files

# 项目根目录 / Project root (spec 文件在 build/ 下，故上溯一级)
PROJECT_ROOT = os.path.abspath(os.path.join(SPECPATH, os.pardir))
CORE_ENGINE = os.path.join(PROJECT_ROOT, 'core_engine')

block_cipher = None

# ----------------------------------------------------------------------------
# 隐式导入 / Hidden imports
# 中文：PyInstaller 静态分析无法检测的动态导入，需显式声明。
# English: Dynamic imports that PyInstaller's static analysis cannot detect.
# ----------------------------------------------------------------------------
hiddenimports = [
    # uvicorn lifespan / uvicorn 生命周期
    'uvicorn.lifespan.on',
    'uvicorn.lifespan.off',
    'uvicorn.protocols.http.auto',
    'uvicorn.protocols.websockets.auto',
    'uvicorn.loops.auto',
    # FastAPI / Starlette 路由 / routing
    'uvicorn.logging',
    # 数据库 / Database
    'aiosqlite',
    # LLM SDK
    'openai',
    'anthropic',
    # 数据模型 / Data models
    'pydantic',
    'pydantic._internal._validators',
    # TTS / edge-tts
    'edge_tts',
    # 模板/资产 / Templates & assets
    'core_engine.services.agent',
    'core_engine.services.template_manager',
    'core_engine.services.asset_manager',
    'core_engine.services.llm.manager',
    'core_engine.services.llm.glm_provider',
    'core_engine.services.llm.anthropic_provider',
    'core_engine.services.repair_loop',
    'core_engine.services.video_recorder',
    'core_engine.services.game_exporter',
    'core_engine.services.postprocess',
    'core_engine.services.tts',
    'core_engine.services.subtitle',
    'core_engine.services.godot_runner',
    'core_engine.api.middleware',
    'core_engine.api.projects',
    'core_engine.api.renders',
    'core_engine.api.assets',
    'core_engine.api.settings',
    'core_engine.api.templates',
]

# 收集子模块 / Collect submodules for packages with dynamic imports
hiddenimports += collect_submodules('core_engine')
hiddenimports += collect_submodules('sse_starlette')

# ----------------------------------------------------------------------------
# 数据文件 / Data files (非 .py 资源)
# 中文：将提示词、技能、模板、资产等非代码资源打包进可执行文件。
# English: Bundles non-code resources (prompts, skills, templates, assets).
# ----------------------------------------------------------------------------
datas = [
    # LLM 提示词模板 / LLM prompt templates
    (os.path.join(CORE_ENGINE, 'prompts'), 'prompts'),
    # i18n 翻译文件 / i18n locale files
    (os.path.join(CORE_ENGINE, 'locales'), 'locales'),
    # CC0 资产库 / CC0 asset library
    (os.path.join(PROJECT_ROOT, 'assets'), 'assets'),
    # 场景模板 / Scene templates
    (os.path.join(PROJECT_ROOT, 'godot-templates'), 'godot-templates'),
    # 默认配置 / Default config
    (os.path.join(PROJECT_ROOT, 'config.json'), '.'),
]

# 过滤不存在的源目录 / Filter out non-existent source dirs
datas = [(src, dst) for src, dst in datas if os.path.exists(src)]

# ----------------------------------------------------------------------------
# Analysis / 分析
# ----------------------------------------------------------------------------
a = Analysis(
    [os.path.join(CORE_ENGINE, 'server.py')],
    pathex=[PROJECT_ROOT, CORE_ENGINE],
    binaries=[],
    datas=datas,
    hiddenimports=hiddenimports,
    hookspath=[],
    hooksconfig={},
    runtime_hooks=[],
    excludes=[
        # 排除开发/测试依赖以减小体积 / Exclude dev/test deps to reduce size
        'pytest',
        'pytest_asyncio',
        'IPython',
        'matplotlib',
        'PIL',
    ],
    win_no_prefer_redirects=False,
    win_private_assemblies=False,
    cipher=block_cipher,
    noarchive=False,
)

pyz = PYZ(a.pure, a.zipped_data, cipher=block_cipher)

# ----------------------------------------------------------------------------
# EXE / 可执行文件
# 中文：console=True 保留控制台输出，便于调试 Python 引擎日志。
# English: console=True keeps console output for debugging engine logs.
# ----------------------------------------------------------------------------
exe = EXE(
    pyz,
    a.scripts,
    a.binaries,
    a.zipfiles,
    a.datas,
    [],
    name='game2video-engine',
    debug=False,
    bootloader_ignore_signals=False,
    strip=False,
    upx=True,                    # UPX 压缩减小体积 / UPX compress to reduce size
    upx_exclude=[],
    runtime_tmpdir=None,
    console=True,
    disable_windowed_traceback=False,
    target_arch=None,
    codesign_identity=None,
    entitlements_file=None,
)
