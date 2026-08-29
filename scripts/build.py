#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
build.py - game2video 一键构建脚本 / One-click Build Script
============================================================
中文：编排完整的打包流程：Python 引擎打包 → 前端构建 → Electron 打包。
     支持分步执行（仅 Python / 仅前端 / 完整）与跨平台。
English: Orchestrates the full packaging pipeline:
         Python engine → frontend build → Electron packaging.
         Supports step-by-step execution and cross-platform.

用法 / Usage:
    python scripts/build.py --python          # 仅打包 Python 引擎 / Python only
    python scripts/build.py --frontend        # 仅构建前端 / Frontend only
    python scripts/build.py --electron mac     # 仅打包 Electron (mac/win/linux) / Electron only
    python scripts/build.py --all mac          # 完整构建 / Full build
    python scripts/build.py --prepare         # 准备 Godot/FFmpeg 运行时 / Prepare runtimes

前置条件 / Prerequisites:
    - Python 3.11+ 且已 pip install pyinstaller
    - Node.js 20+ 且 cd frontend && npm install
    - Godot/FFmpeg 运行时由 --prepare 自动下载到 runtimes/（无需手动准备）
      Godot/FFmpeg runtimes auto-downloaded to runtimes/ by --prepare (no manual setup)
"""

import argparse
import os
import platform
import shutil
import subprocess
import sys
from pathlib import Path

# 项目根目录 / Project root
PROJECT_ROOT = Path(__file__).resolve().parent.parent
BUILD_DIR = PROJECT_ROOT / "build"
FRONTEND_DIR = PROJECT_ROOT / "frontend"


def run(cmd: list[str], cwd: Path | None = None, check: bool = True) -> int:
    """运行命令并实时输出 / Run command with live output.

    Args:
        cmd: 命令列表 / Command list
        cwd: 工作目录 / Working directory
        check: 失败时抛异常 / Raise on failure
    Returns:
        退出码 / Exit code
    """
    print(f"\n$ {' '.join(cmd)}  (cwd={cwd or PROJECT_ROOT})")
    result = subprocess.run(cmd, cwd=str(cwd) if cwd else None)
    if check and result.returncode != 0:
        raise SystemExit(f"命令失败 / Command failed (exit {result.returncode}): {' '.join(cmd)}")
    return result.returncode


def build_python() -> None:
    """打包 Python 核心引擎 / Package Python core engine.

    中文：用 PyInstaller 将 core_engine 打包成单文件可执行程序。
    English: Uses PyInstaller to bundle core_engine into a single executable.
    """
    print("\n" + "=" * 70)
    print("步骤 1：打包 Python 核心引擎 / Step 1: Package Python engine")
    print("=" * 70)

    # 检查 PyInstaller / Check PyInstaller
    try:
        import PyInstaller  # noqa: F401
    except ImportError:
        print("安装 PyInstaller... / Installing PyInstaller...")
        run([sys.executable, "-m", "pip", "install", "pyinstaller"])

    # 确保输出目录存在 / Ensure output dir exists
    python_dist = BUILD_DIR / "python-dist"
    python_dist.mkdir(parents=True, exist_ok=True)

    # 运行 PyInstaller / Run PyInstaller
    run([
        sys.executable, "-m", "PyInstaller",
        str(BUILD_DIR / "pyinstaller.spec"),
        "--distpath", str(python_dist),
        "--workpath", str(BUILD_DIR / "pyinstaller-work"),
        "--noconfirm",
        "--clean",
    ], cwd=PROJECT_ROOT)

    # 验证产出 / Verify output
    exe_name = "game2video-engine.exe" if platform.system() == "Windows" else "game2video-engine"
    exe_path = python_dist / exe_name
    if exe_path.exists():
        size_mb = exe_path.stat().st_size / (1024 * 1024)
        print(f"✓ Python 引擎打包成功 / Python engine packaged: {exe_path} ({size_mb:.1f}MB)")
    else:
        print(f"⚠  未找到产出 / Output not found: {exe_path}")


def build_frontend() -> None:
    """构建前端 Vite 产物 / Build frontend Vite output.

    中文：编译 TypeScript + React，产出静态文件到 frontend/out/。
    English: Compiles TypeScript + React, outputs static files to frontend/out/.
    """
    print("\n" + "=" * 70)
    print("步骤 2：构建前端 / Step 2: Build frontend")
    print("=" * 70)

    if not (FRONTEND_DIR / "node_modules").exists():
        print("安装前端依赖... / Installing frontend deps...")
        run(["npm", "install"], cwd=FRONTEND_DIR)

    # Vite 构建 / Vite build
    run(["npm", "run", "build"], cwd=FRONTEND_DIR)

    out_dir = FRONTEND_DIR / "out"
    if out_dir.exists():
        files = list(out_dir.rglob("*"))
        print(f"✓ 前端构建成功 / Frontend built: {len(files)} files in {out_dir}")
    else:
        print(f"⚠  前端产出目录不存在 / Frontend output dir missing: {out_dir}")


def build_electron(platform_target: str) -> None:
    """打包 Electron 应用 / Package Electron app.

    Args:
        platform_target: 目标平台 mac/win/linux / Target platform
    """
    print("\n" + "=" * 70)
    print(f"步骤 3：打包 Electron ({platform_target}) / Step 3: Package Electron")
    print("=" * 70)

    # 检查内置运行时是否就绪，缺失则自动下载 / Ensure bundled runtimes exist
    if not _runtimes_ready():
        print("内置运行时缺失，自动下载... / Bundled runtimes missing, downloading...")
        prepare_runtimes()

    # 检查 Python 引擎是否已打包 / Check Python engine packaged
    python_dist = BUILD_DIR / "python-dist"
    if not python_dist.exists() or not any(python_dist.iterdir()):
        print("Python 引擎未打包，先执行 Python 打包... / Python engine not packaged, building...")
        build_python()

    script_map = {"mac": "build:mac", "win": "build:win", "linux": "build:linux"}
    script = script_map.get(platform_target)
    if not script:
        raise SystemExit(f"未知平台 / Unknown platform: {platform_target} (mac/win/linux)")

    run(["npm", "run", script], cwd=FRONTEND_DIR)

    dist_dir = PROJECT_ROOT / "dist"
    print(f"\n✓ Electron 打包完成 / Electron packaging done")
    if dist_dir.exists():
        artifacts = [f.name for f in dist_dir.iterdir() if f.is_file()]
        print(f"  产出 / Artifacts ({dist_dir}): {artifacts}")


def prepare_runtimes() -> None:
    """准备 Godot 与 FFmpeg 运行时 / Prepare Godot & FFmpeg runtimes.

    中文：调用 download_runtimes.py 自动下载 Godot 4.4.1 与 FFmpeg(+ffprobe)
         到项目根 runtimes/ 目录（针对当前平台）。打包时由 electron-builder
         复制进安装包，实现自包含分发，用户无需手动安装。
    English: Invokes download_runtimes.py to auto-download Godot 4.4.1 and
             FFmpeg(+ffprobe) into the project-root runtimes/ directory (for the
             current platform). electron-builder bundles them into the installer
             for self-contained distribution; users need no manual installs.
    """
    print("\n" + "=" * 70)
    print("准备运行时 / Prepare runtimes")
    print("=" * 70)

    downloader = PROJECT_ROOT / "scripts" / "download_runtimes.py"
    run([sys.executable, str(downloader)], cwd=PROJECT_ROOT)


def _runtimes_ready() -> bool:
    """检查内置运行时是否已就绪 / Check if bundled runtimes are ready

    中文：检查 runtimes/godot 与 runtimes/ffmpeg 下是否存在当前平台的二进制。
    English: Checks runtimes/godot and runtimes/ffmpeg for current-platform binaries.
    """
    exe_suffix = ".exe" if platform.system() == "Windows" else ""
    godot = PROJECT_ROOT / "runtimes" / "godot" / f"godot{exe_suffix}"
    ffmpeg = PROJECT_ROOT / "runtimes" / "ffmpeg" / f"ffmpeg{exe_suffix}"
    return godot.is_file() and ffmpeg.is_file()


def main() -> None:
    """主入口 / Main entry."""
    parser = argparse.ArgumentParser(
        description="game2video 一键构建脚本 / game2video build script",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog="""
示例 / Examples:
  python scripts/build.py --python           # 仅打包 Python 引擎
  python scripts/build.py --frontend         # 仅构建前端
  python scripts/build.py --electron mac      # 仅打包 Electron (macOS)
  python scripts/build.py --all mac           # 完整构建 (macOS)
  python scripts/build.py --prepare          # 准备运行时
        """,
    )
    parser.add_argument("--python", action="store_true", help="仅打包 Python 引擎 / Python engine only")
    parser.add_argument("--frontend", action="store_true", help="仅构建前端 / Frontend only")
    parser.add_argument("--electron", type=str, choices=["mac", "win", "linux"],
                        help="仅打包 Electron / Electron only (mac/win/linux)")
    parser.add_argument("--all", type=str, choices=["mac", "win", "linux"],
                        help="完整构建 / Full build (mac/win/linux)")
    parser.add_argument("--prepare", action="store_true",
                        help="准备 Godot/FFmpeg 运行时 / Prepare runtimes")
    args = parser.parse_args()

    if args.prepare:
        prepare_runtimes()
        return

    if args.python:
        build_python()
        return

    if args.frontend:
        build_frontend()
        return

    if args.electron:
        build_electron(args.electron)
        return

    if args.all:
        build_python()
        build_frontend()
        build_electron(args.all)
        print("\n" + "=" * 70)
        print("✓ 完整构建完成 / Full build complete")
        print(f"  产出目录 / Output: {PROJECT_ROOT / 'dist'}")
        print("=" * 70)
        return

    parser.print_help()


if __name__ == "__main__":
    main()
