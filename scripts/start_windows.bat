@echo off
chcp 65001 >nul 2>&1
REM ============================================================================
REM scripts/start_windows.bat - Windows 一键启动脚本 / Windows One-Click Launcher
REM ----------------------------------------------------------------------------
REM 中文：双击或命令行执行即可启动 game2video 完整应用。
REM      面向"整合包"分发场景：用户下载 zip 解压后，双击本脚本即用。
REM
REM 使用方式 / Usage:
REM   1. 双击 start_windows.bat
REM   2. 或命令行：scripts\start_windows.bat
REM
REM 前置条件 / Prerequisites:
REM   - Windows 10/11 (x64)
REM   - Python 3.11+（或本整合包内嵌的 Python）
REM   - Godot 4.4.1（脚本会自动下载到 runtimes\）
REM   - FFmpeg（脚本会自动下载到 runtimes\）
REM ============================================================================

setlocal enabledelayedexpansion

REM ---- 切换到项目根目录 / cd to project root ----
REM 脚本在 scripts\ 下，需要回到上一级
cd /d "%~dp0\.."

echo.
echo ============================================================
echo   game2video 启动中 / Starting game2video...
echo   项目根目录 / Project root: %CD%
echo ============================================================
echo.

REM ---- 1. 检测 Python / Detect Python ----
echo [STEP] 1/5 检测 Python 环境 / Detecting Python...

REM 优先使用内嵌 .venv（整合包场景）/ Prefer embedded .venv (bundle scenario)
set "PYTHON="

if exist "%CD%\.venv\Scripts\python.exe" (
    echo [INFO] 发现内嵌虚拟环境 / Found embedded venv
    call "%CD%\.venv\Scripts\activate.bat"
    set "PYTHON=python"
) else (
    where python >nul 2>&1
    if !errorlevel! equ 0 (
        set "PYTHON=python"
    ) else (
        where python3 >nul 2>&1
        if !errorlevel! equ 0 (
            set "PYTHON=python3"
        ) else (
            echo [ERROR] 未找到 Python！请安装 Python 3.11+
            echo [ERROR] Python not found! Install Python 3.11+
            echo         下载 / Download: https://www.python.org/downloads/
            pause
            exit /b 1
        )
    )
)

REM 验证 Python 版本 / Verify Python version
%PYTHON% -c "import sys; exit(0 if sys.version_info >= (3, 11) else 1)" 2>nul
if !errorlevel! neq 0 (
    echo [ERROR] Python 版本过低，需要 3.11+
    echo [ERROR] Python version too low, requires 3.11+
    pause
    exit /b 1
)

for /f "tokens=*" %%v in ('%PYTHON% --version 2^>^&1') do set "PY_VERSION=%%v"
echo [INFO] ✓ %PY_VERSION% ^(%PYTHON%^)

REM ---- 2. 检测并安装依赖 / Detect & install dependencies ----
echo [STEP] 2/5 检测依赖 / Checking dependencies...

%PYTHON% -c "import fastapi, uvicorn, typer" >nul 2>&1
if !errorlevel! neq 0 (
    echo [WARN] 首次运行，正在安装 Python 依赖（约 2-5 分钟）...
    echo [WARN] First run, installing Python dependencies ~2-5 min...

    if not exist "%CD%\.venv" (
        echo [INFO] 创建虚拟环境 / Creating virtual environment...
        %PYTHON% -m venv "%CD%\.venv"
        call "%CD%\.venv\Scripts\activate.bat"
        set "PYTHON=python"
    )

    %PYTHON% -m pip install --upgrade pip
    %PYTHON% -m pip install -e "%CD%"
    if !errorlevel! neq 0 (
        echo [ERROR] Python 依赖安装失败 / Python deps install failed
        pause
        exit /b 1
    )
    echo [INFO] ✓ Python 依赖安装完成 / Python dependencies installed
) else (
    echo [INFO] ✓ Python 依赖已就绪 / Python dependencies ready
)

REM ---- 3. 检测 Godot 运行时 / Detect Godot runtime ----
echo [STEP] 3/5 检测 Godot 引擎 / Detecting Godot engine...

if exist "%CD%\runtimes\godot\godot.exe" (
    echo [INFO] ✓ Godot 已存在 / Godot exists
) else (
    echo [WARN] Godot 未找到，正在下载（约 200MB）...
    echo [WARN] Godot not found, downloading ~200MB...
    %PYTHON% "%CD%\scripts\download_runtimes.py" --godot
    if !errorlevel! neq 0 (
        echo [ERROR] Godot 下载失败 / Godot download failed
        echo         请手动下载 Godot 4.4.1 到 runtimes\godot\
    )
)

REM ---- 4. 检测 FFmpeg / Detect FFmpeg ----
echo [STEP] 4/5 检测 FFmpeg / Detecting FFmpeg...

if exist "%CD%\runtimes\ffmpeg\ffmpeg.exe" (
    echo [INFO] ✓ FFmpeg 已存在 / FFmpeg exists
) else (
    echo [WARN] FFmpeg 未找到，正在下载（约 100MB）...
    echo [WARN] FFmpeg not found, downloading ~100MB...
    %PYTHON% "%CD%\scripts\download_runtimes.py" --ffmpeg
    if !errorlevel! neq 0 (
        echo [ERROR] FFmpeg 下载失败 / FFmpeg download failed
    )
)

REM ---- 5. 启动服务 / Start services ----
echo [STEP] 5/5 启动 game2video / Starting game2video...
echo.

REM 中文：启动 FastAPI 核心引擎（端口 7878）
REM English: Start FastAPI core engine (port 7878)
echo [INFO] 启动核心引擎（FastAPI @ :7878）/ Starting core engine...

REM 优先尝试启动 Electron 前端（如已构建）/ Prefer Electron frontend if built
if exist "%CD%\frontend\node_modules\.bin\electron.cmd" (
    if exist "%CD%\frontend\out\index.html" (
        echo [INFO] 检测到前端已构建，启动 Electron 桌面应用 / Frontend built, launching Electron
        start "game2video Backend" /min %PYTHON% -m uvicorn core_engine.server:app --host 127.0.0.1 --port 7878 --log-level info

        REM 等待后端就绪 / Wait for backend ready
        echo [INFO] 等待后端就绪 / Waiting for backend ready...
        set /a WAIT_COUNT=0
        :WAIT_LOOP
        timeout /t 1 /nobreak >nul
        set /a WAIT_COUNT+=1
        powershell -Command "try { (Invoke-WebRequest -Uri 'http://127.0.0.1:7878/api/health' -UseBasicParsing -TimeoutSec 2).Content } catch { exit 1 }" >nul 2>&1
        if !errorlevel! equ 0 (
            echo [INFO] ✓ 后端已就绪 / Backend ready
            goto BACKEND_READY
        )
        if !WAIT_COUNT! lss 30 goto WAIT_LOOP
        echo [WARN] 后端启动超时 / Backend startup timeout

        :BACKEND_READY
        pushd "%CD%\frontend"
        start "" npx electron .
        popd
        echo.
        echo ============================================================
        echo   ✓ game2video 已启动 / game2video started
        echo   关闭本窗口不会退出应用，需在系统托盘退出 Electron。
        echo   Closing this window won't exit app; use tray to quit Electron.
        echo ============================================================
        echo.
        pause
        exit /b 0
    )
)

REM 无 Electron，启动 Web 模式 / No Electron, start Web mode
echo [WARN] 前端未构建或未安装，启动 Web 模式 / Frontend not built, starting Web mode
echo [INFO] 访问 / Visit: http://127.0.0.1:7878
echo.
%PYTHON% -m uvicorn core_engine.server:app --host 127.0.0.1 --port 7878 --log-level info
