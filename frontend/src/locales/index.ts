/**
 * index.ts - i18n 初始化 / i18n Initialization
 *
 * 中文：使用 i18next + react-i18next 初始化国际化。
 *      语言优先级：localStorage > 系统语言 > en-US。
 *      命名空间：common（默认）、home、projects、settings、errors、resources、narration、studio。
 * English: Initializes i18n with i18next + react-i18next.
 *          Language priority: localStorage > system locale > en-US.
 *          Namespaces: common (default), home, projects, settings, errors, resources, narration, studio.
 */

import i18n from 'i18next'
import { initReactI18next } from 'react-i18next'

// 中文资源 / Chinese resources
import zhCommon from './zh-CN/common.json'
import zhHome from './zh-CN/home.json'
import zhProjects from './zh-CN/projects.json'
import zhSettings from './zh-CN/settings.json'
import zhErrors from './zh-CN/errors.json'
import zhResources from './zh-CN/resources.json'
import zhNarration from './zh-CN/narration.json'
import zhStudio from './zh-CN/studio.json'
import zhBgm from './zh-CN/bgm.json'

// 英文资源 / English resources
import enCommon from './en-US/common.json'
import enHome from './en-US/home.json'
import enProjects from './en-US/projects.json'
import enSettings from './en-US/settings.json'
import enErrors from './en-US/errors.json'
import enResources from './en-US/resources.json'
import enNarration from './en-US/narration.json'
import enStudio from './en-US/studio.json'
import enBgm from './en-US/bgm.json'

/** 读取已保存语言 / Read saved language */
const savedLang = localStorage.getItem('g2v-lang')
/** 检测系统语言 / Detect system language */
const systemLang = navigator.language.startsWith('zh') ? 'zh-CN' : 'en-US'

i18n.use(initReactI18next).init({
  resources: {
    'zh-CN': {
      common: zhCommon,
      home: zhHome,
      projects: zhProjects,
      settings: zhSettings,
      errors: zhErrors,
      resources: zhResources,
      narration: zhNarration,
      studio: zhStudio,
      bgm: zhBgm,
    },
    'en-US': {
      common: enCommon,
      home: enHome,
      projects: enProjects,
      settings: enSettings,
      errors: enErrors,
      resources: enResources,
      narration: enNarration,
      studio: enStudio,
      bgm: enBgm,
    },
  },
  // 语言优先级：localStorage > 系统 > 兜底 / Priority: localStorage > system > fallback
  lng: savedLang || systemLang,
  fallbackLng: 'en-US',
  defaultNS: 'common',
  ns: ['common', 'home', 'projects', 'settings', 'errors', 'resources', 'narration', 'studio', 'bgm'],
  interpolation: {
    // React 已自动转义，关闭 i18next 转义 / React escapes already, disable i18next escape
    escapeValue: false,
  },
  returnNull: false,
})

export default i18n
