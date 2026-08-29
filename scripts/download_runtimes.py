#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
scripts/download_runtimes.py - 运行时二进制下载器 / Runtime Binary Downloader

中文：
    自动下载并解压 Godot 4.4.1 与 FFmpeg(+ffprobe) 到项目根 runtimes/ 目录，
    针对当前操作系统与架构。下载后设置可执行权限、清除 macOS 隔离属性，
    并调用 --version 验证可用。这样系统所有必需运行时都纳入项目文件夹，
    打包时随应用一起分发，用户无需手动安装。

English:
    Automatically downloads and extracts Godot 4.4.1 and FFmpeg(+ffprobe) into the
    project-root runtimes/ directory, for the current OS and architecture. After
    downloading, sets executable permissions, clears macOS quarantine attributes,
    and verifies via --version. This keeps all required runtimes inside the project
    folder so they ship with the app and end users need no manual installs.

用法 / Usage:
    python scripts/download_runtimes.py            # 下载当前平台缺失的运行时
    python scripts/download_runtimes.py --force    # 强制重新下载（覆盖已有）
    python scripts/download_runtimes.py --godot    # 仅下载 Godot
    python scripts/download_runtimes.py --ffmpeg   # 仅下载 FFmpeg

产出目录 / Output layout:
    runtimes/
    ├── godot/godot            # macOS/Linux；Windows 为 godot.exe
    └── ffmpeg/
        ├── ffmpeg             # macOS/Linux；Windows 为 ffmpeg.exe
        └── ffprobe            # 与 ffmpeg 同目录，供 postprocess.py 推导

设计要点 / Design notes:
    - 仅用 Python 标准库（urllib/zipfile/tarfile/shutil），无第三方依赖。
      Uses only the Python standard library; no third-party deps.
    - 幂等：目标二进制已存在则跳过（除非 --force）。
      Idempotent: skips if target binary exists (unless --force).
    - 跨平台：自动检测 macOS/Windows/Linux 与 arm64/x64。
      Cross-platform: auto-detects macOS/Windows/Linux and arm64/x64.
    - 跨平台构建限制：runtimes/ 只持有当前平台的二进制；交叉构建请在目标平台运行本脚本。
      Cross-build limit: runtimes/ holds only the current platform's binaries;
      for cross-platform builds, run this script on the target platform.
"""

from __future__ import annotations

import argparse
import logging
import os
import platform
import shutil
import stat
import subprocess
import sys
import tarfile
import urllib.error
import urllib.request
import zipfile
from pathlib import Path

# 项目根目录 / Project root
PROJECT_ROOT = Path(__file__).resolve().parent.parent
RUNTIMES_DIR = PROJECT_ROOT / "runtimes"
GODOT_DIR = RUNTIMES_DIR / "godot"
FFMPEG_DIR = RUNTIMES_DIR / "ffmpeg"

# Godot 版本 / Godot version
GODOT_VERSION = "4.4.1"

# 下载超时（秒）/ Download timeout (seconds)
DOWNLOAD_TIMEOUT = 300

# User-Agent，避免被部分 CDN 拒绝 / Set UA to avoid CDN rejection
HEADERS = {"User-Agent": "game2video-runtime-downloader/1.0"}

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
logger = logging.getLogger("download_runtimes")


# ============================================================================
# 平台检测 / Platform Detection
# ============================================================================

def detect_platform() -> tuple[str, str]:
    """检测操作系统与架构 / Detect OS and architecture

    Returns:
        (system, arch) — system ∈ {"macos","windows","linux"},
        arch ∈ {"x64","arm64"}
    """
    raw_system = platform.system()
    raw_machine = platform.machine().lower()

    if raw_system == "Darwin":
        system = "macos"
    elif raw_system == "Windows":
        system = "windows"
    else:
        system = "linux"

    # 架构归一化 / Normalize architecture
    if raw_machine in ("arm64", "aarch64"):
        arch = "arm64"
    elif raw_machine in ("x86_64", "amd64"):
        arch = "x64"
    else:
        arch = "x64"  # 回退 / fallback

    return system, arch


def is_windows() -> bool:
    """是否 Windows / Whether Windows"""
    return platform.system() == "Windows"


# ============================================================================
# 下载工具 / Download Utilities
# ============================================================================

def download_file(url: str, dest: Path, max_retries: int = 3) -> None:
    """下载文件到指定路径，显示进度，支持重试与完整性校验 / Download with progress, retries & integrity check

    中文：网络不稳定（尤其 GitHub Releases）可能导致连接提前关闭、下载截断。
         本函数校验已下载字节数是否等于 Content-Length，不等则重试。
    English: Unstable networks (notably GitHub Releases) may close connections early
             and truncate downloads. This function verifies the downloaded byte count
             against Content-Length and retries on mismatch.

    Args:
        url: 下载地址 / Download URL
        dest: 目标文件路径 / Destination file path
        max_retries: 最大重试次数 / Max retry attempts
    """
    logger.info(f"下载 / Downloading: {url}")
    dest.parent.mkdir(parents=True, exist_ok=True)
    chunk_size = 64 * 1024  # 64KB

    last_error: Exception | None = None
    for attempt in range(1, max_retries + 1):
        try:
            req = urllib.request.Request(url, headers=HEADERS)
            with urllib.request.urlopen(req, timeout=DOWNLOAD_TIMEOUT) as resp:
                total = int(resp.headers.get("Content-Length", 0))
                downloaded = 0
                with open(dest, "wb") as f:
                    while True:
                        chunk = resp.read(chunk_size)
                        if not chunk:
                            break
                        f.write(chunk)
                        downloaded += len(chunk)
                        if total > 0:
                            pct = downloaded * 100 // total
                            # 进度覆盖同一行 / Overwrite same line for progress
                            sys.stdout.write(
                                f"\r  {downloaded // 1024}KB / {total // 1024}KB ({pct}%)"
                            )
                            sys.stdout.flush()
                sys.stdout.write("\n")

                # 完整性校验：若已知总大小且未下完，视为截断并重试
                # Integrity check: if total known and not fully received, retry
                if total > 0 and downloaded < total:
                    raise OSError(
                        f"下载截断 / Download truncated: "
                        f"{downloaded // 1024}KB / {total // 1024}KB"
                    )

            logger.info(f"下载完成 / Downloaded: {dest} ({downloaded // 1024}KB)")
            return
        except (urllib.error.URLError, OSError, TimeoutError) as e:
            last_error = e
            logger.warning(
                f"下载失败（第 {attempt}/{max_retries} 次）/ "
                f"Download failed (attempt {attempt}/{max_retries}): {e}"
            )
            if attempt < max_retries:
                import time
                wait = attempt * 5  # 5s, 10s 退避 / 5s, 10s backoff
                logger.info(f"{wait}s 后重试 / Retrying in {wait}s...")
                time.sleep(wait)

    # 全部重试失败 / All retries exhausted
    if dest.exists():
        dest.unlink()
    raise RuntimeError(
        f"下载失败（已重试 {max_retries} 次）/ Download failed after {max_retries} retries: {last_error}"
    )


def extract_zip(zip_path: Path, dest_dir: Path) -> None:
    """解压 ZIP 文件 / Extract a ZIP archive

    Args:
        zip_path: ZIP 文件路径 / ZIP file path
        dest_dir: 解压目标目录 / Extraction target directory
    """
    dest_dir.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(zip_path, "r") as zf:
        zf.extractall(dest_dir)


def extract_tarxz(tar_path: Path, dest_dir: Path) -> None:
    """解压 tar.xz 文件 / Extract a tar.xz archive

    Args:
        tar_path: tar.xz 文件路径 / tar.xz file path
        dest_dir: 解压目标目录 / Extraction target directory
    """
    dest_dir.mkdir(parents=True, exist_ok=True)
    # Python 3.11+ 的 tarfile 支持 xz 压缩（filter 参数防路径遍历）
    # Python 3.11+ tarfile supports xz; use filter to prevent path traversal
    with tarfile.open(tar_path, "r:xz") as tf:
        try:
            tf.extractall(dest_dir, filter="data")
        except TypeError:
            # 旧版本无 filter 参数 / Older versions without filter kwarg
            tf.extractall(dest_dir)


def make_executable(path: Path) -> None:
    """设置可执行权限（macOS/Linux）/ Set executable bit (macOS/Linux)"""
    if is_windows():
        return
    st = path.stat()
    path.chmod(st.st_mode | stat.S_IXUSR | stat.S_IXGRP | stat.S_IXOTH)


def clear_quarantine(path: Path) -> None:
    """清除 macOS 隔离属性 / Clear macOS quarantine attribute

    中文：下载的二进制带 com.apple.quarantine，首次运行会被 Gatekeeper 拦截。
         xattr -cr 递归清除整个 .app bundle 的隔离属性。
         清除失败时记录警告（而非静默跳过），便于诊断验证失败原因。
    English: Downloaded binaries carry com.apple.quarantine; Gatekeeper blocks
             first run. xattr -cr recursively clears it on the whole .app bundle.
             Logs a warning on failure (instead of silent skip) to aid diagnosis.
    """
    if platform.system() != "Darwin":
        return
    try:
        result = subprocess.run(
            ["xattr", "-cr", str(path)],
            check=False,
            capture_output=True,
        )
        if result.returncode != 0:
            # xattr 执行失败（非命令不存在），记录 stderr 供诊断
            # xattr ran but failed; log stderr for diagnosis
            stderr_msg = result.stderr.decode("utf-8", errors="replace").strip()
            logger.warning(
                f"清除 quarantine 失败 / Failed to clear quarantine: {path}\n"
                f"  stderr: {stderr_msg}"
            )
    except FileNotFoundError:
        # xattr 命令不存在（极罕见），记录警告而非静默跳过
        # xattr binary not found (rare); warn instead of silent skip
        logger.warning(
            "xattr 命令不可用，跳过 quarantine 清除 / "
            "xattr not found, skipping quarantine clear"
        )


def verify_executable(path: Path, version_args: list[str]) -> tuple[bool, str]:
    """验证二进制可执行，返回(成功, 诊断信息) / Verify binary, returns (ok, diagnostics)

    中文：执行 --version/-version 命令，成功返回 (True, version_output)，
         失败返回 (False, 详细诊断信息)，包含 returncode、stdout、stderr、
         信号终止提示（macOS Gatekeeper 典型场景 returncode=-9）。
    English: Runs --version/-version; returns (True, version_output) on success,
             (False, detailed_diagnostics) on failure, including returncode, stdout,
             stderr, and signal-kill hint (macOS Gatekeeper typical returncode=-9).

    Args:
        path: 可执行文件路径 / Executable path
        version_args: 版本检查参数（如 ["--version"]）/ Version-check args

    Returns:
        (是否可执行, 诊断或版本输出) / (Whether it runs, diagnostics or version output)
    """
    if not path.exists():
        return False, f"文件不存在 / File not found: {path}"
    try:
        result = subprocess.run(
            [str(path)] + version_args,
            capture_output=True,
            text=True,  # 返回 str 而非 bytes / Return str instead of bytes
            timeout=30,
        )
        if result.returncode == 0:
            return True, result.stdout.strip()

        # 收集诊断信息 / Collect diagnostics
        diag_parts = [f"returncode={result.returncode}"]
        if result.stdout and result.stdout.strip():
            diag_parts.append(f"stdout: {result.stdout.strip()[:500]}")
        if result.stderr and result.stderr.strip():
            diag_parts.append(f"stderr: {result.stderr.strip()[:500]}")

        # 信号终止（macOS Gatekeeper 典型场景 returncode < 0）
        # Killed by signal (macOS Gatekeeper typical: returncode < 0)
        if result.returncode < 0:
            sig = -result.returncode
            diag_parts.append(f"进程被信号 {sig} 终止 / Killed by signal {sig}")
            if platform.system() == "Darwin":
                diag_parts.append(
                    "可能是 Gatekeeper 拦截，请尝试: xattr -cr <path> "
                    "或在系统设置 > 隐私与安全中允许运行 / "
                    "Likely Gatekeeper block; try xattr -cr <path> "
                    "or allow in System Settings > Privacy & Security"
                )
        return False, "\n  ".join(diag_parts)
    except subprocess.TimeoutExpired:
        return False, "执行超时 (30s) / Execution timeout (30s)"
    except OSError as e:
        return False, f"OS 错误 / OS error: {e} (可能是权限不足 / possibly permission denied)"


# ============================================================================
# Godot 下载 / Godot Download
# ============================================================================

def get_godot_urls(system: str, arch: str) -> str:
    """获取当前平台的 Godot 下载地址 / Get Godot download URL for platform

    Args:
        system: 操作系统 / OS
        arch: 架构 / Architecture

    Returns:
        Godot ZIP 下载地址 / Godot ZIP download URL
    """
    base = f"https://github.com/godotengine/godot/releases/download/{GODOT_VERSION}-stable"
    if system == "macos":
        # macOS universal 包含 arm64 + x64 / universal build covers arm64 + x64
        return f"{base}/Godot_v{GODOT_VERSION}-stable_macos.universal.zip"
    elif system == "windows":
        return f"{base}/Godot_v{GODOT_VERSION}-stable_win64.exe.zip"
    else:
        # Linux x64 / arm64 / Linux
        if arch == "arm64":
            return f"{base}/Godot_v{GODOT_VERSION}-stable_linux.arm64.zip"
        return f"{base}/Godot_v{GODOT_VERSION}-stable_linux.x86_64.zip"


def download_godot(system: str, arch: str, force: bool) -> Path:
    """下载并安装 Godot / Download and install Godot

    中文：
        - macOS：Godot 以 .app bundle 分发。从 .app 中提取裸 Mach-O 二进制会破坏
          代码签名（Sealed Resources / Info.plist 绑定），macOS 以 SIGKILL(137)
          杀死进程。必须复制整个 Godot.app bundle 到 runtimes/godot/Godot.app。
        - Windows/Linux：直接复制裸二进制即可。
    English:
        - macOS: Godot ships as a .app bundle. Extracting a bare Mach-O binary breaks
          the code signature (Sealed Resources / Info.plist binding); macOS kills the
          process with SIGKILL(137). The entire Godot.app bundle must be copied to
          runtimes/godot/Godot.app.
        - Windows/Linux: a bare binary copy is sufficient.

    Args:
        system: 操作系统 / OS
        arch: 架构 / Architecture
        force: 是否强制重新下载 / Whether to force re-download

    Returns:
        Godot 可执行文件路径 / Godot executable path
    """
    # macOS: 可执行文件位于 .app bundle 内 / macOS: executable lives inside .app bundle
    # 其他平台: 裸二进制 runtimes/godot/godot (或 godot.exe) / Others: bare binary
    if system == "macos":
        godot_bin = GODOT_DIR / "Godot.app" / "Contents" / "MacOS" / "Godot"
    else:
        exe_name = "godot.exe" if is_windows() else "godot"
        godot_bin = GODOT_DIR / exe_name

    # 幂等：已存在且可用则跳过 / Idempotent: skip if exists and works
    if godot_bin.exists() and not force:
        ok, _diag = verify_executable(godot_bin, ["--version"])
        if ok:
            logger.info(f"✓ Godot 已存在 / Godot exists: {godot_bin}")
            return godot_bin
        logger.warning(
            f"Godot 已存在但无法执行，重新下载 / exists but broken, re-downloading:\n  {_diag}"
        )

    GODOT_DIR.mkdir(parents=True, exist_ok=True)
    url = get_godot_urls(system, arch)
    tmp_zip = RUNTIMES_DIR / "godot_download.zip"

    try:
        download_file(url, tmp_zip)
        extract_dir = RUNTIMES_DIR / "godot_extract"
        if extract_dir.exists():
            shutil.rmtree(extract_dir)
        extract_zip(tmp_zip, extract_dir)

        if system == "macos":
            # macOS: 复制整个 .app bundle，保持代码签名完整 / Copy entire .app bundle
            godot_bin = _install_godot_macos(extract_dir, GODOT_DIR)
        else:
            # Windows/Linux: 复制裸二进制 / Copy bare binary
            godot_exe = _find_godot_binary(extract_dir, system)
            if godot_exe is None:
                raise RuntimeError(
                    "解压后未找到 Godot 可执行文件 / "
                    "Godot binary not found in extracted archive"
                )
            shutil.copy2(godot_exe, godot_bin)
            make_executable(godot_bin)
            clear_quarantine(godot_bin)

        # 验证 / Verify
        # 中文：验证失败时输出详细诊断信息（returncode/stderr/信号），
        #      macOS 上尝试 --headless 回退（--version 可能初始化显示失败）。
        # English: On failure, output detailed diagnostics (returncode/stderr/signal);
        #          on macOS try --headless fallback (--version may init display and fail).
        ok, diag = verify_executable(godot_bin, ["--version"])
        if not ok:
            logger.error(f"Godot 验证失败 / Godot verification failed:\n  {diag}")
            # macOS: 尝试 --headless 模式回退 / macOS: try --headless fallback
            if platform.system() == "Darwin":
                logger.info("尝试 --headless 模式验证 / Trying --headless verification...")
                ok2, diag2 = verify_executable(godot_bin, ["--headless", "--version"])
                if ok2:
                    logger.info("✓ Godot --headless 验证通过 / Godot --headless verify passed")
                    ok = True
                else:
                    raise RuntimeError(
                        f"Godot 下载后验证失败 / Godot verification failed after download:\n  {diag2}"
                    )
            else:
                raise RuntimeError(
                    f"Godot 下载后验证失败 / Godot verification failed after download:\n  {diag}"
                )

        version_out = subprocess.run(
            [str(godot_bin), "--version"], capture_output=True, text=True, timeout=30
        )
        logger.info(
            f"✓ Godot 安装成功 / Godot installed: {godot_bin} "
            f"({version_out.stdout.strip()})"
        )
        return godot_bin
    finally:
        # 清理临时文件 / Clean up temp files
        if tmp_zip.exists():
            tmp_zip.unlink()
        extract_dir = RUNTIMES_DIR / "godot_extract"
        if extract_dir.exists():
            shutil.rmtree(extract_dir, ignore_errors=True)


def _install_godot_macos(extract_dir: Path, dest_dir: Path) -> Path:
    """macOS: 复制整个 Godot.app bundle / Copy entire Godot.app bundle

    中文：
        从 .app bundle 中提取裸二进制会破坏代码签名，macOS 会以 SIGKILL(137)
        杀死进程（exit code 137 = 128 + 9）。必须复制整个 .app bundle 结构
        （Contents/Info.plist、Contents/MacOS/、Contents/Resources/ 等），
        并对整个 bundle 递归清除 com.apple.quarantine 隔离属性。
    English:
        Extracting a bare binary from the .app bundle breaks the code signature;
        macOS kills the process with SIGKILL(137) (exit code 137 = 128 + 9). The
        entire .app bundle structure (Contents/Info.plist, Contents/MacOS/,
        Contents/Resources/, etc.) must be copied, and com.apple.quarantine must
        be cleared recursively on the whole bundle.

    Args:
        extract_dir: 解压临时目录 / Extraction temp directory
        dest_dir: 目标目录 (runtimes/godot/) / Destination directory

    Returns:
        Godot 可执行文件路径 (Godot.app/Contents/MacOS/Godot) / Godot executable path
    """
    # 查找解压出的 .app bundle / Find the extracted .app bundle
    app_dirs = list(extract_dir.glob("*.app"))
    if not app_dirs:
        # 回退：若未找到 .app，尝试直接复制裸二进制（某些版本可能如此）
        # Fallback: if no .app, try copying bare binary (some versions may ship so)
        logger.warning(
            "未找到 Godot.app bundle，回退到裸二进制 / "
            "No Godot.app bundle found, falling back to bare binary"
        )
        godot_exe = _find_godot_binary(extract_dir, "macos")
        if godot_exe is None:
            raise RuntimeError(
                "解压后未找到 Godot 可执行文件 / "
                "Godot binary not found in extracted archive"
            )
        dest_bin = dest_dir / "godot"
        shutil.copy2(godot_exe, dest_bin)
        make_executable(dest_bin)
        clear_quarantine(dest_bin)
        return dest_bin

    src_app = app_dirs[0]
    dest_app = dest_dir / src_app.name  # runtimes/godot/Godot.app

    # 若已存在则先删除（force 或残留）/ Remove existing bundle first
    if dest_app.exists():
        shutil.rmtree(dest_app)

    # 复制整个 .app bundle（保留符号链接与元数据）/ Copy entire bundle
    shutil.copytree(src_app, dest_app, symlinks=True)

    # 定位 bundle 内的可执行文件 / Locate the executable inside the bundle
    godot_exe = dest_app / "Contents" / "MacOS" / "Godot"
    if not godot_exe.exists():
        # 某些版本可执行文件名可能不同，遍历 MacOS 目录查找 / Executable name may differ
        macos_dir = dest_app / "Contents" / "MacOS"
        if macos_dir.is_dir():
            for f in macos_dir.iterdir():
                if f.is_file() and os.access(f, os.X_OK):
                    godot_exe = f
                    break

    make_executable(godot_exe)
    # 对整个 .app bundle 清除 quarantine（xattr -cr 是递归的）
    # Clear quarantine on whole bundle (xattr -cr is recursive)
    clear_quarantine(dest_app)

    logger.info(f"✓ Godot.app bundle 已安装 / Godot.app bundle installed: {dest_app}")
    return godot_exe


def _find_godot_binary(extract_dir: Path, system: str) -> Path | None:
    """在解压目录中查找 Godot 可执行文件 / Find Godot binary in extracted dir

    中文：
        - macOS：Godot.app/Contents/MacOS/Godot（.app 包结构）
        - Windows/Linux：直接的 .exe 或无扩展名可执行文件
    English:
        - macOS: Godot.app/Contents/MacOS/Godot (.app bundle)
        - Windows/Linux: a direct .exe or extensionless executable
    """
    if system == "macos":
        # 查找 .app 内的可执行文件 / Find executable inside .app bundle
        app_dirs = list(extract_dir.glob("*.app"))
        if app_dirs:
            exe = app_dirs[0] / "Contents" / "MacOS" / "Godot"
            if exe.exists():
                return exe
        # 某些版本可能直接解压出可执行文件 / Some versions extract a bare binary
        for candidate in extract_dir.iterdir():
            if candidate.is_file() and os.access(candidate, os.X_OK):
                return candidate
    elif system == "windows":
        # 查找 .exe 文件 / Find .exe file
        for candidate in extract_dir.rglob("*.exe"):
            return candidate
    else:
        # Linux：查找可执行文件 / Find executable
        for candidate in extract_dir.iterdir():
            if candidate.is_file() and os.access(candidate, os.X_OK):
                return candidate
    return None


# ============================================================================
# FFmpeg 下载 / FFmpeg Download
# ============================================================================

def get_ffmpeg_urls(system: str, arch: str) -> dict[str, str]:
    """获取当前平台的 FFmpeg/ffprobe 下载地址 / Get FFmpeg URLs for platform

    中文：返回 {"ffmpeg": url, "ffprobe": url} 或 {"archive": url}（多文件打包）。
    English: Returns {"ffmpeg": url, "ffprobe": url} or {"archive": url} (multi-file pack).

    Args:
        system: 操作系统 / OS
        arch: 架构 / Architecture

    Returns:
        下载地址映射 / URL mapping
    """
    if system == "macos":
        # evermeet.cx 提供 ffmpeg + ffprobe 单文件 ZIP
        # evermeet.cx provides ffmpeg + ffprobe as separate ZIP files
        # 注意：evermeet.cx 只提供 x64 构建，不提供 arm64 原生构建
        #       （/arm64/zip 路径返回 404）。x64 版本可通过 Rosetta 2 在
        #       Apple Silicon (M1/M2/M3/M4) 上正常运行，性能损失极小。
        # Note: evermeet.cx only provides x64 builds, no native arm64
        #       (/arm64/zip returns 404). x64 runs via Rosetta 2 on Apple Silicon
        #       (M1/M2/M3/M4) with minimal performance overhead.
        return {
            "ffmpeg": "https://evermeet.cx/ffmpeg/getrelease/ffmpeg/zip",
            "ffprobe": "https://evermeet.cx/ffmpeg/getrelease/ffprobe/zip",
        }
    elif system == "windows":
        # gyan.dev essentials 包含 ffmpeg.exe + ffprobe.exe
        # gyan.dev essentials pack contains ffmpeg.exe + ffprobe.exe
        return {
            "archive": "https://www.gyan.dev/ffmpeg/builds/ffmpeg-release-essentials.zip",
        }
    else:
        # johnvansickle 静态构建 / johnvansickle static builds
        if arch == "arm64":
            return {
                "archive": "https://johnvansickle.com/ffmpeg/releases/ffmpeg-release-arm64-static.tar.xz",
            }
        return {
            "archive": "https://johnvansickle.com/ffmpeg/releases/ffmpeg-release-amd64-static.tar.xz",
        }


def download_ffmpeg(system: str, arch: str, force: bool) -> Path:
    """下载并安装 FFmpeg(+ffprobe) / Download and install FFmpeg(+ffprobe)

    Args:
        system: 操作系统 / OS
        arch: 架构 / Architecture
        force: 是否强制重新下载 / Whether to force re-download

    Returns:
        ffmpeg 可执行文件路径 / ffmpeg executable path
    """
    exe_suffix = ".exe" if is_windows() else ""
    ffmpeg_bin = FFMPEG_DIR / f"ffmpeg{exe_suffix}"
    ffprobe_bin = FFMPEG_DIR / f"ffprobe{exe_suffix}"

    # 幂等：ffmpeg + ffprobe 均存在且可用则跳过 / Idempotent: skip if both work
    if ffmpeg_bin.exists() and ffprobe_bin.exists() and not force:
        ok_ff, _ = verify_executable(ffmpeg_bin, ["-version"])
        ok_fp, _ = verify_executable(ffprobe_bin, ["-version"])
        if ok_ff and ok_fp:
            logger.info(f"✓ FFmpeg 已存在 / FFmpeg exists: {ffmpeg_bin}")
            return ffmpeg_bin
        logger.warning("FFmpeg 已存在但无法执行，重新下载 / exists but broken, re-downloading")

    FFMPEG_DIR.mkdir(parents=True, exist_ok=True)
    urls = get_ffmpeg_urls(system, arch)

    if "archive" in urls:
        # Windows / Linux：单个压缩包含 ffmpeg + ffprobe
        # Windows / Linux: single archive containing ffmpeg + ffprobe
        tmp_archive = RUNTIMES_DIR / (
            "ffmpeg_download.zip" if is_windows() else "ffmpeg_download.tar.xz"
        )
        extract_dir = RUNTIMES_DIR / "ffmpeg_extract"
        if extract_dir.exists():
            shutil.rmtree(extract_dir)
        try:
            download_file(urls["archive"], tmp_archive)
            if is_windows():
                extract_zip(tmp_archive, extract_dir)
            else:
                extract_tarxz(tmp_archive, extract_dir)

            # 在解压目录中查找 ffmpeg / ffprobe / Locate ffmpeg/ffprobe
            ffmpeg_src = _find_in_extract(extract_dir, f"ffmpeg{exe_suffix}")
            ffprobe_src = _find_in_extract(extract_dir, f"ffprobe{exe_suffix}")
            if ffmpeg_src is None:
                raise RuntimeError(
                    "解压后未找到 ffmpeg / ffmpeg not found in extracted archive"
                )
            shutil.copy2(ffmpeg_src, ffmpeg_bin)
            if ffprobe_src is not None:
                shutil.copy2(ffprobe_src, ffprobe_bin)
        finally:
            if tmp_archive.exists():
                tmp_archive.unlink()
            if extract_dir.exists():
                shutil.rmtree(extract_dir, ignore_errors=True)
    else:
        # macOS：分别下载 ffmpeg + ffprobe 单文件 ZIP
        # macOS: download ffmpeg + ffprobe as separate single-file ZIPs
        for name, url in urls.items():
            tmp_zip = RUNTIMES_DIR / f"{name}_download.zip"
            try:
                download_file(url, tmp_zip)
                extract_dir = RUNTIMES_DIR / f"{name}_extract"
                if extract_dir.exists():
                    shutil.rmtree(extract_dir)
                extract_zip(tmp_zip, extract_dir)
                src = _find_in_extract(extract_dir, name)
                if src is None:
                    raise RuntimeError(
                        f"解压后未找到 {name} / {name} not found in extracted archive"
                    )
                dest = FFMPEG_DIR / name
                shutil.copy2(src, dest)
                make_executable(dest)
                clear_quarantine(dest)
            finally:
                if tmp_zip.exists():
                    tmp_zip.unlink()
                ed = RUNTIMES_DIR / f"{name}_extract"
                if ed.exists():
                    shutil.rmtree(ed, ignore_errors=True)

    # 验证 / Verify
    # 中文：验证失败时输出详细诊断信息（returncode/stderr/信号）。
    # English: On failure, output detailed diagnostics (returncode/stderr/signal).
    ok_ff, diag_ff = verify_executable(ffmpeg_bin, ["-version"])
    if not ok_ff:
        logger.error(f"FFmpeg 验证失败 / FFmpeg verification failed:\n  {diag_ff}")
        raise RuntimeError(
            f"FFmpeg 下载后验证失败 / FFmpeg verification failed after download:\n  {diag_ff}"
        )
    if ffprobe_bin.exists():
        ok_fp, diag_fp = verify_executable(ffprobe_bin, ["-version"])
        if not ok_fp:
            logger.warning(
                f"ffprobe 验证失败（非致命）/ ffprobe verification failed (non-fatal):\n  {diag_fp}"
            )

    logger.info(f"✓ FFmpeg 安装成功 / FFmpeg installed: {ffmpeg_bin}")
    return ffmpeg_bin


def _find_in_extract(extract_dir: Path, name: str) -> Path | None:
    """在解压目录中递归查找指定文件名 / Recursively find a file by name in extracted dir

    Args:
        extract_dir: 解压目录 / Extraction directory
        name: 目标文件名（含扩展名）/ Target filename (with extension)

    Returns:
        找到的文件路径，未找到返回 None / Found path, or None
    """
    for candidate in extract_dir.rglob(name):
        if candidate.is_file():
            return candidate
    return None


# ============================================================================
# 主入口 / Main Entry
# ============================================================================

def main() -> int:
    """主入口 / Main entry point

    Returns:
        退出码 / Exit code (0=成功, 非0=失败)
    """
    parser = argparse.ArgumentParser(
        description="下载 Godot + FFmpeg 运行时到 runtimes/ / "
                    "Download Godot + FFmpeg runtimes into runtimes/",
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument("--force", action="store_true",
                        help="强制重新下载（覆盖已有）/ Force re-download (overwrite existing)")
    parser.add_argument("--godot", action="store_true",
                        help="仅下载 Godot / Download Godot only")
    parser.add_argument("--ffmpeg", action="store_true",
                        help="仅下载 FFmpeg / Download FFmpeg only")
    args = parser.parse_args()

    # 若未指定 --godot/--ffmpeg，则两者都下载 / Default: download both
    do_godot = args.godot or not (args.godot or args.ffmpeg)
    do_ffmpeg = args.ffmpeg or not (args.godot or args.ffmpeg)

    system, arch = detect_platform()
    logger.info(f"平台 / Platform: {system} ({arch})")
    logger.info(f"目标目录 / Target: {RUNTIMES_DIR}")

    RUNTIMES_DIR.mkdir(parents=True, exist_ok=True)

    try:
        if do_godot:
            download_godot(system, arch, args.force)
        if do_ffmpeg:
            download_ffmpeg(system, arch, args.force)
    except (urllib.error.URLError, RuntimeError) as e:
        logger.error(f"运行时下载失败 / Runtime download failed: {e}")
        logger.error(
            "中文：请检查网络连接，或手动下载对应平台的 Godot 4.4.1 与 FFmpeg "
            f"到 {GODOT_DIR} 与 {FFMPEG_DIR}。\n"
            "English: Check network, or manually download Godot 4.4.1 and FFmpeg "
            f"for your platform into {GODOT_DIR} and {FFMPEG_DIR}."
        )
        return 1

    print("\n" + "=" * 60)
    print("✓ 运行时准备完成 / Runtimes ready")
    print(f"  Godot:  {GODOT_DIR}")
    print(f"  FFmpeg: {FFMPEG_DIR}")
    print("=" * 60)
    return 0


if __name__ == "__main__":
    sys.exit(main())
