/**
 * App.tsx - 应用根组件（路由）/ App Root Component (Routing)
 *
 * 中文：配置路由：
 *      / → 重定向到 /studio（创作工作台，合并原 Home + Projects）
 *      /studio → Studio（创作工作台）
 *      /studio/:projectId → Studio（指定项目）
 *      /projects/:projectId/narration → NarrationEditor（旁白编辑器）
 *      /ai-model → AIModel（AI 模型配置）
 *      /voice → Voice（语音合成配置）
 *      /runtime → Runtime（运行时管理）
 *      /materials → Materials（素材管理）
 *      /bgm-library → BgmLibrary（BGM 背景音乐库管理）
 *      /settings → Settings（设置：路径/成本/语言）
 *      /projects → 重定向到 /studio（兼容旧路由）
 *      /resources → 重定向到 /runtime（兼容旧路由）
 *      启动时等待核心引擎就绪，就绪后直接进入主界面。
 * English: Configures routes:
 *          / → redirect to /studio (Studio workspace, merged Home + Projects)
 *          /studio → Studio (Studio workspace)
 *          /studio/:projectId → Studio (specific project)
 *          /projects/:projectId/narration → NarrationEditor
 *          /ai-model → AIModel (LLM config)
 *          /voice → Voice (TTS config)
 *          /runtime → Runtime (runtime management)
 *          /materials → Materials (asset management)
 *          /settings → Settings (paths/cost/language)
 *          /projects → redirect to /studio (backward compat)
 *          /resources → redirect to /runtime (backward compat)
 *          Waits for core engine on startup; enters main UI directly when ready.
 */

import React, { useEffect, useState } from 'react'
import { Routes, Route, Navigate } from 'react-router-dom'
import { useTranslation } from 'react-i18next'
import { theme } from 'antd'
import AppLayout from './components/AppLayout'
import Studio from './pages/Studio'
import Settings from './pages/Settings'
import AIModel from './pages/AIModel'
import Voice from './pages/Voice'
import Runtime from './pages/Runtime'
import Materials from './pages/Materials'
import NarrationEditor from './pages/NarrationEditor'
import BgmLibrary from './pages/BgmLibrary'
import { useAppStore } from './store/useAppStore'
import { api } from './services/api'
import type { HealthResponse, HealthStatus, Settings as SettingsType } from './services/types'

/**
 * App - 应用根组件 / App root component
 *
 * 中文：等待引擎就绪后直接显示主应用，监听 Python 崩溃事件。
 * English: Waits for engine ready then shows main app; listens for Python crash events.
 */
const App: React.FC = () => {
  const { i18n } = useTranslation()
  const { lang, setVersion, setHealth, setSettings } = useAppStore()
  const [checking, setChecking] = useState(true)
  // 主题 token / Theme token（用于加载屏颜色适配亮暗模式）
  const { token } = theme.useToken()

  // 同步语言到 i18n / Sync language to i18n
  useEffect(() => {
    if (i18n.language !== lang) {
      i18n.changeLanguage(lang)
    }
  }, [lang, i18n])

  // 获取应用版本 / Get app version
  useEffect(() => {
    if (window.api) {
      window.api.getVersion().then(setVersion).catch(() => {
        // 非 Electron 环境忽略 / Ignore in non-Electron env
      })
      // 监听 Python 崩溃 / Listen for Python crash
      window.api.onPythonCrash((info) => {
        console.error('Python 引擎崩溃 / Python engine crashed:', info)
      })
    }
  }, [setVersion])

  // 检测引擎健康并加载设置 / Check engine health & load settings
  // 中文：先用简易 /health 轮询判断引擎就绪，就绪后加载详细健康状态与设置。
  // English: Poll simple /health for readiness, then load detailed health & settings.
  useEffect(() => {
    let cancelled = false
    const check = async () => {
      try {
        // 简易健康检查仅用于判断就绪 / Simple health check only for readiness
        const ready = await api.get<HealthResponse>('/health')
        if (cancelled) return
        // 引擎就绪（ok 或 degraded 均可进入主界面）/ Engine ready (ok or degraded)
        if (ready.status === 'ok' || ready.status === 'degraded') {
          // 加载应用设置到全局 store / Load app settings into global store
          // 主界面据此判断是否需要提示用户配置 API Key / Main UI uses this to prompt for API key
          try {
            const settings = await api.get<SettingsType>('/settings')
            if (!cancelled) setSettings(settings)
          } catch {
            // 设置加载失败不阻塞进入主界面 / Settings load failure doesn't block main UI
          }
          // 详细健康状态（Godot/FFmpeg/LLM/DB）best-effort 加载 / Detailed health best-effort
          try {
            const detail = await api.get<HealthStatus>('/settings/health')
            if (!cancelled) setHealth(detail)
          } catch {
            // 详细健康检查失败不阻塞 / Detailed health failure doesn't block
          }
          if (!cancelled) setChecking(false)
        }
      } catch {
        // 引擎未就绪，继续等待 / Engine not ready, keep waiting
        if (!cancelled) {
          setTimeout(check, 1000)
        }
      }
    }
    check()
    return () => {
      cancelled = true
    }
  }, [setHealth, setSettings])

  // 等待引擎就绪 / Wait for engine ready
  if (checking) {
    return (
      <div style={{ display: 'flex', justifyContent: 'center', alignItems: 'center', height: '100vh', flexDirection: 'column', gap: 16 }}>
        <div style={{ fontSize: 24, fontWeight: 700, color: token.colorPrimary }}>game2video</div>
        <div style={{ color: token.colorTextTertiary }}>
          {lang.startsWith('zh') ? '正在启动核心引擎...' : 'Starting core engine...'}
        </div>
      </div>
    )
  }

  // 直接显示主应用（无需 Onboarding 拦截）/ Show main app directly (no onboarding gate)
  return (
    <AppLayout>
      <Routes>
        <Route path="/" element={<Navigate to="/studio" replace />} />
        <Route path="/studio" element={<Studio />} />
        <Route path="/studio/:projectId" element={<Studio />} />
        <Route path="/projects/:projectId/narration" element={<NarrationEditor />} />
        <Route path="/ai-model" element={<AIModel />} />
        <Route path="/voice" element={<Voice />} />
        <Route path="/runtime" element={<Runtime />} />
        <Route path="/materials" element={<Materials />} />
        <Route path="/bgm-library" element={<BgmLibrary />} />
        <Route path="/settings" element={<Settings />} />
        {/* 兼容旧路由 / Backward compat redirects */}
        <Route path="/projects" element={<Navigate to="/studio" replace />} />
        <Route path="/resources" element={<Navigate to="/runtime" replace />} />
        <Route path="*" element={<Navigate to="/studio" replace />} />
      </Routes>
    </AppLayout>
  )
}

export default App
