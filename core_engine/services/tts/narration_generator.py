"""
core_engine.services.tts.narration_generator - LLM 旁白生成器 / LLM Narration Generator

中文：调用 LLM 为单个场景生成旁白文本，根据场景元数据（名称、时长、角色、动作）
     和项目 prompt 生成与画面同步、时长适配的旁白。
English: Calls LLM to generate narration text for a single scene, based on scene
         metadata (name, duration, characters, actions) and project prompt,
         producing narration synced with visuals and scene duration.

设计要点 / Design notes:
    - 不自动写库，仅返回文本，由调用方决定是否保存（符合「可编辑」设计）
      Does NOT auto-save; returns text only, caller decides whether to save
    - 估算目标字数：中文约 4 字/秒，英文约 2.5 词/秒，留 10% 余量
      Estimates target char/word count from duration (CN ~4 chars/s, EN ~2.5 words/s, 10% margin)
    - 使用当前激活的 LLM Provider（可能是云端或本地 Ollama）
      Uses the currently active LLM provider (cloud or local Ollama)
"""

import logging
from typing import Any

from ...schemas.content_graph import Scene

logger = logging.getLogger(__name__)


# ============================================================================
# 提示词构建 / Prompt Construction
# ============================================================================

def _detect_lang(text: str) -> str:
    """检测文本语言 / Detect text language

    中文：简单判断，含中文字符则视为中文。
    English: Simple detection; if contains CJK characters, treat as Chinese.

    Args:
        text: 待检测文本 / Text to detect

    Returns:
        "zh" 或 "en" / "zh" or "en"
    """
    for ch in text:
        if '\u4e00' <= ch <= '\u9fff':
            return "zh"
    return "en"


def _estimate_target_length(duration: float, lang: str) -> tuple[int, str]:
    """根据场景时长估算目标字数 / Estimate target text length from scene duration

    中文：中文约 4 字/秒，英文约 2.5 词/秒，留 10% 余量避免溢出。
    English: Chinese ~4 chars/s, English ~2.5 words/s, 10% margin to avoid overflow.

    Args:
        duration: 场景时长（秒）/ Scene duration (seconds)
        lang: 语言 / Language

    Returns:
        (目标数量, 单位说明) / (target count, unit description)
    """
    if lang == "zh":
        # 中文：4 字/秒，留 10% 余量 / Chinese: 4 chars/s, 10% margin
        target = int(duration * 4 * 0.9)
        return max(target, 10), "字 / chars"
    else:
        # 英文：2.5 词/秒，留 10% 余量 / English: 2.5 words/s, 10% margin
        target = int(duration * 2.5 * 0.9)
        return max(target, 5), "词 / words"


def _build_system_prompt(lang: str) -> str:
    """构建系统提示词 / Build system prompt

    中文：指导 LLM 作为旁白编剧，生成与画面同步、时长适配的旁白。
    English: Instructs LLM as a narration writer, generating narration synced
             with visuals and fitting scene duration.
    """
    if lang == "zh":
        return (
            "你是一位专业的游戏视频旁白编剧。\n"
            "你的任务是根据场景信息生成旁白文本，要求：\n"
            "1. 旁白内容与场景画面同步，描述场景中的关键动作与氛围\n"
            "2. 旁白字数必须适配场景时长（中文约 4 字/秒），不要超出\n"
            "3. 语言简洁、生动、有画面感\n"
            "4. 仅输出旁白文本本身，不要输出任何解释、标注或 JSON\n"
            "5. 不要包含场景标题、编号等元信息"
        )
    return (
        "You are a professional game video narration writer.\n"
        "Your task is to generate narration text based on scene info. Requirements:\n"
        "1. Narration should sync with scene visuals, describing key actions and atmosphere\n"
        "2. Word count must fit scene duration (English ~2.5 words/s), do not exceed\n"
        "3. Language should be concise, vivid, and visual\n"
        "4. Output ONLY the narration text, no explanations, labels, or JSON\n"
        "5. Do not include scene titles, numbers, or other metadata"
    )


def _build_user_prompt(
    scene: Scene,
    project_prompt: str,
    extra_prompt: str,
    lang: str,
) -> str:
    """构建用户消息 / Build user message

    中文：将场景元数据、项目 prompt、用户额外提示组装为用户消息。
    English: Assembles scene metadata, project prompt, and user extra prompt into user message.
    """
    target_count, unit = _estimate_target_length(scene.duration, lang)

    # 角色摘要 / Character summary
    char_names = [c.get("name", c.get("id", "")) for c in scene.characters] if scene.characters else []
    char_str = "、".join(char_names) if lang == "zh" else ", ".join(char_names)

    # 动作摘要 / Action summary
    action_summary = []
    for a in scene.actions:
        action_summary.append(f"{a.skill}(@{a.start_time:.1f}s, {a.duration:.1f}s)")

    if lang == "zh":
        parts = [
            f"## 场景信息 / Scene Info",
            f"- 场景名称: {scene.name}",
            f"- 场景时长: {scene.duration:.1f} 秒",
            f"- 目标字数: 约 {target_count} {unit}",
        ]
        if char_str:
            parts.append(f"- 角色: {char_str}")
        if action_summary:
            parts.append(f"- 动作: {'; '.join(action_summary)}")
        if scene.text_overlays:
            overlay_texts = [o.get("text", "") for o in scene.text_overlays if o.get("text")]
            if overlay_texts:
                parts.append(f"- 字幕/标题: {'; '.join(overlay_texts)}")
        parts.append(f"\n## 项目主题 / Project Theme\n{project_prompt}")
        if extra_prompt:
            parts.append(f"\n## 额外要求 / Extra Requirements\n{extra_prompt}")
        parts.append(f"\n请生成该场景的旁白文本（约 {target_count} {unit}）：")
    else:
        parts = [
            f"## Scene Info",
            f"- Scene name: {scene.name}",
            f"- Scene duration: {scene.duration:.1f}s",
            f"- Target length: ~{target_count} {unit}",
        ]
        if char_str:
            parts.append(f"- Characters: {char_str}")
        if action_summary:
            parts.append(f"- Actions: {'; '.join(action_summary)}")
        if scene.text_overlays:
            overlay_texts = [o.get("text", "") for o in scene.text_overlays if o.get("text")]
            if overlay_texts:
                parts.append(f"- Overlays: {'; '.join(overlay_texts)}")
        parts.append(f"\n## Project Theme\n{project_prompt}")
        if extra_prompt:
            parts.append(f"\n## Extra Requirements\n{extra_prompt}")
        parts.append(f"\nGenerate narration for this scene (~{target_count} {unit}):")

    return "\n".join(parts)


# ============================================================================
# 旁白生成主函数 / Main Narration Generation
# ============================================================================

async def generate_scene_narration(
    scene: Scene,
    project_prompt: str,
    extra_prompt: str = "",
    llm: Any = None,
) -> str:
    """调用 LLM 为单个场景生成旁白文本 / Call LLM to generate narration for a scene

    中文：根据场景元数据与项目主题，调用 LLM 生成适配时长的旁白文本。
         不自动写库，仅返回文本。
    English: Generates narration text fitting scene duration via LLM, based on
             scene metadata and project theme. Does NOT auto-save; returns text only.

    Args:
        scene: 场景对象 / Scene object
        project_prompt: 项目主题/需求 / Project theme/requirement
        extra_prompt: 用户额外提示词 / User's extra prompt
        llm: LLM Provider 实例（None 则用 get_provider()）/ LLM provider (None = default)

    Returns:
        生成的旁白文本 / Generated narration text

    Raises:
        Exception: LLM 调用失败 / LLM call failed
    """
    if llm is None:
        from ..llm.manager import get_provider
        llm = get_provider()

    # 检测语言 / Detect language
    lang = _detect_lang(project_prompt + " " + scene.name + " " + extra_prompt)

    # 构建提示词 / Build prompts
    system_prompt = _build_system_prompt(lang)
    user_prompt = _build_user_prompt(scene, project_prompt, extra_prompt, lang)

    # LLM 消息结构 / LLM message structure
    # 中文：复用 llm.provider 的 Message dataclass（role/content 属性）
    # English: Reuse Message dataclass from llm.provider (role/content attrs)
    from ..llm.provider import Message
    messages = [
        Message(role="system", content=system_prompt),
        Message(role="user", content=user_prompt),
    ]

    logger.info(
        f"生成场景旁白 / Generating scene narration: scene={scene.id} "
        f"({scene.name}), duration={scene.duration:.1f}s, lang={lang}"
    )

    # 调用 LLM / Call LLM
    # 中文：max_tokens 限制为 512，避免过长溢出 / Limit to 512 tokens to avoid overflow
    resp = await llm.chat(
        messages=messages,
        temperature=0.7,
        max_tokens=512,
    )

    # 提取文本 / Extract text
    narration = resp.content.strip() if hasattr(resp, "content") else str(resp).strip()

    logger.info(
        f"场景旁白生成完成 / Scene narration generated: scene={scene.id}, "
        f"length={len(narration)}"
    )
    return narration
