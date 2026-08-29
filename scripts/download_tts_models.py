#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
scripts/download_tts_models.py - TTS 模型下载器 / TTS Model Downloader

中文：
    下载本地 TTS 引擎所需的模型文件到 runtimes/tts_models/ 目录。
    - Sherpa-ONNX：Piper 轻量模型（中文 zh_CN-huayan-medium ~63MB、英文 en_US-lessac-medium ~63MB），
      从 sherpa-onnx GitHub release 下载 zip 解压。Apache 许可，CPU 可运行，适合离线兜底。
    - CosyVoice：CosyVoice2-0.5B 模型（~2GB），从 ModelScope/HuggingFace 下载。
      高质量中文 TTS，支持语音克隆，GPU 推荐但 CPU 可用。
    下载进度输出格式与 download_runtimes.py 一致，供 download_runner 正则解析。

English:
    Downloads model files required by local TTS engines into runtimes/tts_models/.
    - Sherpa-ONNX: Piper lightweight models (zh_CN-huayan-medium ~63MB, en_US-lessac-medium ~63MB),
      downloaded as zip from sherpa-onnx GitHub release. Apache license, CPU-capable, offline fallback.
    - CosyVoice: CosyVoice2-0.5B model (~2GB), downloaded from ModelScope/HuggingFace.
      High-quality Chinese TTS with voice cloning, GPU recommended but CPU works.
    Progress output format matches download_runtimes.py for download_runner regex parsing.

用法 / Usage:
    python scripts/download_tts_models.py                          # 下载所有缺失模型
    python scripts/download_tts_models.py --engine sherpa          # 仅下载 Sherpa
    python scripts/download_tts_models.py --engine sherpa --lang zh # 仅 Sherpa 中文
    python scripts/download_tts_models.py --engine cosyvoice       # 仅 CosyVoice
    python scripts/download_tts_models.py --force                  # 强制重新下载

产出目录 / Output layout:
    runtimes/tts_models/
    ├── sherpa/
    │   ├── zh/sherpa-onnx-piper-zh_CN-huayan-medium.onnx + tokens.txt
    │   └── en/sherpa-onnx-piper-en_US-lessac-medium.onnx + tokens.txt
    └── cosyvoice/   # CosyVoice2-0.5B 模型目录

环境变量 / Environment variables:
    G2V_LANG: 默认语言（zh|en|all），未指定 --lang 时使用 / Default language
    G2V_RUNTIMES_DIR: 运行时根目录覆盖 / Runtimes root override
"""

from __future__ import annotations

import argparse
import logging
import os
import shutil
import subprocess
import sys
import time
import urllib.error
import urllib.request
import zipfile
from pathlib import Path

# 项目根目录 / Project root
PROJECT_ROOT = Path(__file__).resolve().parent.parent

# 尝试从 core_engine 导入路径解析，失败则内联计算 / Try import, fallback to inline
try:
    from core_engine.core.paths import get_tts_models_dir
except ImportError:
    def get_tts_models_dir() -> Path:
        """内联回退：解析 TTS 模型目录 / Inline fallback: resolve TTS models dir"""
        env_dir = os.environ.get("G2V_RUNTIMES_DIR")
        if env_dir:
            p = Path(env_dir) / "tts_models"
            p.mkdir(parents=True, exist_ok=True)
            return p
        d = PROJECT_ROOT / "runtimes" / "tts_models"
        d.mkdir(parents=True, exist_ok=True)
        return d

TTS_MODELS_DIR = get_tts_models_dir()
SHERPA_DIR = TTS_MODELS_DIR / "sherpa"
COSYVOICE_DIR = TTS_MODELS_DIR / "cosyvoice"

# 下载超时（秒）/ Download timeout (seconds)
DOWNLOAD_TIMEOUT = 600

# User-Agent，避免被部分 CDN 拒绝 / Set UA to avoid CDN rejection
HEADERS = {"User-Agent": "game2video-tts-model-downloader/1.0"}

logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)s] %(message)s",
    datefmt="%H:%M:%S",
)
logger = logging.getLogger("download_tts_models")


# ============================================================================
# Sherpa-ONNX 模型定义 / Sherpa-ONNX Model Definitions
# ============================================================================

# Sherpa Piper 模型清单 / Sherpa Piper model catalog
# 中文：从 sherpa-onnx GitHub release 下载，zip 内含同名目录（.onnx + tokens.txt）
# English: Downloaded from sherpa-onnx GitHub release; zip contains a same-named dir
SHERPA_MODELS: dict[str, dict[str, str]] = {
    "zh": {
        "name": "sherpa-onnx-piper-zh_CN-huayan-medium",
        "url": "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/sherpa-onnx-piper-zh_CN-huayan-medium.zip",
        "display": "中文 Piper 模型 / Chinese Piper model (huayan-medium)",
    },
    "en": {
        "name": "sherpa-onnx-piper-en_US-lessac-medium",
        "url": "https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/sherpa-onnx-piper-en_US-lessac-medium.zip",
        "display": "英文 Piper 模型 / English Piper model (lessac-medium)",
    },
}

# CosyVoice 模型源 / CosyVoice model sources（按优先级尝试 / try in priority order）
COSYVOICE_SOURCES: list[dict[str, str]] = [
    {
        "name": "ModelScope",
        "url": "https://www.modelscope.cn/models/iic/CosyVoice2-0.5B.git",
        "type": "git",
    },
    {
        "name": "HuggingFace",
        "url": "https://huggingface.co/iic/CosyVoice2-0.5B",
        "type": "hf",
    },
]


# ============================================================================
# 下载工具 / Download Utilities（与 download_runtimes.py 一致风格）
# ============================================================================

def download_file(url: str, dest: Path, max_retries: int = 3) -> None:
    """下载文件到指定路径，显示进度，支持重试与完整性校验 / Download with progress, retries & integrity check

    中文：进度输出格式 "  xxx KB / yyy KB (zz%)"，供 download_runner 正则解析。
    English: Progress format "  xxx KB / yyy KB (zz%)" for download_runner regex parsing.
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
                            # 进度覆盖同一行（格式供 download_runner 解析）
                            # Overwrite same line (format for download_runner parsing)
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
    """解压 ZIP 文件 / Extract a ZIP archive"""
    dest_dir.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(zip_path, "r") as zf:
        zf.extractall(dest_dir)


# ============================================================================
# Sherpa-ONNX 模型下载 / Sherpa-ONNX Model Download
# ============================================================================

def download_sherpa(voice_id: str, force: bool) -> Path:
    """下载并安装 Sherpa-ONNX Piper 模型 / Download and install Sherpa-ONNX Piper model

    中文：下载 zip → 解压到 tts_models/sherpa/{voice_id}/ → 校验 .onnx 与 tokens.txt。
    English: Download zip → extract to tts_models/sherpa/{voice_id}/ → verify .onnx & tokens.txt.

    Args:
        voice_id: 语音 ID（zh/en）/ Voice ID
        force: 是否强制重新下载 / Whether to force re-download

    Returns:
        模型目录路径 / Model directory path
    """
    if voice_id not in SHERPA_MODELS:
        raise ValueError(f"未知 Sherpa 语音 ID / Unknown Sherpa voice ID: {voice_id}")

    model_info = SHERPA_MODELS[voice_id]
    model_name = model_info["name"]
    model_url = model_info["url"]
    dest_dir = SHERPA_DIR / voice_id

    # 幂等：模型已存在则跳过 / Idempotent: skip if exists
    onnx_path = dest_dir / f"{model_name}.onnx"
    tokens_path = dest_dir / "tokens.txt"
    if onnx_path.exists() and tokens_path.exists() and not force:
        logger.info(f"✓ Sherpa {voice_id} 模型已存在 / Model exists: {dest_dir}")
        return dest_dir

    logger.info(f"开始下载 Sherpa {voice_id} 模型 / Downloading Sherpa {voice_id} model: {model_info['display']}")
    SHERPA_DIR.mkdir(parents=True, exist_ok=True)
    tmp_zip = TTS_MODELS_DIR / f"sherpa_{voice_id}.zip"
    extract_dir = TTS_MODELS_DIR / f"sherpa_{voice_id}_extract"

    try:
        download_file(model_url, tmp_zip)

        # 解压 / Extract
        if extract_dir.exists():
            shutil.rmtree(extract_dir)
        extract_zip(tmp_zip, extract_dir)

        # 定位解压出的模型目录 / Locate extracted model dir
        # zip 内顶层目录通常与 model_name 同名 / Top-level dir usually matches model_name
        src_dir = extract_dir / model_name
        if not src_dir.is_dir():
            # 回退：查找含 .onnx 的子目录 / Fallback: find subdir containing .onnx
            for sub in extract_dir.iterdir():
                if sub.is_dir() and any(sub.glob("*.onnx")):
                    src_dir = sub
                    break
            else:
                raise RuntimeError(
                    f"解压后未找到模型目录 / Model dir not found in extracted archive: {model_name}"
                )

        # 复制到目标目录 / Copy to destination
        if dest_dir.exists():
            shutil.rmtree(dest_dir)
        shutil.copytree(src_dir, dest_dir)

        # 校验 / Verify
        ok, diag = verify_model("sherpa", voice_id)
        if not ok:
            raise RuntimeError(f"Sherpa {voice_id} 模型校验失败 / Model verification failed:\n  {diag}")

        logger.info(f"✓ Sherpa {voice_id} 模型安装成功 / Model installed: {dest_dir}")
        return dest_dir
    finally:
        # 清理临时文件 / Clean up temp files
        if tmp_zip.exists():
            tmp_zip.unlink()
        if extract_dir.exists():
            shutil.rmtree(extract_dir, ignore_errors=True)


# ============================================================================
# CosyVoice 模型下载 / CosyVoice Model Download
# ============================================================================

def download_cosyvoice(force: bool) -> Path:
    """下载 CosyVoice2-0.5B 模型 / Download CosyVoice2-0.5B model

    中文：通过 git clone 从 ModelScope/HuggingFace 下载模型（约 2GB）。
         依次尝试多个源，首个成功即用。
    English: Downloads the ~2GB model via git clone from ModelScope/HuggingFace.
             Tries multiple sources in order; uses the first that succeeds.

    Args:
        force: 是否强制重新下载 / Whether to force re-download

    Returns:
        模型目录路径 / Model directory path
    """
    # 幂等：目录已存在且含模型文件则跳过 / Idempotent: skip if dir has model files
    if COSYVOICE_DIR.exists() and any(COSYVOICE_DIR.iterdir()) and not force:
        # 简单检查：含 .pt 或 .bin 或 config / Simple check for model files
        has_model = (
            any(COSYVOICE_DIR.glob("*.pt"))
            or any(COSYVOICE_DIR.glob("*.bin"))
            or any(COSYVOICE_DIR.glob("*.safetensors"))
        )
        if has_model:
            logger.info(f"✓ CosyVoice 模型已存在 / Model exists: {COSYVOICE_DIR}")
            return COSYVOICE_DIR
        logger.warning("CosyVoice 目录存在但无模型文件，重新下载 / Dir exists but no model files, re-downloading")

    COSYVOICE_DIR.mkdir(parents=True, exist_ok=True)

    # 强制重下时先清空目录 / Clear dir on force
    if force and COSYVOICE_DIR.exists():
        shutil.rmtree(COSYVOICE_DIR)
        COSYVOICE_DIR.mkdir(parents=True, exist_ok=True)

    logger.info("开始下载 CosyVoice2-0.5B 模型（约 2GB）/ Downloading CosyVoice2-0.5B (~2GB)")

    # 检查 git 是否可用 / Check git availability
    if not shutil.which("git"):
        raise RuntimeError(
            "git 命令不可用，无法下载 CosyVoice 模型 / "
            "git not found, cannot download CosyVoice model"
        )

    # 依次尝试各源 / Try each source in order
    last_error: Exception | None = None
    for source in COSYVOICE_SOURCES:
        src_name = source["name"]
        src_url = source["url"]
        logger.info(f"尝试从 {src_name} 下载 / Trying {src_name}: {src_url}")
        try:
            # git clone 到临时目录再移动 / Clone to temp then move
            tmp_clone = TTS_MODELS_DIR / "cosyvoice_clone_tmp"
            if tmp_clone.exists():
                shutil.rmtree(tmp_clone)

            result = subprocess.run(
                ["git", "clone", "--depth", "1", src_url, str(tmp_clone)],
                capture_output=True,
                text=True,
                timeout=1800,  # 30 分钟超时 / 30 min timeout
            )
            if result.returncode != 0:
                stderr = result.stderr.strip()[:500]
                logger.warning(f"{src_name} clone 失败 / {src_name} clone failed: {stderr}")
                last_error = RuntimeError(stderr)
                if tmp_clone.exists():
                    shutil.rmtree(tmp_clone, ignore_errors=True)
                continue

            # 移动到目标目录 / Move to destination
            if COSYVOICE_DIR.exists():
                shutil.rmtree(COSYVOICE_DIR)
            shutil.move(str(tmp_clone), str(COSYVOICE_DIR))

            # 移除 .git 目录（节省空间）/ Remove .git to save space
            git_dir = COSYVOICE_DIR / ".git"
            if git_dir.exists():
                shutil.rmtree(git_dir, ignore_errors=True)

            logger.info(f"✓ CosyVoice 模型从 {src_name} 下载成功 / Downloaded from {src_name}: {COSYVOICE_DIR}")
            return COSYVOICE_DIR
        except subprocess.TimeoutExpired:
            logger.warning(f"{src_name} clone 超时 / {src_name} clone timed out")
            last_error = TimeoutError("git clone timeout")
        except Exception as e:
            logger.warning(f"{src_name} 下载异常 / {src_name} download error: {e}")
            last_error = e

    raise RuntimeError(
        f"CosyVoice 模型下载失败（所有源均失败）/ "
        f"CosyVoice download failed (all sources failed): {last_error}\n"
        f"请手动下载 CosyVoice2-0.5B 到 {COSYVOICE_DIR} / "
        f"Please manually download CosyVoice2-0.5B to {COSYVOICE_DIR}"
    )


# ============================================================================
# 校验 / Verification
# ============================================================================

def verify_model(engine: str, voice_id: str | None = None) -> tuple[bool, str]:
    """校验模型文件完整性，返回(成功, 诊断信息) / Verify model integrity, returns (ok, diagnostics)

    中文：检查模型目录与关键文件是否存在，返回详细诊断信息。
    English: Checks model dir and key files exist; returns detailed diagnostics.
    """
    if engine == "sherpa":
        if not voice_id or voice_id not in SHERPA_MODELS:
            return False, f"未知 Sherpa 语音 ID / Unknown Sherpa voice ID: {voice_id}"
        model_name = SHERPA_MODELS[voice_id]["name"]
        dest_dir = SHERPA_DIR / voice_id
        if not dest_dir.is_dir():
            return False, f"模型目录不存在 / Model dir not found: {dest_dir}"
        onnx_path = dest_dir / f"{model_name}.onnx"
        tokens_path = dest_dir / "tokens.txt"
        diag_parts = [f"目录 / Dir: {dest_dir}"]
        if not onnx_path.is_file():
            diag_parts.append(f"缺失 .onnx 模型文件 / Missing .onnx: {onnx_path}")
        if not tokens_path.is_file():
            diag_parts.append(f"缺失 tokens.txt / Missing tokens.txt: {tokens_path}")
        ok = onnx_path.is_file() and tokens_path.is_file()
        return ok, "\n  ".join(diag_parts)
    elif engine == "cosyvoice":
        if not COSYVOICE_DIR.is_dir():
            return False, f"模型目录不存在 / Model dir not found: {COSYVOICE_DIR}"
        has_model = (
            any(COSYVOICE_DIR.glob("*.pt"))
            or any(COSYVOICE_DIR.glob("*.bin"))
            or any(COSYVOICE_DIR.glob("*.safetensors"))
        )
        if not has_model:
            return False, f"目录无模型文件（.pt/.bin/.safetensors）/ No model files in: {COSYVOICE_DIR}"
        return True, f"CosyVoice 模型目录 / Model dir: {COSYVOICE_DIR}"
    else:
        return False, f"未知引擎 / Unknown engine: {engine}"


# ============================================================================
# 主入口 / Main Entry
# ============================================================================

def main() -> int:
    """主入口 / Main entry point

    Returns:
        退出码 / Exit code (0=成功, 非0=失败)
    """
    parser = argparse.ArgumentParser(
        description="下载 TTS 模型到 runtimes/tts_models/ / "
                    "Download TTS models into runtimes/tts_models/",
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument(
        "--engine",
        choices=["sherpa", "cosyvoice", "all"],
        default="all",
        help="下载引擎模型 / Engine to download (default: all)",
    )
    parser.add_argument(
        "--lang",
        choices=["zh", "en", "all"],
        default=None,
        help="Sherpa 语音语言 / Sherpa voice language (default: from G2V_LANG or all)",
    )
    parser.add_argument(
        "--force",
        action="store_true",
        help="强制重新下载（覆盖已有）/ Force re-download (overwrite existing)",
    )
    args = parser.parse_args()

    # 解析语言：命令行 > 环境变量 > 默认 all / Resolve lang: CLI > env > default all
    lang = args.lang
    if lang is None:
        lang = os.environ.get("G2V_LANG", "all")
        # G2V_LANG 可能是 zh-CN/en-US，归一化 / Normalize G2V_LANG values
        if lang.startswith("zh"):
            lang = "zh"
        elif lang.startswith("en"):
            lang = "en"
        else:
            lang = "all"

    logger.info(f"目标目录 / Target: {TTS_MODELS_DIR}")
    logger.info(f"引擎 / Engine: {args.engine}, 语言 / Lang: {lang}")

    TTS_MODELS_DIR.mkdir(parents=True, exist_ok=True)

    errors: list[str] = []

    try:
        if args.engine in ("sherpa", "all"):
            langs = ["zh", "en"] if lang == "all" else [lang]
            for v in langs:
                try:
                    download_sherpa(v, args.force)
                except Exception as e:
                    logger.error(f"Sherpa {v} 下载失败 / Download failed: {e}")
                    errors.append(f"sherpa/{v}: {e}")

        if args.engine in ("cosyvoice", "all"):
            try:
                download_cosyvoice(args.force)
            except Exception as e:
                logger.error(f"CosyVoice 下载失败 / Download failed: {e}")
                errors.append(f"cosyvoice: {e}")
    except Exception as e:
        logger.error(f"TTS 模型下载异常 / TTS model download error: {e}")
        errors.append(str(e))

    # 汇总 / Summary
    print("\n" + "=" * 60)
    if errors:
        print(f"⚠ 部分模型下载失败 / Some downloads failed ({len(errors)}):")
        for err in errors:
            print(f"  - {err}")
        print("=" * 60)
        return 1

    print("✓ TTS 模型准备完成 / TTS models ready")
    # 列出已下载模型 / List downloaded models
    for engine_name, check_fn in [("sherpa", lambda v: verify_model("sherpa", v)),
                                   ("cosyvoice", lambda _: verify_model("cosyvoice"))]:
        if engine_name == "sherpa":
            for v in ["zh", "en"]:
                ok, diag = verify_model("sherpa", v)
                status = "✓" if ok else "✗"
                print(f"  {status} sherpa/{v}")
        else:
            ok, diag = verify_model("cosyvoice")
            status = "✓" if ok else "✗"
            print(f"  {status} cosyvoice")
    print(f"  目录 / Dir: {TTS_MODELS_DIR}")
    print("=" * 60)
    return 0


if __name__ == "__main__":
    sys.exit(main())
