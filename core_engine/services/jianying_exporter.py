"""
core_engine.services.jianying_exporter - 剪映草稿导出 / JianYing (CapCut) Draft Exporter

中文：将 game2video 的渲染结果导出为剪映/CapCut 的 draft_content.json 草稿格式。
     用户在剪映中打开后可继续精修（剪辑、调色、加特效、加贴纸等）。

     剪映草稿格式说明：
     - draft_content.json：主草稿文件，定义轨道、片段、特效等
     - draft_meta_info.json：元数据（时长、分辨率、创建时间）
     - 草稿目录结构：~/Movies/JianyingPro/User Data/Projects/com.lveditor.draft/{name}/
       Windows: %USERPROFILE%\\AppData\\Local\\JianyingPro\\User Data\\Projects\\com.lveditor.draft\\{name}\\

English: Exports game2video render results to JianYing/CapCut draft format (draft_content.json).
         Users can open in JianYing for further editing (cutting, color grading, effects, stickers).

技术要点 / Technical notes:
    - 草稿格式基于 JSON，含 tracks/segments/materials 三层结构
    - 视频片段的 duration 用微秒（1秒=1000000）
    - source_timerange 定义素材在源视频中的起止
    - target_timerange 定义片段在时间线上的位置
    - 参考开源项目：JianYingDraft / CapCutDraftAPI / pyJianYingDraft
"""

import json
import logging
import os
import shutil
import uuid
from datetime import datetime
from pathlib import Path
from typing import Any

from ..schemas.content_graph import ContentGraph

logger = logging.getLogger(__name__)


# ============================================================================
# 常量 / Constants
# ============================================================================

# 微秒单位 / Microsecond unit (剪映内部用微秒)
MICROSECOND = 1_000_000

# 默认分辨率 / Default resolution
DEFAULT_WIDTH = 1920
DEFAULT_HEIGHT = 1080

# 默认 FPS
DEFAULT_FPS = 30


# ============================================================================
# ID 生成 / ID Generation
# ============================================================================

def _new_id() -> str:
    """生成 32 位 hex ID（剪映格式）/ Generate 32-char hex ID"""
    return uuid.uuid4().hex


def _new_track_id() -> str:
    """生成带前缀的 track ID / Generate prefixed track ID"""
    return f"track_{_new_id()}"


def _new_segment_id() -> str:
    """生成带前缀的 segment ID / Generate prefixed segment ID"""
    return f"segment_{_new_id()}"


def _new_material_id() -> str:
    """生成带前缀的 material ID / Generate prefixed material ID"""
    return f"material_{_new_id()}"


# ============================================================================
# 草稿构建 / Draft Building
# ============================================================================

def export_to_jianying_draft(
    render_id: str,
    video_path: str,
    graph: ContentGraph,
    output_dir: str | Path,
    title: str | None = None,
    resolution: tuple[int, int] = (DEFAULT_WIDTH, DEFAULT_HEIGHT),
    fps: int = DEFAULT_FPS,
    audio_path: str | None = None,
    subtitle_path: str | None = None,
) -> dict[str, Any]:
    """导出为剪映草稿 / Export to JianYing draft

    中文：生成剪映可识别的 draft_content.json + draft_meta_info.json。
         产出的草稿包含：视频轨道（主视频）+ 音频轨道（配音）+ 字幕轨道（文本片段）。

    English: Generates JianYing-compatible draft_content.json + draft_meta_info.json.
             Draft contains: video track (main video) + audio track (narration) + text track (subtitle segments).

    Args:
        render_id: 渲染任务 ID（用于命名）/ Render task ID
        video_path: 主视频文件路径 / Main video file path
        graph: Content Graph（提供场景时间线与旁白）/ Content Graph (scene timeline + narration)
        output_dir: 输出目录（草稿文件夹）/ Output dir (draft folder)
        title: 草稿标题，None 用 graph.title / Draft title
        resolution: 分辨率 (width, height) / Resolution
        fps: 帧率 / FPS
        audio_path: 配音文件路径（可选）/ Narration audio path (optional)
        subtitle_path: SRT/ASS 字幕文件路径（可选，用于文本轨道）/ Subtitle file (optional)

    Returns:
        {
            "draft_dir": 草稿目录路径 / Draft directory path,
            "draft_content": draft_content.json 路径,
            "draft_meta": draft_meta_info.json 路径,
            "video_copied": 视频文件是否已复制到草稿目录,
        }
    """
    output_dir = Path(output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    # 草稿标题 / Draft title
    draft_name = title or graph.title or f"game2video-{render_id[:8]}"
    # 中文：剪映草稿名不能含特殊字符
    # English: JianYing draft name cannot contain special chars
    safe_name = "".join(c for c in draft_name if c.isalnum() or c in "-_ ").strip() or f"g2v-{render_id[:8]}"

    # 复制视频到草稿目录（剪映要求素材相对可访问）/ Copy video to draft dir
    video_file = Path(video_path)
    video_copied = False
    if video_file.exists():
        # 中文：将视频复制到草稿目录下，避免剪映找不到源文件
        # English: Copy video into draft dir so JianYing can find it
        target_video = output_dir / video_file.name
        if not target_video.exists():
            shutil.copy2(video_file, target_video)
        video_path = str(target_video)
        video_copied = True

    # 计算总时长（微秒）/ Compute total duration (microseconds)
    total_duration_us = int(graph.total_duration * MICROSECOND)
    width, height = resolution

    # ===== 构建 materials（素材）/ Build materials =====
    materials: dict[str, Any] = {
        "videos": [],
        "audios": [],
        "texts": [],
        "stickers": [],
        "animations": [],
        "video_effects": [],
        "audio_effects": [],
        "transitions": [],
        "sound_channels": [],
        "material_animations": [],
        "material_colors": [],
    }

    # 主视频素材 / Main video material
    video_material_id = _new_material_id()
    materials["videos"].append({
        "id": video_material_id,
        "type": "video",
        "path": video_path,
        "duration": total_duration_us,
        "width": width,
        "height": height,
        "fps": fps,
        "material_name": Path(video_path).stem,
        "local_id": _new_id(),
        "local_material_id": _new_id(),
        "is_ai_generate_content": False,
        "extra_material_option": 0,
        "source_platform": 0,
        "team_id": "",
        "copyright": True,
    })

    # 配音素材（可选）/ Narration material (optional)
    audio_material_id: str | None = None
    if audio_path and Path(audio_path).exists():
        audio_material_id = _new_material_id()
        materials["audios"].append({
            "id": audio_material_id,
            "type": "audio",
            "path": audio_path,
            "duration": total_duration_us,
            "material_name": Path(audio_path).stem,
            "local_id": _new_id(),
            "local_material_id": _new_id(),
            "source_platform": 0,
            "team_id": "",
        })

    # ===== 构建 tracks（轨道）/ Build tracks =====
    tracks: list[dict[str, Any]] = []

    # 视频轨道 / Video track
    video_segments = []
    video_segment_id = _new_segment_id()
    video_segments.append({
        "id": video_segment_id,
        "track_id": "track_video_main",
        "source_timerange": {
            "id": _new_id(),
            "duration": total_duration_us,
            "start": 0,
        },
        "target_timerange": {
            "id": _new_id(),
            "duration": total_duration_us,
            "start": 0,
        },
        "source": video_path,
        "duration": total_duration_us,
        "material_id": video_material_id,
        "common_keyframes": [],
        "folding": False,
        "render_index": 0,
        "clip": {
            "id": _new_id(),
            "transform": {"x": 0, "y": 0},
            "scale": {"x": 1.0, "y": 1.0},
        },
        "is_placeholder": False,
        "is_overlay": False,
        "extra_material_option": 0,
    })
    tracks.append({
        "id": "track_video_main",
        "type": "video",
        "segments": video_segments,
        "attribute": 0,
        "flag": 0,
        "is_overlay": False,
        "is_hidden": False,
        "volume": 1.0,
        "render_index": 0,
    })

    # 音频轨道（配音）/ Audio track (narration)
    if audio_material_id:
        audio_segments = [{
            "id": _new_segment_id(),
            "track_id": "track_audio_narration",
            "source_timerange": {
                "id": _new_id(),
                "duration": total_duration_us,
                "start": 0,
            },
            "target_timerange": {
                "id": _new_id(),
                "duration": total_duration_us,
                "start": 0,
            },
            "source": audio_path,
            "duration": total_duration_us,
            "material_id": audio_material_id,
            "common_keyframes": [],
            "folding": False,
            "render_index": 1,
            "is_placeholder": False,
            "source_platform": 0,
        }]
        tracks.append({
            "id": "track_audio_narration",
            "type": "audio",
            "segments": audio_segments,
            "attribute": 0,
            "flag": 0,
            "is_overlay": False,
            "is_hidden": False,
            "volume": 1.0,
            "render_index": 1,
        })

    # 字幕轨道（按场景生成文本片段）/ Text track (per-scene text segments)
    text_segments = []
    current_time_us = 0
    for scene in graph.scenes:
        if not scene.narration:
            current_time_us += int(scene.duration * MICROSECOND)
            continue
        scene_duration_us = int(scene.duration * MICROSECOND)
        text_material_id = _new_material_id()
        materials["texts"].append({
            "id": text_material_id,
            "type": "subtitle",
            "text": scene.narration,
            "duration": scene_duration_us,
            "local_id": _new_id(),
            "local_material_id": _new_id(),
            "content": json.dumps({
                "styles": [{
                    "start": 0,
                    "end": len(scene.narration),
                    "style_id": "default",
                }],
                "text": scene.narration,
            }, ensure_ascii=False),
        })
        text_segments.append({
            "id": _new_segment_id(),
            "track_id": "track_text_subtitle",
            "target_timerange": {
                "id": _new_id(),
                "duration": scene_duration_us,
                "start": current_time_us,
            },
            "material_id": text_material_id,
            "common_keyframes": [],
            "folding": False,
            "render_index": 2,
            "is_placeholder": False,
            "clip": {
                "id": _new_id(),
                "transform": {"x": 0, "y": 0},
                "scale": {"x": 1.0, "y": 1.0},
            },
        })
        current_time_us += scene_duration_us

    if text_segments:
        tracks.append({
            "id": "track_text_subtitle",
            "type": "text",
            "segments": text_segments,
            "attribute": 0,
            "flag": 0,
            "is_overlay": False,
            "is_hidden": False,
            "volume": 1.0,
            "render_index": 2,
        })

    # ===== 构建 draft_content / Build draft_content =====
    draft_content = {
        "id": _new_id(),
        "canvas_id": _new_id(),
        "duration": total_duration_us,
        "create_time": int(datetime.now().timestamp()),
        "version": "3.0.0",  # 剪映草稿格式版本 / Draft format version
        # 画布配置 / Canvas config
        "canvas_config": {
            "width": width,
            "height": height,
            "ratio": "original",
        },
        # 素材 / Materials
        "materials": materials,
        # 轨道 / Tracks
        "tracks": tracks,
        # 其他元数据 / Other meta
        "fps": fps,
        "duration_data": {
            "id": _new_id(),
            "data_type": "draft_duration",
            "value": total_duration_us,
        },
        "platform": {
            "os": os.uname().sysname if hasattr(os, "uname") else "Unknown",
            "app_id": 1,
            "device_id": _new_id(),
        },
    }

    # ===== 构建 draft_meta_info / Build draft_meta_info =====
    draft_meta = {
        "id": _new_id(),
        "draft_name": safe_name,
        "draft_id": _new_id(),
        "duration": total_duration_us,
        "create_time": int(datetime.now().timestamp()),
        "modify_time": int(datetime.now().timestamp()),
        "cover_url": "",
        "version": "3.0.0",
        "canvas_config": {
            "width": width,
            "height": height,
            "ratio": "original",
        },
        "draft_type": 0,
        "is_from_deeplink": 0,
    }

    # ===== 写入文件 / Write files =====
    draft_content_path = output_dir / "draft_content.json"
    draft_meta_path = output_dir / "draft_meta_info.json"

    draft_content_path.write_text(
        json.dumps(draft_content, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    draft_meta_path.write_text(
        json.dumps(draft_meta, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )

    logger.info(
        f"剪映草稿导出完成 / JianYing draft exported: {output_dir} "
        f"(tracks={len(tracks)}, duration={graph.total_duration:.1f}s)"
    )

    return {
        "draft_dir": str(output_dir),
        "draft_name": safe_name,
        "draft_content": str(draft_content_path),
        "draft_meta": str(draft_meta_path),
        "video_copied": video_copied,
        "tracks_count": len(tracks),
        "duration_us": total_duration_us,
    }
