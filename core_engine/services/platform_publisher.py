"""
core_engine.services.platform_publisher - 短视频平台发布器 / Short-Video Platform Publisher

中文：将生成好的视频发布到短视频平台（抖音/B 站/YouTube/TikTok）。
     由于各平台 API 复杂且需要 OAuth 授权，本模块提供"导出+引导"模式：
       1. 生成符合各平台规格的视频（尺寸/时长/格式）
       2. 提供发布引导（跳转平台网页 + 自动填标题/描述）
       3. 对支持 API 的平台（如 B 站）提供真实上传

     当前阶段：提供引导式发布 + B 站 API 雏形，其他平台先做引导。

English: Publishes generated videos to short-video platforms.
         Since platform APIs are complex and need OAuth, this module offers
         "export + guide" mode:
           1. Generate platform-spec-compliant video (size/duration/format)
           2. Provide publishing guidance (open platform web + prefill title/desc)
           3. For platforms with APIs (e.g., Bilibili), perform real upload

技术要点 / Technical notes:
    - 抖音/TikTok 无公开 API，必须通过 App 跳转或剪映分发
    - B 站有公开 API（bilibili-API-collect 开源文档）
    - YouTube 有 Data API v3（需 OAuth 2.0 + quota）
    - 微信视频号无公开 API
"""

import json
import logging
import urllib.parse
import urllib.request
from dataclasses import dataclass
from pathlib import Path
from typing import Any

logger = logging.getLogger(__name__)


# ============================================================================
# 平台规格定义 / Platform Specifications
# ============================================================================

@dataclass
class PlatformSpec:
    """平台规格 / Platform specification"""
    id: str
    name_zh: str
    name_en: str
    emoji: str
    # 推荐分辨率（宽×高）/ Recommended resolution
    recommended_resolution: tuple[int, int]
    # 最大时长（秒）/ Max duration in seconds
    max_duration_sec: int
    # 推荐格式 / Recommended format
    recommended_format: str
    # 最大文件大小（MB）/ Max file size in MB
    max_file_size_mb: int
    # 发布 URL 模板 / Publish URL template
    publish_url: str
    # 是否支持 API 上传 / Whether API upload is supported
    supports_api_upload: bool
    # API 文档链接 / API docs URL
    api_docs_url: str | None = None


# 平台规格清单 / Platform specs
PLATFORMS: dict[str, PlatformSpec] = {
    "douyin": PlatformSpec(
        id="douyin",
        name_zh="抖音",
        name_en="Douyin",
        emoji="🎵",
        recommended_resolution=(1080, 1920),  # 9:16 竖屏
        max_duration_sec=600,
        recommended_format="mp4 (H.264 + AAC)",
        max_file_size_mb=500,
        publish_url="https://creator.douyin.com/creator-micro/content/upload",
        supports_api_upload=False,
        api_docs_url=None,
    ),
    "bilibili": PlatformSpec(
        id="bilibili",
        name_zh="B 站",
        name_en="Bilibili",
        emoji="📺",
        recommended_resolution=(1920, 1080),  # 16:9 横屏
        max_duration_sec=3600,
        recommended_format="mp4 (H.264 + AAC)",
        max_file_size_mb=8192,  # 8GB
        publish_url="https://member.bilibili.com/platform/upload/video/frame",
        supports_api_upload=True,
        api_docs_url="https://github.com/SocialSisterYi/bilibili-API-collect",
    ),
    "youtube": PlatformSpec(
        id="youtube",
        name_zh="YouTube Shorts",
        name_en="YouTube Shorts",
        emoji="▶️",
        recommended_resolution=(1080, 1920),  # 9:16 竖屏
        max_duration_sec=180,  # Shorts 限 3 分钟
        recommended_format="mp4 (H.264 + AAC)",
        max_file_size_mb=25600,  # 25GB
        publish_url="https://www.youtube.com/upload",
        supports_api_upload=True,
        api_docs_url="https://developers.google.com/youtube/v3/docs/videos/insert",
    ),
    "tiktok": PlatformSpec(
        id="tiktok",
        name_zh="TikTok",
        name_en="TikTok",
        emoji="🎶",
        recommended_resolution=(1080, 1920),  # 9:16 竖屏
        max_duration_sec=600,
        recommended_format="mp4 (H.264 + AAC)",
        max_file_size_mb=2870,
        publish_url="https://www.tiktok.com/upload",
        supports_api_upload=False,
        api_docs_url=None,
    ),
    "wechat": PlatformSpec(
        id="wechat",
        name_zh="视频号",
        name_en="WeChat Channels",
        emoji="💚",
        recommended_resolution=(1080, 1920),  # 9:16 竖屏
        max_duration_sec=900,
        recommended_format="mp4 (H.264 + AAC)",
        max_file_size_mb=1024,
        publish_url="https://channels.weixin.qq.com/platform/post/create",
        supports_api_upload=False,
        api_docs_url=None,
    ),
    "xiaohongshu": PlatformSpec(
        id="xiaohongshu",
        name_zh="小红书",
        name_en="Xiaohongshu (RED)",
        emoji="📕",
        recommended_resolution=(1080, 1920),
        max_duration_sec=600,
        recommended_format="mp4 (H.264 + AAC)",
        max_file_size_mb=1024,
        publish_url="https://creator.xiaohongshu.com/publish/publish",
        supports_api_upload=False,
        api_docs_url=None,
    ),
}


# ============================================================================
# 规格检查 / Specification Check
# ============================================================================

def check_video_compliance(
    video_path: str,
    platform_id: str,
    duration_sec: float,
    file_size_mb: float,
    resolution: tuple[int, int] | None = None,
) -> dict[str, Any]:
    """检查视频是否符合平台规格 / Check if video complies with platform spec

    Args:
        video_path: 视频文件路径 / Video file path
        platform_id: 平台 ID / Platform ID
        duration_sec: 视频时长（秒）/ Video duration
        file_size_mb: 文件大小（MB）/ File size
        resolution: 分辨率（可选）/ Resolution (optional)

    Returns:
        {
            "platform": 平台 ID,
            "compliant": 是否全部合规,
            "issues": [问题清单],
            "warnings": [警告清单],
            "spec": 平台规格,
        }
    """
    spec = PLATFORMS.get(platform_id)
    if not spec:
        return {
            "platform": platform_id,
            "compliant": False,
            "issues": [f"未知平台 / Unknown platform: {platform_id}"],
            "warnings": [],
            "spec": None,
        }

    issues: list[str] = []
    warnings: list[str] = []

    # 时长检查 / Duration check
    if duration_sec > spec.max_duration_sec:
        issues.append(
            f"时长 {duration_sec:.1f}s 超过 {spec.name_zh} 限制 {spec.max_duration_sec}s / "
            f"Duration {duration_sec:.1f}s exceeds {spec.name_en} limit {spec.max_duration_sec}s"
        )

    # 文件大小检查 / File size check
    if file_size_mb > spec.max_file_size_mb:
        issues.append(
            f"文件 {file_size_mb:.1f}MB 超过限制 {spec.max_file_size_mb}MB / "
            f"File {file_size_mb:.1f}MB exceeds limit {spec.max_file_size_mb}MB"
        )

    # 分辨率检查（仅警告）/ Resolution check (warning only)
    if resolution and resolution != spec.recommended_resolution:
        w, h = resolution
        rw, rh = spec.recommended_resolution
        warnings.append(
            f"当前分辨率 {w}×{h}，推荐 {rw}×{rh}（{spec.name_zh}）/ "
            f"Current {w}x{h}, recommended {rw}x{rh} ({spec.name_en})"
        )

    return {
        "platform": platform_id,
        "compliant": len(issues) == 0,
        "issues": issues,
        "warnings": warnings,
        "spec": {
            "id": spec.id,
            "name": spec.name_zh,
            "recommended_resolution": list(spec.recommended_resolution),
            "max_duration_sec": spec.max_duration_sec,
            "max_file_size_mb": spec.max_file_size_mb,
            "supports_api_upload": spec.supports_api_upload,
        },
    }


# ============================================================================
# 引导式发布 / Guided Publishing
# ============================================================================

def build_publish_url(
    platform_id: str,
    title: str | None = None,
    description: str | None = None,
    tags: list[str] | None = None,
) -> dict[str, Any]:
    """构建平台发布 URL（带预填参数）/ Build platform publish URL with prefilled params

    中文：生成各平台的发布页面 URL，尽可能预填标题/描述/标签。
         抖音/TikTok 不支持 URL 预填，仅返回发布页 URL。
         B 站/YouTube 等支持 URL 参数预填。

    English: Generate platform publish page URLs with prefilled title/desc/tags where possible.
             Douyin/TikTok don't support URL prefill; only return publish page URL.

    Args:
        platform_id: 平台 ID / Platform ID
        title: 标题 / Title
        description: 描述 / Description
        tags: 标签列表 / Tag list

    Returns:
        {
            "platform": 平台 ID,
            "url": 发布页 URL,
            "prefilled": 是否支持预填,
            "title": 预填标题,
            "description": 预填描述,
            "tags": 预填标签,
            "instructions": 用户操作指引,
        }
    """
    spec = PLATFORMS.get(platform_id)
    if not spec:
        return {
            "platform": platform_id,
            "url": "",
            "prefilled": False,
            "error": f"未知平台 / Unknown platform: {platform_id}",
        }

    # 标签处理 / Process tags
    tag_str = " ".join(f"#{t.lstrip('#')}" for t in (tags or [])) if tags else ""

    # 各平台 URL 构建 / Build URL per platform
    url = spec.publish_url
    prefilled = False
    instructions_zh = ""
    instructions_en = ""

    if platform_id == "bilibili":
        # B 站支持部分预填 / Bilibili supports partial prefill
        params = {}
        if title:
            params["title"] = title
        if description or tag_str:
            params["desc"] = f"{description or ''}\n\n{tag_str}".strip()
        if params:
            url = f"{spec.publish_url}?{urllib.parse.urlencode(params)}"
            prefilled = True
        instructions_zh = "在 B 站发布页选择分区、上传视频、确认标题描述后发布"
        instructions_en = "On Bilibili: select category, upload video, confirm title/desc, publish"

    elif platform_id == "youtube":
        # YouTube 支持部分预填 / YouTube supports partial prefill
        params = {}
        if title:
            params["title"] = title
        full_desc = f"{description or ''}\n\n{tag_str}".strip()
        if full_desc:
            params["description"] = full_desc
        if params:
            url = f"{spec.publish_url}?{urllib.parse.urlencode(params)}"
            prefilled = True
        instructions_zh = "登录 Google 账号，上传视频，确认信息后发布"
        instructions_en = "Sign in to Google, upload video, confirm info, publish"

    else:
        # 抖音/TikTok/视频号/小红书不支持预填 / No prefill support
        instructions_zh = f"打开{spec.name_zh}发布页，手动上传视频并填写信息（标题/描述已复制到剪贴板）"
        instructions_en = f"Open {spec.name_en} publish page, manually upload and fill info (title/desc copied to clipboard)"

    return {
        "platform": platform_id,
        "platform_name": spec.name_zh,
        "emoji": spec.emoji,
        "url": url,
        "prefilled": prefilled,
        "title": title,
        "description": description,
        "tags": tags or [],
        "tag_string": tag_str,
        "instructions": {"zh": instructions_zh, "en": instructions_en},
        "supports_api_upload": spec.supports_api_upload,
    }


def list_platforms() -> list[dict[str, Any]]:
    """列出所有支持的平台 / List all supported platforms

    Returns:
        平台规格列表 / Platform spec list
    """
    return [
        {
            "id": spec.id,
            "name": spec.name_zh,
            "name_en": spec.name_en,
            "emoji": spec.emoji,
            "recommended_resolution": list(spec.recommended_resolution),
            "max_duration_sec": spec.max_duration_sec,
            "max_file_size_mb": spec.max_file_size_mb,
            "recommended_format": spec.recommended_format,
            "publish_url": spec.publish_url,
            "supports_api_upload": spec.supports_api_upload,
            "api_docs_url": spec.api_docs_url,
        }
        for spec in PLATFORMS.values()
    ]
