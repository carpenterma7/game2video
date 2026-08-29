/**
 * AppLayout.tsx - 应用整体布局（分栏侧边栏 + 亮暗主题 + 快捷键 + 命令面板）/ App Layout
 *
 * 中文：Ant Design Layout + 可收起 Sider + Header（主题切换+语言切换+版本）+ Content。
 *      集成全局快捷键：
 *        - Cmd/Ctrl+K：命令面板（搜索项目/模板/动作）
 *        - Cmd/Ctrl+B：切换侧边栏
 *        - Cmd/Ctrl+/：快捷键帮助
 *        - 1-7：快速切换导航
 * English: Ant Design Layout + collapsible Sider + Header (theme+lang+version) + Content.
 *          Integrates global shortcuts:
 *            - Cmd/Ctrl+K: command palette
 *            - Cmd/Ctrl+B: toggle sidebar
 *            - Cmd/Ctrl+/: shortcuts help
 *            - 1-7: quick nav switch
 */

import React, { useEffect, useState } from 'react'
import { Layout, Menu, Select, Typography, Space, Button, Divider, Tooltip, theme } from 'antd'
import {
  RocketOutlined,
  SettingOutlined,
  GlobalOutlined,
  AppstoreOutlined,
  ApiOutlined,
  SoundOutlined,
  ControlOutlined,
  SunOutlined,
  MoonOutlined,
  CustomerServiceOutlined,
  MenuFoldOutlined,
  MenuUnfoldOutlined,
} from '@ant-design/icons'
import { useNavigate, useLocation } from 'react-router-dom'
import { useTranslation } from 'react-i18next'
import { useAppStore } from '../store/useAppStore'
import { useStudioStore } from '../store/useStudioStore'
import StudioProjectList from '../pages/studio/StudioProjectList'
import CommandPalette from '../components/CommandPalette'
import ShortcutsHelpModal from '../components/ShortcutsHelpModal'
import { useKeyboardShortcuts } from '../hooks/useKeyboardShortcuts'
import type { Lang } from '../services/types'

const { Sider, Header, Content } = Layout
const { Text } = Typography

/** 导航项 key 与路径映射 / Nav item key to path mapping */
const NAV_ITEMS = [
  { key: '/studio', icon: <RocketOutlined />, ns: 'common:nav.studio' },
  { key: '/ai-model', icon: <ApiOutlined />, ns: 'common:nav.aiModel' },
  { key: '/voice', icon: <SoundOutlined />, ns: 'common:nav.voice' },
  { key: '/runtime', icon: <ControlOutlined />, ns: 'common:nav.runtime' },
  { key: '/materials', icon: <AppstoreOutlined />, ns: 'common:nav.materials' },
  { key: '/bgm-library', icon: <CustomerServiceOutlined />, ns: 'common:nav.bgmLibrary' },
  { key: '/settings', icon: <SettingOutlined />, ns: 'common:nav.settings' },
] as const

/**
 * AppLayout - 应用布局组件 / App layout component
 *
 * 中文：侧边栏上下分区（上部项目列表，下部导航菜单）+ 顶部主题/语言切换。
 *      集成全局快捷键与命令面板，提升专业工具感。
 * English: Sidebar split top/bottom + top theme/lang switch.
 *          Integrates global shortcuts and command palette for pro-tool feel.
 */
const AppLayout: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const { t, i18n } = useTranslation(['common'])
  const navigate = useNavigate()
  const location = useLocation()
  const { token } = theme.useToken()
  const {
    lang,
    setLang,
    version,
    themeMode,
    setThemeMode,
    sidebarCollapsed,
    toggleSidebar,
  } = useAppStore()
  const { fetchProjects, fetchTemplates, fetchRoleMeta } = useStudioStore()

  // 命令面板 + 快捷键帮助弹窗状态 / Command palette + shortcuts help state
  const [commandPaletteOpen, setCommandPaletteOpen] = useState(false)
  const [shortcutsHelpOpen, setShortcutsHelpOpen] = useState(false)

  // 中文：项目列表数据加载（从 Studio 迁移到此处，因项目列表现嵌入侧边栏）
  // English: Load project list data (moved from Studio since list is now in sidebar)
  useEffect(() => {
    fetchProjects()
    fetchTemplates()
    fetchRoleMeta()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  // 同步 store 语言到 i18n / Sync store lang to i18n
  useEffect(() => {
    if (i18n.language !== lang) {
      i18n.changeLanguage(lang)
    }
  }, [lang, i18n])

  // 注册全局快捷键 / Register global shortcuts
  useKeyboardShortcuts({
    onCommandPalette: () => setCommandPaletteOpen(true),
    onToggleSidebar: () => toggleSidebar(),
    onShortcutsHelp: () => setShortcutsHelpOpen(true),
    onQuickNav: (index) => {
      const item = NAV_ITEMS[index]
      if (item) navigate(item.key)
    },
    // onSave 和 onGenerate 通过事件广播由具体页面监听 / Broadcast events for pages
    onSave: () => window.dispatchEvent(new CustomEvent('g2v:shortcut-save')),
    onGenerate: () => window.dispatchEvent(new CustomEvent('g2v:shortcut-generate')),
  })

  /** 计算当前选中导航项 / Compute current selected nav key */
  const selectedKey =
    NAV_ITEMS.find((item) => location.pathname.startsWith(item.key))?.key || '/studio'

  /** 切换语言 / Switch language */
  const handleLangChange = (value: Lang) => {
    setLang(value)
    i18n.changeLanguage(value)
  }

  /** 切换主题 / Toggle theme */
  const handleThemeToggle = () => {
    setThemeMode(themeMode === 'dark' ? 'light' : 'dark')
  }

  return (
    <Layout style={{ minHeight: '100vh' }}>
      {/* 侧边导航（上下分栏，可收起）/ Side navigation (split, collapsible) */}
      <Sider
        breakpoint="lg"
        collapsed={sidebarCollapsed}
        onCollapse={(collapsed) => useAppStore.getState().setSidebarCollapsed(collapsed)}
        theme={themeMode === 'dark' ? 'dark' : 'light'}
        width={280}
        collapsedWidth={0}
        style={{
          display: sidebarCollapsed ? 'none' : 'flex',
          flexDirection: 'column',
          overflow: 'hidden',
          borderRight: `1px solid ${token.colorBorderSecondary}`,
          transition: 'all 0.3s ease',
        }}
      >
        {/* 上部：Logo + 项目列表 / Top: Logo + project list */}
        <div
          style={{
            height: 48,
            flex: 'none',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            fontWeight: 700,
            fontSize: 16,
            color: token.colorPrimary,
            borderBottom: `1px solid ${token.colorBorderSecondary}`,
            gap: 8,
          }}
        >
          <span>🎮</span>
          <span>game2video</span>
        </div>
        <div style={{ flex: 1, overflow: 'hidden', minHeight: 0 }}>
          <StudioProjectList />
        </div>

        {/* 分割线 / Divider */}
        <Divider style={{ margin: 0 }} />

        {/* 下部：导航菜单 / Bottom: nav menu */}
        <div style={{ flex: 'none' }}>
          <Menu
            mode="inline"
            selectedKeys={[selectedKey]}
            theme={themeMode === 'dark' ? 'dark' : 'light'}
            style={{ borderInlineEnd: 'none' }}
            items={NAV_ITEMS.map((item, idx) => ({
              key: item.key,
              icon: item.icon,
              label: (
                <span style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                  <span>{t(item.ns)}</span>
                  {/* 数字键提示（前 7 个）/ Number key hint (first 7) */}
                  {idx < 7 && (
                    <span
                      style={{
                        fontSize: 10,
                        opacity: 0.4,
                        background: 'rgba(128, 128, 128, 0.15)',
                        padding: '0 6px',
                        borderRadius: 3,
                      }}
                    >
                      {idx + 1}
                    </span>
                  )}
                </span>
              ),
              onClick: () => navigate(item.key),
            }))}
          />
        </div>
      </Sider>

      <Layout>
        {/* 顶部栏：侧边栏切换 + 命令面板 + 主题 + 语言 + 版本 / Header */}
        <Header
          style={{
            background: 'transparent',
            padding: '0 24px',
            display: 'flex',
            justifyContent: 'space-between',
            alignItems: 'center',
            borderBottom: `1px solid ${token.colorBorderSecondary}`,
          }}
        >
          <Space size="small">
            {/* 侧边栏切换 / Sidebar toggle */}
            <Tooltip title={t('common:nav.toggleSidebar') || (lang.startsWith('zh') ? '切换侧边栏 (⌘B)' : 'Toggle sidebar (⌘B)')}>
              <Button
                type="text"
                icon={sidebarCollapsed ? <MenuUnfoldOutlined /> : <MenuFoldOutlined />}
                onClick={toggleSidebar}
              />
            </Tooltip>
            {/* 命令面板触发按钮 / Command palette trigger */}
            <Tooltip title={lang.startsWith('zh') ? '命令面板 (⌘K)' : 'Command palette (⌘K)'}>
              <Button
                type="text"
                onClick={() => setCommandPaletteOpen(true)}
                style={{ display: 'flex', alignItems: 'center', gap: 6 }}
              >
                <span style={{ fontSize: 14 }}>🔍</span>
                <span
                  style={{
                    fontSize: 11,
                    opacity: 0.5,
                    border: '1px solid rgba(128,128,128,0.3)',
                    padding: '1px 6px',
                    borderRadius: 3,
                  }}
                >
                  ⌘K
                </span>
              </Button>
            </Tooltip>
          </Space>

          <Space size="middle">
            {/* 快捷键帮助 / Shortcuts help */}
            <Tooltip title={lang.startsWith('zh') ? '快捷键 (⌘/)' : 'Shortcuts (⌘/)'}>
              <Button
                type="text"
                onClick={() => setShortcutsHelpOpen(true)}
              >
                ⌨️
              </Button>
            </Tooltip>
            {/* 主题切换按钮 / Theme toggle */}
            <Tooltip title={t('common:theme.toggle')}>
              <Button
                type="text"
                icon={themeMode === 'dark' ? <SunOutlined /> : <MoonOutlined />}
                onClick={handleThemeToggle}
              />
            </Tooltip>
            <GlobalOutlined />
            <Select
              value={lang}
              onChange={handleLangChange}
              size="small"
              style={{ width: 120 }}
              options={[
                { value: 'zh-CN', label: t('common:lang.zh') },
                { value: 'en-US', label: t('common:lang.en') },
              ]}
            />
            <Text type="secondary" style={{ fontSize: 12 }}>
              v{version}
            </Text>
          </Space>
        </Header>

        {/* 内容区 / Content area */}
        <Content style={{ margin: 0, padding: 24, background: 'transparent', overflow: 'auto' }}>
          {children}
        </Content>
      </Layout>

      {/* 全局命令面板 / Global command palette */}
      <CommandPalette open={commandPaletteOpen} onClose={() => setCommandPaletteOpen(false)} />

      {/* 快捷键帮助弹窗 / Shortcuts help modal */}
      <ShortcutsHelpModal open={shortcutsHelpOpen} onClose={() => setShortcutsHelpOpen(false)} />
    </Layout>
  )
}

export default AppLayout
