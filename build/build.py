#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
build/build.py - 统一构建脚本 / Unified Build Script

中文：交互式菜单选择完整版或轻量版构建，调用 electron-builder。
     完整版：打包 Godot/FFmpeg 运行时 + CC0 资产 + 模板（~490MB）。
     轻量版：仅打包 Python 引擎，用户安装后自行下载运行时和资产（~210MB）。
English: Interactive menu to select full or lite build, invokes electron-builder.
         Full: bundles Godot/FFmpeg runtimes + CC0 assets + templates (~490MB).
         Lite: bundles Python engine only; user downloads runtimes/assets after install (~210MB).

用法 / Usage:
    python build/build.py
"""

import subprocess
import sys
from pathlib import Path

# 项目根目录 / Project root
PROJECT_ROOT = Path(__file__).resolve().parent.parent
# 前端目录 / Frontend directory
FRONTEND_DIR = PROJECT_ROOT / "frontend"


def build_full(platform_name: str) -> int:
    """完整版构建 / Full build

    中文：使用 electron-builder.yml，打包所有运行时和资产。
    English: Uses electron-builder.yml, bundles all runtimes and assets.
    """
    cmd = ["npm", "run", f"build:{platform_name}"]
    print(f"[build.py] 完整版构建 / Full build: {' '.join(cmd)}")
    return subprocess.call(cmd, cwd=str(FRONTEND_DIR))


def build_lite(platform_name: str) -> int:
    """轻量版构建 / Lite build

    中文：使用 electron-builder.lite.yml，不含运行时和资产。
    English: Uses electron-builder.lite.yml, excludes runtimes and assets.
    """
    cmd = ["npm", "run", f"build:{platform_name}:lite"]
    print(f"[build.py] 轻量版构建 / Lite build: {' '.join(cmd)}")
    return subprocess.call(cmd, cwd=str(FRONTEND_DIR))


def detect_platform() -> str:
    """检测当前平台 / Detect current platform

    Returns:
        "mac" | "win" | "linux"
    """
    import platform
    system = platform.system()
    if system == "Darwin":
        return "mac"
    elif system == "Windows":
        return "win"
    else:
        return "linux"


def main() -> int:
    """主入口 / Main entry

    中文：显示交互式菜单，选择构建版本和平台。
    English: Shows interactive menu to select build version and platform.
    """
    print("=" * 60)
    print("  game2video 构建脚本 / Build Script")
    print("=" * 60)
    print()
    print("  选择构建版本 / Select build version:")
    print("    1. 完整版 / Full    (含 Godot/FFmpeg/资产/模板, ~490MB)")
    print("    2. 轻量版 / Lite    (仅 Python 引擎, ~210MB, 用户自行下载运行时)")
    print("    3. 两者都构建 / Both (先完整版后轻量版)")
    print("    0. 退出 / Exit")
    print()

    try:
        choice = input("  请选择 / Select [1-3, 0=exit]: ").strip()
    except (EOFError, KeyboardInterrupt):
        print("\n已取消 / Cancelled")
        return 0

    if choice == "0":
        print("已退出 / Exited")
        return 0

    if choice not in ("1", "2", "3"):
        print(f"无效选择 / Invalid choice: {choice}")
        return 1

    # 平台选择 / Platform selection
    detected = detect_platform()
    print()
    print(f"  检测到平台 / Detected platform: {detected}")
    print(f"  选择目标平台 / Select target platform:")
    print(f"    1. {detected} (当前平台 / current)")
    print(f"    2. mac")
    print(f"    3. win")
    print(f"    4. linux")
    print()

    try:
        plat_choice = input(f"  请选择 / Select [1-4, 默认 1]: ").strip()
    except (EOFError, KeyboardInterrupt):
        print("\n已取消 / Cancelled")
        return 0

    plat_map = {"1": detected, "2": "mac", "3": "win", "4": "linux"}
    platform_name = plat_map.get(plat_choice, detected)

    if platform_name not in ("mac", "win", "linux"):
        print(f"无效平台 / Invalid platform: {platform_name}")
        return 1

    print()
    print(f"  目标平台 / Target: {platform_name}")
    print()

    # 执行构建 / Execute build
    exit_code = 0

    if choice in ("1", "3"):
        print("-" * 60)
        print("  开始完整版构建 / Starting full build...")
        print("-" * 60)
        rc = build_full(platform_name)
        if rc != 0:
            print(f"  ✗ 完整版构建失败 / Full build failed: exit code {rc}")
            exit_code = rc
        else:
            print(f"  ✓ 完整版构建成功 / Full build succeeded")
        print()

    if choice in ("2", "3"):
        print("-" * 60)
        print("  开始轻量版构建 / Starting lite build...")
        print("-" * 60)
        rc = build_lite(platform_name)
        if rc != 0:
            print(f"  ✗ 轻量版构建失败 / Lite build failed: exit code {rc}")
            exit_code = rc
        else:
            print(f"  ✓ 轻量版构建成功 / Lite build succeeded")
        print()

    print("=" * 60)
    if exit_code == 0:
        print("  ✓ 构建完成 / Build completed")
    else:
        print(f"  ✗ 构建有错误 / Build had errors (exit code {exit_code})")
    print("=" * 60)
    return exit_code


if __name__ == "__main__":
    sys.exit(main())
