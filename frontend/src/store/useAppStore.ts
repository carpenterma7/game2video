/**
 * useAppStore.ts - 应用全局状态 / App Global State (Zustand)
 *
 * 中文：管理当前语言、健康状态、设置数据等全局状态。
 * English: Manages global state: current language, health status, settings data.
 */

import { create } from 'zustand'
import type { Lang, HealthStatus, Settings } from '../services/types'

/** 主题模式 / Theme mode */
type ThemeMode = 'light' | 'dark'

/** 应用状态接口 / App state interface */
interface AppState {
  /** 当前语言 / Current language */
  lang: Lang
  /** 主题模式 / Theme mode */
  themeMode: ThemeMode
  /** 应用版本号 / App version */
  version: string
  /** 系统健康状态 / System health status */
  health: HealthStatus | null
  /** 设置数据 / Settings data */
  settings: Settings | null
  /** 是否已完成引导 / Whether onboarding completed */
  onboardingDone: boolean
  /** 侧边栏是否收起 / Sidebar collapsed state */
  sidebarCollapsed: boolean

  /** 切换语言 / Switch language */
  setLang: (lang: Lang) => void
  /** 切换主题模式 / Switch theme mode */
  setThemeMode: (mode: ThemeMode) => void
  /** 设置版本号 / Set version */
  setVersion: (version: string) => void
  /** 设置健康状态 / Set health status */
  setHealth: (health: HealthStatus | null) => void
  /** 设置设置数据 / Set settings data */
  setSettings: (settings: Settings | null) => void
  /** 设置引导完成状态 / Set onboarding status */
  setOnboardingDone: (done: boolean) => void
  /** 切换侧边栏收起状态 / Toggle sidebar collapsed */
  toggleSidebar: () => void
  /** 设置侧边栏收起状态 / Set sidebar collapsed */
  setSidebarCollapsed: (collapsed: boolean) => void
}

/** 读取初始语言 / Read initial language from localStorage */
function getInitialLang(): Lang {
  const saved = localStorage.getItem('g2v-lang')
  if (saved === 'zh-CN' || saved === 'en-US') return saved
  return navigator.language.startsWith('zh') ? 'zh-CN' : 'en-US'
}

/** 读取初始主题模式 / Read initial theme mode
 *
 * 中文：优先读 localStorage，其次跟随系统偏好（prefers-color-scheme），默认 light。
 * English: Prioritize localStorage, then system preference, default light.
 */
function getInitialThemeMode(): ThemeMode {
  const saved = localStorage.getItem('g2v-theme')
  if (saved === 'light' || saved === 'dark') return saved
  // 跟随系统偏好 / Follow system preference
  if (window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches) {
    return 'dark'
  }
  return 'light'
}

/** 读取引导完成状态 / Read onboarding status from localStorage */
function getInitialOnboarding(): boolean {
  return localStorage.getItem('g2v-onboarding-done') === 'true'
}

/**
 * 应用全局 Store / App global store
 *
 * 中文：使用 Zustand 创建，状态变更触发 React 重渲染。
 * English: Created with Zustand; state changes trigger React re-render.
 */
export const useAppStore = create<AppState>((set) => ({
  lang: getInitialLang(),
  themeMode: getInitialThemeMode(),
  version: '0.1.0',
  health: null,
  settings: null,
  onboardingDone: getInitialOnboarding(),
  sidebarCollapsed: false,

  setLang: (lang) => {
    // 持久化到 localStorage / Persist to localStorage
    localStorage.setItem('g2v-lang', lang)
    set({ lang })
  },

  setThemeMode: (mode) => {
    // 持久化到 localStorage / Persist to localStorage
    localStorage.setItem('g2v-theme', mode)
    set({ themeMode: mode })
  },

  setVersion: (version) => set({ version }),

  setHealth: (health) => set({ health }),

  setSettings: (settings) => set({ settings }),

  setOnboardingDone: (done) => {
    localStorage.setItem('g2v-onboarding-done', String(done))
    set({ onboardingDone: done })
  },

  toggleSidebar: () => set((state) => ({ sidebarCollapsed: !state.sidebarCollapsed })),

  setSidebarCollapsed: (collapsed) => set({ sidebarCollapsed: collapsed }),
}))
