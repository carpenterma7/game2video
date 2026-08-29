"""
core_engine.services.error_parser - Godot 错误解析器 / Godot Error Parser

中文：将 Godot 各类错误输出结构化，供自动修复闭环使用。
     Godot 4.x 错误格式多样，需分别匹配。
English: Structures various Godot error outputs for the auto-repair loop.
         Godot 4.x has multiple error formats, matched separately.

支持的错误格式 / Supported error formats:
    1. SCRIPT ERROR（运行时脚本错误 / runtime script error）
    2. Parse Error（GDScript 解析错误 / parse error, syntax/type）
    3. ERROR（引擎级错误 / engine-level error）
    4. 导出错误（export error）
    5. WARNING（警告 / warning，可选收集）
"""

import re
from typing import Literal

# 错误类型 / Error type
# 注：移除未使用的 compiler 类型（解析器从不产生该类型）/ Note: removed unused
# 'compiler' type (the parser never produces it).
ErrorType = Literal["parse", "script", "runtime", "export", "warning"]

# 中文：Godot 的 stderr 自带 ANSI 颜色码（如 ESC[1;35mSCRIPT ERROR:ESC[0;95m），
#      颜色码插在关键位置会使所有错误正则全部失配，导致修复闭环把
#      "脚本报错"误判为"成功"→ 视频黑屏/静止。解析前必须剥离。
# English: Godot's stderr carries ANSI color codes (e.g.
#          ESC[1;35mSCRIPT ERROR:ESC[0;95m) inserted right at match-critical
#          positions, which breaks every error regex and makes the repair loop
#          misjudge script failures as success → black/frozen video. Strip
#          them before parsing.
_ANSI_RE = re.compile(r"\x1b\[[0-9;]*m")


# ============================================================================
# 错误匹配模式 / Error Patterns
# ============================================================================

# Godot 4.x 错误输出有多种格式，需分别匹配 / Multiple formats, matched separately
# 每个元素：(类型, 编译正则) / Each: (type, compiled regex)
PATTERNS: list[tuple[str, re.Pattern]] = [
    # 1. SCRIPT ERROR（运行时脚本错误 / runtime script error）
    #   SCRIPT ERROR: Method "foo" not found in object
    #   File "res://scripts/main.gd", line 10
    ("script", re.compile(
        r'SCRIPT ERROR:\s*(.+?)\s*\n\s*File "([^"]+)",\s*line\s*(\d+)',
        re.MULTILINE,
    )),
    # 2. Parse Error（GDScript 解析错误，语法/类型 / parse error, syntax/type）
    #   scripts/main.gd:10 - Parse Error: Could not find "foo" in "bar"
    ("parse", re.compile(
        r'^(.+?):(\d+)\s*-\s*Parse Error:\s*(.+)$',
        re.MULTILINE,
    )),
    # 3. ERROR（引擎级错误，如节点不存在 / engine-level error）
    #   ERROR: Node not found: "Player"
    #   File "res://scripts/main.gd", line 15
    ("runtime", re.compile(
        r'ERROR:\s*(.+?)\s*\n\s*(?:at:\s*)?File "([^"]+)",\s*line\s*(\d+)',
        re.MULTILINE,
    )),
    # 4. 编译/导出错误（export error）
    #   Can't open export preset file: ...
    #   收紧匹配：要求行内包含 "export" 关键字，避免误匹配通用
    #   "Failed to load ..." 等非导出错误 / Tightened: requires the word
    #   "export" in the line to avoid matching generic "Failed to ..." lines
    ("export", re.compile(
        r"(?:Can't|Failed to|Unable to)\s+(.*\bexport\b.*)",
        re.MULTILINE,
    )),
    # 5. WARNING（潜在问题，非致命，可选收集 / potential issue, non-fatal, optional）
    ("warning", re.compile(
        r'WARNING:\s*(.+?)(?:\n|$)',
        re.MULTILINE,
    )),
]


# ============================================================================
# 解析函数 / Parse Functions
# ============================================================================

def parse_godot_errors(
    stderr: str,
    include_warnings: bool = False,
) -> list[dict]:
    """解析 Godot stderr，返回结构化错误列表 / Parse Godot stderr into structured errors

    中文：识别5种错误格式，去重（同一 file:line:message 只记一次），
         按文件+行号排序便于修复定位。
    English: Identifies 5 error formats, deduplicates (same file:line:message once),
             sorted by file+line for repair localization.

    Args:
        stderr: Godot 的 stderr 输出 / Godot stderr output
        include_warnings: 是否收集警告 / Whether to collect warnings

    Returns:
        错误列表 [{file, line, type, message, severity}]
        Error list
    """
    errors: list[dict] = []
    seen: set[tuple] = set()  # 去重集合 / dedup set

    # 中文：先剥离 ANSI 颜色码，否则 ESC 序列插在 "SCRIPT ERROR:" 与消息
    #      之间，所有模式都会失配（见 _ANSI_RE 注释）。
    # English: Strip ANSI color codes first — otherwise ESC sequences sit
    #          between "SCRIPT ERROR:" and the message, defeating every
    #          pattern (see _ANSI_RE comment).
    stderr = _ANSI_RE.sub("", stderr)

    for err_type, pattern in PATTERNS:
        # 警告默认不收集 / Skip warnings unless requested
        if err_type == "warning" and not include_warnings:
            continue
        for m in pattern.finditer(stderr):
            groups = m.groups()
            # 不同 pattern 的 group 顺序不同，统一提取 / Unify group order
            if err_type in ("script", "runtime"):
                # message, file, line
                message, file, line = groups[0], groups[1], groups[2]
            elif err_type == "parse":
                # file, line, message
                file, line, message = groups[0], groups[1], groups[2]
            else:
                # export / warning: 只有 message
                message = groups[0]
                file = None
                line = None

            key = (file, line, message)
            if key in seen:
                continue
            seen.add(key)
            errors.append({
                "file": file,
                "line": int(line) if line else None,
                "type": err_type,
                "message": message.strip(),
                "severity": "warning" if err_type == "warning" else "error",
            })

    # ------------------------------------------------------------------
    # 中文：兜底匹配——Godot 4.4 脚本编译失败时的两种输出不带 "File" 行，
    #      上面的正则均无法命中，导致解析错误完全漏检（修复闭环误判成功，
    #      视频黑屏/静止）：
    #        a) ERROR: Failed to load script "res://scripts/main.gd" with error "Parse error".
    #        b) SCRIPT ERROR: Parse Error: <具体原因>（编译期错误，无 File 行）
    # English: Fallback matches — two Godot 4.4 script-compile failure outputs
    #          carry no "File" line and escape every pattern above (the repair
    #          loop then falsely reports success, yielding black/frozen video):
    #          a) ERROR: Failed to load script "..." with error "Parse error".
    #          b) SCRIPT ERROR: Parse Error: <reason> (compile-time, no File line)
    # ------------------------------------------------------------------
    m = re.search(
        r'ERROR:\s*Failed to load script "([^"]+)" with error "Parse error"', stderr
    )
    if m:
        key = (m.group(1), None, "__failed_to_load__")
        if key not in seen:
            seen.add(key)
            errors.append({
                "file": m.group(1),
                "line": None,
                "type": "parse",
                "message": (
                    "GDScript 编译失败（Parse error），脚本未能加载，请检查语法 / "
                    "Script failed to compile (Parse error) and was not loaded; "
                    "check syntax"
                ),
                "severity": "error",
            })
    # 中文：Godot 4.4 编译期错误格式为：
    #        SCRIPT ERROR: Parse Error: <原因>
    #                  at: GDScript::reload (res://scripts/main.gd:17)
    #      从随后的 at: 行提取 file:line，便于修复时精确定位。
    # English: Godot 4.4 compile-time error format:
    #          SCRIPT ERROR: Parse Error: <reason>
    #                    at: GDScript::reload (res://scripts/main.gd:17)
    #          Extract file:line from the trailing at: line for precise
    #          repair localization.
    _WITH_LOC_RE = re.compile(
        r'SCRIPT ERROR:\s*(.+?)\s*\n\s*at:\s*[\w:]+\s*\(([^()]+):(\d+)\)'
    )
    for m in _WITH_LOC_RE.finditer(stderr):
        msg, file, line = m.group(1).strip(), m.group(2), m.group(3)
        key = (file, line, msg)
        if key not in seen:
            seen.add(key)
            errors.append({
                "file": file,
                "line": int(line) if line else None,
                "type": "parse",
                "message": msg,
                "severity": "error",
            })
    for m in re.finditer(r"SCRIPT ERROR:\s*(Parse Error:[^\n]+)", stderr):
        msg = m.group(1).strip()
        key = (None, None, msg)
        if key not in seen:
            seen.add(key)
            errors.append({
                "file": None,
                "line": None,
                "type": "parse",
                "message": msg,
                "severity": "error",
            })

    # 按文件+行号排序，便于修复时定位 / Sort by file+line for repair
    errors.sort(key=lambda e: (e["file"] or "", e["line"] or 0))
    return errors


def format_errors_for_llm(errors: list[dict]) -> str:
    """格式化错误列表为 LLM 修复 prompt 可读文本

    Format error list as readable text for LLM repair prompt.

    Args:
        errors: parse_godot_errors 返回的错误列表 / Error list

    Returns:
        可读的错误描述文本 / Readable error description text
    """
    if not errors:
        return "无错误 / No errors"
    lines = []
    for e in errors:
        loc = f"{e['file']}:{e['line']}" if e["line"] else (e["file"] or "未知位置 / unknown")
        lines.append(f"[{e['type']}] {loc} - {e['message']}")
    return "\n".join(lines)


def has_blocking_errors(stderr: str) -> bool:
    """判断 stderr 是否含阻断性错误（非警告）/ Check for blocking errors

    Args:
        stderr: Godot stderr 输出 / Godot stderr output

    Returns:
        是否含错误（不含警告）/ Whether errors exist (excluding warnings)
    """
    return len(parse_godot_errors(stderr, include_warnings=False)) > 0
