/**
 * CommandPalette.tsx - 全局命令面板 / Global Command Palette
 *
 * 中文：Cmd/Ctrl+K 唤起的命令面板（VSCode/Linear/Raycast 风格）。
 *      支持模糊搜索：项目、模板、导航、动作四类命令。
 * English: Command palette invoked by Cmd/Ctrl+K (VSCode/Linear/Raycast style).
 *          Fuzzy search across 4 categories: Projects, Templates, Navigation, Actions.
 */

import React, { useEffect, useMemo, useRef, useState } from 'react'
import { Modal, Input, Typography, Tag, Space, Divider } from 'antd'
import {
  RocketOutlined,
  AppstoreOutlined,
  ApiOutlined,
  SoundOutlined,
  ControlOutlined,
  SettingOutlined,
  CustomerServiceOutlined,
  ThunderboltOutlined,
  PlusOutlined,
  SaveOutlined,
  DownloadOutlined,
  PlayCircleOutlined,
  FileTextOutlined,
} from '@ant-design/icons'
import { useNavigate } from 'react-router-dom'
import { useTranslation } from 'react-i18next'
import { useAppStore } from '../store/useAppStore'
import { useStudioStore } from '../store/useStudioStore'
import type { Project, Template } from '../services/types'

const { Text } = Typography

/** 命令项 / Command item */
interface CommandItem {
  /** 唯一 ID */
  id: string
  /** 显示名（中英双语）/ Display name */
  title: string
  /** 描述 / Description */
  description?: string
  /** 图标 / Icon */
  icon: React.ReactNode
  /** 分类 / Category */
  category: 'navigation' | 'project' | 'template' | 'action'
  /** 关键词（用于搜索）/ Keywords for search */
  keywords: string[]
  /** 执行动作 / Action to run */
  action: () => void
}

interface CommandPaletteProps {
  /** 是否打开 / Open state */
  open: boolean
  /** 关闭回调 / Close handler */
  onClose: () => void
}

/**
 * CommandPalette - 命令面板组件 / Command palette component
 *
 * 中文：提供快速搜索与执行能力，支持键盘上下选择 + Enter 执行。
 * English: Provides fuzzy search and execution with keyboard navigation.
 */
const CommandPalette: React.FC<CommandPaletteProps> = ({ open, onClose }) => {
  const { t } = useTranslation(['common'])
  const navigate = useNavigate()
  const { lang } = useAppStore()
  const { projects, templates } = useStudioStore()
  const [query, setQuery] = useState('')
  const [selectedIndex, setSelectedIndex] = useState(0)
  const inputRef = useRef<{ focus: () => void } | null>(null)

  // 打开时自动聚焦输入框 + 清空查询 / Auto-focus and clear query on open
  useEffect(() => {
    if (open) {
      setQuery('')
      setSelectedIndex(0)
      setTimeout(() => inputRef.current?.focus(), 100)
    }
  }, [open])

  // 构建命令清单 / Build command list
  const commands = useMemo<CommandItem[]>(() => {
    const cmds: CommandItem[] = []

    // === 导航命令 / Navigation ===
    const navItems = [
      { path: '/studio', icon: <RocketOutlined />, key: 'studio' },
      { path: '/ai-model', icon: <ApiOutlined />, key: 'aiModel' },
      { path: '/voice', icon: <SoundOutlined />, key: 'voice' },
      { path: '/runtime', icon: <ControlOutlined />, key: 'runtime' },
      { path: '/materials', icon: <AppstoreOutlined />, key: 'materials' },
      { path: '/bgm-library', icon: <CustomerServiceOutlined />, key: 'bgmLibrary' },
      { path: '/settings', icon: <SettingOutlined />, key: 'settings' },
    ]
    navItems.forEach((item) => {
      const title = t(`common:nav.${item.key}`)
      cmds.push({
        id: `nav-${item.path}`,
        title,
        description: lang.startsWith('zh') ? '跳转到页面' : 'Navigate to page',
        icon: item.icon,
        category: 'navigation',
        keywords: ['navigate', 'go', 'page', item.path, '导航', '跳转'],
        action: () => {
          navigate(item.path)
          onClose()
        },
      })
    })

    // === 动作命令 / Actions ===
    cmds.push({
      id: 'action-new-project',
      title: lang.startsWith('zh') ? '新建项目' : 'New Project',
      description: lang.startsWith('zh') ? '创建新的创作项目' : 'Create a new project',
      icon: <PlusOutlined />,
      category: 'action',
      keywords: ['new', 'create', 'project', '新建', '创建', '项目'],
      action: () => {
        navigate('/studio')
        onClose()
      },
    })

    cmds.push({
      id: 'action-generate',
      title: lang.startsWith('zh') ? '触发生成' : 'Trigger Generation',
      description: lang.startsWith('zh') ? '快捷触发当前项目生成（⌘+Enter）' : 'Quick trigger generation (⌘+Enter)',
      icon: <ThunderboltOutlined />,
      category: 'action',
      keywords: ['generate', 'run', 'render', '生成', '渲染'],
      action: () => {
        // 中文：广播全局事件，由各页面监听执行
        // English: Broadcast global event for pages to handle
        window.dispatchEvent(new CustomEvent('g2v:shortcut-generate'))
        onClose()
      },
    })

    cmds.push({
      id: 'action-save',
      title: lang.startsWith('zh') ? '保存当前项目' : 'Save Current Project',
      icon: <SaveOutlined />,
      category: 'action',
      keywords: ['save', '保存'],
      action: () => {
        window.dispatchEvent(new CustomEvent('g2v:shortcut-save'))
        onClose()
      },
    })

    cmds.push({
      id: 'action-download-assets',
      title: lang.startsWith('zh') ? '下载素材库' : 'Download Asset Library',
      icon: <DownloadOutlined />,
      category: 'action',
      keywords: ['download', 'assets', 'bgm', '素材', '下载'],
      action: () => {
        navigate('/materials')
        onClose()
      },
    })

    cmds.push({
      id: 'action-view-docs',
      title: lang.startsWith('zh') ? '查看文档' : 'View Documentation',
      icon: <FileTextOutlined />,
      category: 'action',
      keywords: ['docs', 'help', '文档', '帮助'],
      action: () => {
        window.open('https://github.com/game2video/game2video#readme', '_blank')
        onClose()
      },
    })

    // === 项目命令 / Projects ===
    projects.slice(0, 10).forEach((p: Project) => {
      cmds.push({
        id: `project-${p.id}`,
        title: p.name,
        description: lang.startsWith('zh') ? `项目（${p.template_id || '无模板'}）` : `Project (${p.template_id || 'no template'})`,
        icon: <PlayCircleOutlined />,
        category: 'project',
        keywords: [p.name, p.prompt, p.id, 'project', '项目'],
        action: () => {
          navigate(`/studio/${p.id}`)
          onClose()
        },
      })
    })

    // === 模板命令 / Templates ===
    templates.slice(0, 20).forEach((tp: Template) => {
      cmds.push({
        id: `template-${tp.id}`,
        title: tp.name,
        description: `${tp.category} · ${tp.description || ''}`,
        icon: <AppstoreOutlined />,
        category: 'template',
        keywords: [tp.id, tp.name, tp.category, 'template', '模板'],
        action: () => {
          navigate(`/studio?template=${tp.id}`)
          onClose()
        },
      })
    })

    return cmds
  }, [navigate, onClose, projects, templates, lang, t])

  // 模糊搜索过滤 / Fuzzy search filter
  const filtered = useMemo(() => {
    if (!query.trim()) return commands
    const q = query.toLowerCase().trim()
    return commands.filter((cmd) => {
      // 标题匹配优先级最高 / Title match has highest priority
      if (cmd.title.toLowerCase().includes(q)) return true
      // 关键词匹配 / Keyword match
      return cmd.keywords.some((k) => k.toLowerCase().includes(q))
    })
  }, [commands, query])

  // 按 category 分组（提升可读性）/ Group by category for readability
  const grouped = useMemo(() => {
    const g: Record<string, CommandItem[]> = {
      action: [],
      navigation: [],
      project: [],
      template: [],
    }
    filtered.forEach((cmd) => {
      g[cmd.category].push(cmd)
    })
    return g
  }, [filtered])

  // 扁平化（带分组标题，用于键盘导航）/ Flatten with group headers for keyboard nav
  const flatItems = useMemo(() => {
    const result: Array<{ type: 'header'; label: string } | { type: 'item'; cmd: CommandItem; index: number }> = []
    let idx = 0
    const categoryLabels: Record<string, { zh: string; en: string }> = {
      action: { zh: '⚡ 动作', en: '⚡ Actions' },
      navigation: { zh: '🧭 导航', en: '🧭 Navigation' },
      project: { zh: '📁 最近项目', en: '📁 Recent Projects' },
      template: { zh: '🎨 模板', en: '🎨 Templates' },
    }
    const order: Array<keyof typeof categoryLabels> = ['action', 'navigation', 'project', 'template']
    order.forEach((cat) => {
      const items = grouped[cat]
      if (items.length === 0) return
      result.push({ type: 'header', label: lang.startsWith('zh') ? categoryLabels[cat].zh : categoryLabels[cat].en })
      items.forEach((cmd) => {
        result.push({ type: 'item', cmd, index: idx })
        idx++
      })
    })
    return result
  }, [grouped, lang])

  // 键盘导航 / Keyboard navigation
  const handleKeyDown = (e: React.KeyboardEvent) => {
    if (e.key === 'ArrowDown') {
      e.preventDefault()
      setSelectedIndex((i) => Math.min(i + 1, filtered.length - 1))
    } else if (e.key === 'ArrowUp') {
      e.preventDefault()
      setSelectedIndex((i) => Math.max(i - 1, 0))
    } else if (e.key === 'Enter') {
      e.preventDefault()
      const cmd = filtered[selectedIndex]
      if (cmd) cmd.action()
    } else if (e.key === 'Escape') {
      e.preventDefault()
      onClose()
    }
  }

  // 查询变化时重置选中 / Reset selection on query change
  useEffect(() => {
    setSelectedIndex(0)
  }, [query])

  const categoryColors: Record<string, string> = {
    action: 'purple',
    navigation: 'blue',
    project: 'green',
    template: 'orange',
  }

  return (
    <Modal
      open={open}
      onCancel={onClose}
      footer={null}
      width={640}
      style={{ top: 80 }}
      styles={{ body: { padding: 0, maxHeight: '70vh', overflow: 'hidden', display: 'flex', flexDirection: 'column' } }}
      closable={false}
      maskClosable
    >
      {/* 搜索输入 / Search input */}
      <div style={{ padding: 12, borderBottom: '1px solid rgba(128, 128, 128, 0.15)' }}>
        <Input
          ref={inputRef as never}
          size="large"
          placeholder={lang.startsWith('zh') ? '搜索命令、项目、模板...' : 'Search commands, projects, templates...'}
          prefix={<span style={{ fontSize: 16, opacity: 0.5 }}>🔍</span>}
          value={query}
          onChange={(e) => setQuery(e.target.value)}
          onKeyDown={handleKeyDown}
          allowClear
        />
      </div>

      {/* 命令列表 / Command list */}
      <div style={{ flex: 1, overflow: 'auto', padding: '8px 0' }}>
        {flatItems.length === 0 ? (
          <div style={{ padding: 40, textAlign: 'center', opacity: 0.5 }}>
            {lang.startsWith('zh') ? '无匹配结果' : 'No matching results'}
          </div>
        ) : (
          flatItems.map((item, i) => {
            if (item.type === 'header') {
              return (
                <div
                  key={`header-${item.label}-${i}`}
                  style={{
                    padding: '8px 16px 4px',
                    fontSize: 11,
                    fontWeight: 600,
                    textTransform: 'uppercase',
                    opacity: 0.5,
                  }}
                >
                  {item.label}
                </div>
              )
            }
            const cmd = item.cmd
            const selected = item.index === selectedIndex
            return (
              <div
                key={cmd.id}
                onMouseEnter={() => setSelectedIndex(item.index)}
                onClick={() => cmd.action()}
                style={{
                  padding: '8px 16px',
                  cursor: 'pointer',
                  background: selected ? 'rgba(114, 46, 209, 0.12)' : 'transparent',
                  borderLeft: selected ? '3px solid #722ed1' : '3px solid transparent',
                  display: 'flex',
                  alignItems: 'center',
                  gap: 12,
                }}
              >
                <span style={{ fontSize: 16, opacity: 0.8 }}>{cmd.icon}</span>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div style={{ fontWeight: 500, overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                    {cmd.title}
                  </div>
                  {cmd.description && (
                    <Text
                      type="secondary"
                      style={{
                        fontSize: 12,
                        overflow: 'hidden',
                        textOverflow: 'ellipsis',
                        whiteSpace: 'nowrap',
                        display: 'block',
                      }}
                    >
                      {cmd.description}
                    </Text>
                  )}
                </div>
                <Tag color={categoryColors[cmd.category]} style={{ margin: 0, fontSize: 11 }}>
                  {cmd.category}
                </Tag>
              </div>
            )
          })
        )}
      </div>

      {/* 底部提示 / Footer hints */}
      <Divider style={{ margin: 0 }} />
      <div
        style={{
          padding: '8px 16px',
          display: 'flex',
          justifyContent: 'space-between',
          fontSize: 11,
          opacity: 0.6,
        }}
      >
        <Space size="large">
          <span>
            <kbd>↑↓</kbd> {lang.startsWith('zh') ? '导航' : 'navigate'}
          </span>
          <span>
            <kbd>↵</kbd> {lang.startsWith('zh') ? '执行' : 'select'}
          </span>
          <span>
            <kbd>esc</kbd> {lang.startsWith('zh') ? '关闭' : 'close'}
          </span>
        </Space>
        <span>
          {filtered.length} / {commands.length} {lang.startsWith('zh') ? '结果' : 'results'}
        </span>
      </div>
    </Modal>
  )
}

export default CommandPalette
