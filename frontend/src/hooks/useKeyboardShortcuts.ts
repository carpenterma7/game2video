/**
 * useKeyboardShortcuts.ts - 全局快捷键 Hook / Global Keyboard Shortcuts Hook
 *
 * 中文：统一的快捷键注册中心。支持：
 *      - Cmd/Ctrl+K：打开命令面板
 *      - Cmd/Ctrl+Enter：触发生成
 *      - Cmd/Ctrl+S：保存项目
 *      - Cmd/Ctrl+B：切换侧边栏
 *      - Cmd/Ctrl+/：显示快捷键帮助
 *      - 1-7 数字键：快速切换导航（需配合 Alt）
 * English: Unified shortcut registry. Supports:
 *          - Cmd/Ctrl+K: command palette
 *          - Cmd/Ctrl+Enter: trigger generation
 *          - Cmd/Ctrl+S: save project
 *          - Cmd/Ctrl+B: toggle sidebar
 *          - Cmd/Ctrl+/: show shortcuts help
 *          - 1-7 with Alt: quick nav switch
 */

import { useEffect } from 'react'

/** 快捷键回调映射 / Shortcut callback map */
export interface ShortcutCallbacks {
  /** Cmd/Ctrl+K：命令面板 / Command palette */
  onCommandPalette?: () => void
  /** Cmd/Ctrl+Enter：触发生成 / Trigger generation */
  onGenerate?: () => void
  /** Cmd/Ctrl+S：保存 / Save */
  onSave?: () => void
  /** Cmd/Ctrl+B：切换侧边栏 / Toggle sidebar */
  onToggleSidebar?: () => void
  /** Cmd/Ctrl+/：快捷键帮助 / Shortcuts help */
  onShortcutsHelp?: () => void
  /** 数字键 1-7（不按修饰键，但避免在 input/textarea 内触发）/ Number keys 1-7 */
  onQuickNav?: (index: number) => void
}

/** 判断事件目标是否在可编辑元素中 / Check if target is in editable element */
function isEditable(target: EventTarget | null): boolean {
  if (!(target instanceof HTMLElement)) return false
  const tag = target.tagName.toLowerCase()
  return (
    tag === 'input' ||
    tag === 'textarea' ||
    tag === 'select' ||
    target.isContentEditable
  )
}

/** 判断是否按下了主修饰键（macOS: metaKey，其他: ctrlKey）/ Check primary modifier */
function isPrimary(e: KeyboardEvent): boolean {
  // macOS 用 Cmd，其他用 Ctrl
  // macOS uses Cmd, others use Ctrl
  const isMac = navigator.platform.toLowerCase().includes('mac')
  return isMac ? e.metaKey : e.ctrlKey
}

/**
 * useKeyboardShortcuts - 注册全局快捷键 / Register global shortcuts
 *
 * 中文：在组件挂载时注册快捷键监听，卸载时自动清理。
 *      所有快捷键都会阻止默认行为（如 Cmd+S 不触发浏览器保存）。
 * English: Registers global shortcut listeners on mount, auto-cleans on unmount.
 *          All shortcuts prevent default browser behavior.
 */
export function useKeyboardShortcuts(callbacks: ShortcutCallbacks) {
  useEffect(() => {
    const handler = (e: KeyboardEvent) => {
      // Cmd/Ctrl+K：命令面板 / Command palette
      if (isPrimary(e) && e.key.toLowerCase() === 'k') {
        e.preventDefault()
        callbacks.onCommandPalette?.()
        return
      }

      // Cmd/Ctrl+Enter：触发生成 / Trigger generation
      if (isPrimary(e) && e.key === 'Enter') {
        e.preventDefault()
        callbacks.onGenerate?.()
        return
      }

      // Cmd/Ctrl+S：保存 / Save
      if (isPrimary(e) && e.key.toLowerCase() === 's') {
        e.preventDefault()
        callbacks.onSave?.()
        return
      }

      // Cmd/Ctrl+B：切换侧边栏 / Toggle sidebar
      if (isPrimary(e) && e.key.toLowerCase() === 'b') {
        e.preventDefault()
        callbacks.onToggleSidebar?.()
        return
      }

      // Cmd/Ctrl+/：快捷键帮助 / Shortcuts help
      if (isPrimary(e) && e.key === '/') {
        e.preventDefault()
        callbacks.onShortcutsHelp?.()
        return
      }

      // 数字键 1-7：快速切换导航（仅在非可编辑元素中）/ Number keys 1-7 (non-editable only)
      if (!isPrimary(e) && !e.altKey && !isEditable(e.target)) {
        const num = parseInt(e.key, 10)
        if (num >= 1 && num <= 7) {
          callbacks.onQuickNav?.(num - 1)
        }
      }
    }

    window.addEventListener('keydown', handler)
    return () => window.removeEventListener('keydown', handler)
  }, [callbacks])
}

/** 快捷键清单（用于帮助弹窗）/ Shortcut list for help dialog */
export const SHORTCUTS_HELP = [
  { keys: '⌘/Ctrl + K', description: '打开命令面板 / Command palette', icon: '🔍' },
  { keys: '⌘/Ctrl + Enter', description: '触发生成 / Generate', icon: '⚡' },
  { keys: '⌘/Ctrl + S', description: '保存项目 / Save project', icon: '💾' },
  { keys: '⌘/Ctrl + B', description: '切换侧边栏 / Toggle sidebar', icon: '📑' },
  { keys: '⌘/Ctrl + /', description: '快捷键帮助 / Shortcuts help', icon: '❓' },
  { keys: '1 - 7', description: '快速切换导航 / Quick nav switch', icon: '🔢' },
] as const
