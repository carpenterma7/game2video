#!/usr/bin/env osascript
-- ============================================================================
-- start_macos.command - macOS Finder 双击启动入口 / macOS Finder Double-Click Entry
-- ----------------------------------------------------------------------------
-- 中文：用户在 Finder 中双击此文件即可启动 game2video（无需打开终端）。
--      本文件实际调用 scripts/start_macos.sh。
--
-- 使用方式 / Usage:
--   Finder 中双击 start_macos.command
--   首次运行右键 → 打开（绕过 Gatekeeper）/ Right-click → Open (bypass Gatekeeper)
-- ============================================================================

tell application "Terminal"
    activate
    -- 获取本文件所在目录的上两级（项目根）/ Get project root (two levels up)
    -- 中文：.command 文件位于项目根，所以直接用其父目录
    set scriptPath to POSIX path of ((POSIX file (do shell script "dirname " & (quoted form of POSIX path of (path to me))) as text) & "/scripts/start_macos.sh")
    do script scriptPath
end tell
