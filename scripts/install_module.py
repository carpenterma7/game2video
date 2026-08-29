#!/usr/bin/env python3
"""
scripts/install_module.py - 模块安装脚本 / Module Installation Script

中文：安装 Python 包或 npm 依赖，输出进度日志供 download_runner 捕获。
     支持的安装类型：pip（Python 包）、npm（前端依赖）、node-check（Node.js 检测）。
English: Installs Python packages or npm dependencies, outputs progress logs for download_runner.
         Supported types: pip (Python packages), npm (frontend deps), node-check (Node.js check).

用法 / Usage:
    python install_module.py --type pip --package litellm
    python install_module.py --type pip --package python-multipart
    python install_module.py --type pip --package edge-tts
    python install_module.py --type pip --all
    python install_module.py --type npm --cwd frontend
    python install_module.py --type node-check

退出码 / Exit codes:
    0 = 成功 / Success
    1 = 参数错误 / Argument error
    2 = 安装失败 / Installation failed
"""

from __future__ import annotations

import argparse
import os
import subprocess
import sys
from pathlib import Path

# ============================================================================
# 项目根目录 / Project root
# ============================================================================
PROJECT_ROOT = Path(__file__).resolve().parent.parent


def log(msg: str, level: str = "info") -> None:
    """输出日志行 / Output log line

    Args:
        msg: 消息内容 / Message content
        level: 级别 (info/warning/error/success) / Level
    """
    # download_runner 会逐行捕获 stdout / download_runner captures stdout line by line
    prefix = {
        "info": "",
        "warning": "[WARNING] ",
        "error": "[ERROR] ",
        "success": "[OK] ",
    }.get(level, "")
    print(f"{prefix}{msg}", flush=True)


def install_pip_package(package: str | None, all_deps: bool = False) -> int:
    """安装 Python 包 / Install Python package

    中文：使用当前 Python 环境的 pip 安装指定包或全部依赖。
    English: Uses current Python environment's pip to install a package or all deps.

    Args:
        package: 包名（如 "litellm"）/ Package name
        all_deps: 是否安装 pyproject.toml 全部依赖 / Install all pyproject.toml deps
    Returns:
        退出码 / Exit code
    """
    if all_deps:
        log("安装全部 Python 依赖 / Installing all Python dependencies...", "info")
        pyproject = PROJECT_ROOT / "pyproject.toml"
        if not pyproject.exists():
            log(f"pyproject.toml 不存在 / pyproject.toml not found: {pyproject}", "error")
            return 2
        # 使用 pip install -e . 安装项目及全部依赖 / Install project with all deps
        cmd = [sys.executable, "-m", "pip", "install", "-e", str(PROJECT_ROOT)]
    else:
        if not package:
            log("未指定包名 / No package specified", "error")
            return 1
        log(f"安装 Python 包 / Installing Python package: {package}", "info")
        cmd = [sys.executable, "-m", "pip", "install", package]

    log(f"执行命令 / Running: {' '.join(cmd)}", "info")

    try:
        proc = subprocess.run(
            cmd,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            cwd=str(PROJECT_ROOT),
        )
        # 逐行输出 pip 日志 / Output pip logs line by line
        for line in proc.stdout.splitlines():
            line = line.strip()
            if not line:
                continue
            # 推断级别 / Infer level
            if "Successfully installed" in line:
                log(line, "success")
            elif "ERROR" in line or "error:" in line:
                log(line, "error")
            elif "WARNING" in line or "warning:" in line:
                log(line, "warning")
            else:
                log(line, "info")

        if proc.returncode == 0:
            pkg_name = "全部依赖 / all deps" if all_deps else package
            log(f"安装成功 / Installation succeeded: {pkg_name}", "success")
            return 0
        else:
            log(f"安装失败，退出码 / Installation failed, exit code: {proc.returncode}", "error")
            return 2
    except FileNotFoundError:
        log("pip 未找到 / pip not found", "error")
        return 2
    except Exception as e:
        log(f"安装异常 / Installation exception: {e}", "error")
        return 2


def install_npm_deps(cwd: str = "frontend") -> int:
    """安装 npm 依赖 / Install npm dependencies

    中文：在 frontend 目录执行 npm install。
    English: Runs npm install in the frontend directory.

    Args:
        cwd: 前端目录相对路径 / Frontend directory relative path
    Returns:
        退出码 / Exit code
    """
    frontend_dir = PROJECT_ROOT / cwd
    if not frontend_dir.exists():
        log(f"前端目录不存在 / Frontend directory not found: {frontend_dir}", "error")
        return 2

    package_json = frontend_dir / "package.json"
    if not package_json.exists():
        log(f"package.json 不存在 / package.json not found: {package_json}", "error")
        return 2

    # 检查 npm 是否可用 / Check if npm is available
    npm_path = _which("npm")
    if not npm_path:
        log("npm 未找到，请先安装 Node.js / npm not found, please install Node.js first", "error")
        return 2

    log(f"安装 npm 依赖 / Installing npm dependencies in {cwd}/", "info")
    log(f"执行命令 / Running: npm install", "info")

    try:
        proc = subprocess.run(
            [npm_path, "install"],
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            cwd=str(frontend_dir),
        )
        # 逐行输出 npm 日志 / Output npm logs line by line
        for line in proc.stdout.splitlines():
            line = line.strip()
            if not line:
                continue
            if "added" in line and "packages" in line:
                log(line, "success")
            elif "npm ERR" in line or "error" in line.lower():
                log(line, "error")
            elif "npm WARN" in line or "warn" in line.lower():
                log(line, "warning")
            else:
                log(line, "info")

        if proc.returncode == 0:
            log("npm 依赖安装成功 / npm dependencies installed successfully", "success")
            return 0
        else:
            log(f"npm 安装失败，退出码 / npm install failed, exit code: {proc.returncode}", "error")
            return 2
    except Exception as e:
        log(f"npm 安装异常 / npm install exception: {e}", "error")
        return 2


def check_node() -> int:
    """检测 Node.js 是否可用 / Check if Node.js is available

    Returns:
        退出码 (0=可用, 2=不可用) / Exit code (0=available, 2=not available)
    """
    node_path = _which("node")
    if not node_path:
        log("Node.js 未安装 / Node.js is not installed", "error")
        log("请从 https://nodejs.org 下载安装 Node.js (LTS 版本)", "info")
        log("Please download and install Node.js (LTS) from https://nodejs.org", "info")
        return 2

    log(f"Node.js 已安装 / Node.js is installed: {node_path}", "success")
    try:
        proc = subprocess.run(
            [node_path, "--version"],
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
            text=True,
        )
        if proc.returncode == 0:
            version = proc.stdout.strip()
            log(f"Node.js 版本 / Node.js version: {version}", "success")
            return 0
    except Exception:
        pass
    log("无法获取 Node.js 版本 / Cannot get Node.js version", "warning")
    return 0


def _which(cmd: str) -> str | None:
    """查找可执行文件 / Find executable

    Args:
        cmd: 命令名 / Command name
    Returns:
        完整路径或 None / Full path or None
    """
    import shutil
    return shutil.which(cmd)


def main() -> int:
    """主入口 / Main entry point"""
    parser = argparse.ArgumentParser(
        description="模块安装脚本 / Module Installation Script",
    )
    parser.add_argument(
        "--type",
        required=True,
        choices=["pip", "npm", "node-check"],
        help="安装类型 / Install type: pip (Python package), npm (frontend deps), node-check (Node.js check)",
    )
    parser.add_argument(
        "--package",
        type=str,
        default=None,
        help="pip 包名（--type pip 时使用）/ pip package name (for --type pip)",
    )
    parser.add_argument(
        "--all",
        action="store_true",
        help="安装 pyproject.toml 全部依赖 / Install all pyproject.toml dependencies",
    )
    parser.add_argument(
        "--cwd",
        type=str,
        default="frontend",
        help="npm 工作目录（--type npm 时使用）/ npm working directory (for --type npm)",
    )

    args = parser.parse_args()

    if args.type == "pip":
        return install_pip_package(args.package, args.all)
    elif args.type == "npm":
        return install_npm_deps(args.cwd)
    elif args.type == "node-check":
        return check_node()
    else:
        log(f"未知安装类型 / Unknown install type: {args.type}", "error")
        return 1


if __name__ == "__main__":
    sys.exit(main())
