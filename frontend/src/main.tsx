/**
 * main.tsx - React 应用入口 / React App Entry
 *
 * 中文：挂载 React 根节点，包裹 ConfigProvider（根据语言切换 Ant Design locale，
 *      根据 themeMode 切换亮色/暗色算法）。
 * English: Mounts React root, wraps with ConfigProvider (switches Ant Design locale
 *          by language, switches light/dark algorithm by themeMode).
 */

import React, { useEffect } from 'react'
import ReactDOM from 'react-dom/client'
import { ConfigProvider, theme, App as AntApp } from 'antd'
import { HashRouter } from 'react-router-dom'
import zhCN from 'antd/locale/zh_CN'
import enUS from 'antd/locale/en_US'
import App from './App'
import './locales' // 初始化 i18n / Init i18n
import './index.css' // 全局样式 / Global styles
import { useAppStore } from './store/useAppStore'

/**
 * Root - 根组件 / Root component
 *
 * 中文：根据当前语言选择 Ant Design 的 locale 包，根据主题模式选择算法。
 *      亮色用 defaultAlgorithm，暗色用 darkAlgorithm，所有 antd 组件自动适配。
 * English: Selects Ant Design locale by language, selects algorithm by theme mode.
 *          Light uses defaultAlgorithm, dark uses darkAlgorithm; all antd components auto-adapt.
 */
function Root() {
  const lang = useAppStore((s) => s.lang)
  const themeMode = useAppStore((s) => s.themeMode)
  // 根据语言选择 locale / Select locale by language
  const antdLocale = lang.startsWith('zh') ? zhCN : enUS

  // 中文：同步 data-theme 到 <html>，供 CSS 滚动条等使用
  // English: Sync data-theme to <html> for CSS scrollbar etc.
  useEffect(() => {
    document.documentElement.setAttribute('data-theme', themeMode)
  }, [themeMode])

  return (
    <ConfigProvider
      locale={antdLocale}
      theme={{
        // 中文：根据 themeMode 选择算法——darkAlgorithm 自动将所有组件切换为暗色
        // English: Select algorithm by themeMode—darkAlgorithm auto-switches all components to dark
        algorithm: themeMode === 'dark' ? theme.darkAlgorithm : theme.defaultAlgorithm,
        token: {
          // === 高级紫科幻配色 / Premium Purple Sci-Fi Palette ===
          colorPrimary: '#722ed1',       // 高级紫 / Premium purple
          colorInfo: '#722ed1',           // 信息色同步主色 / Info syncs with primary
          // 霓虹绿在暗色模式下使用（科幻感），亮色模式用标准深绿保证白底可见
          // Neon green in dark mode (sci-fi), standard dark green in light mode for white-bg visibility
          colorSuccess: themeMode === 'dark' ? '#00ff88' : '#389e0d',
          colorError: '#ff4d6d',          // 赛博粉红 / Cyber pink
          colorWarning: '#ffaa00',       // 琥珀色 / Amber
          borderRadius: 8,                // 现代化圆角 / Modern border radius
          // 中文：动画过渡时间稍长，增加科技感
          // English: slightly longer motion for tech feel
          motionDurationMid: '0.3s',
          motionDurationSlow: '0.45s',
        },
        components: {
          Button: {
            // 中文：主按钮发光阴影 / English: primary button glow shadow
            primaryShadow: '0 0 12px rgba(114, 46, 209, 0.35), 0 2px 8px rgba(0, 0, 0, 0.2)',
            defaultShadow: '0 0 6px rgba(114, 46, 209, 0.12)',
          },
          Card: {
            // 中文：卡片轻微发光边框 / English: subtle glow border on cards
            headerBg: 'transparent',
          },
          Menu: {
            // 中文：菜单选中项发光 / English: menu selected item glow
            itemSelectedBg: 'rgba(114, 46, 209, 0.12)',
            itemSelectedColor: '#722ed1',
            itemActiveBg: 'rgba(114, 46, 209, 0.06)',
          },
          Progress: {
            // 中文：进度条默认颜色用主色 / English: progress default color uses primary
            defaultColor: '#722ed1',
          },
        },
      }}
    >
      <AntApp>
        <HashRouter>
          <App />
        </HashRouter>
      </AntApp>
    </ConfigProvider>
  )
}

// 挂载 React 根 / Mount React root
ReactDOM.createRoot(document.getElementById('root')!).render(
  <React.StrictMode>
    <Root />
  </React.StrictMode>,
)
