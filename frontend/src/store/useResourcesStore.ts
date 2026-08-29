/**
 * useResourcesStore.ts - 资源管理状态 / Resources Management State (Zustand)
 *
 * 中文：管理资源管理页面的状态：运行时状态、下载进度事件、代码化素材列表。
 *      零素材架构：所有素材均为代码（GDScript/Shader），无文件资产下载/导入。
 * English: Manages resources page state: runtime status, download events, and
 *          code asset list. Zero-material architecture: every asset is code
 *          (GDScript/Shader); no file asset downloads/imports.
 */

import { create } from 'zustand'
import { api } from '../services/api'
import { subscribeDownload } from '../services/resourcesSse'
import type {
  AssetCategoriesResponse,
  AssetEntry,
  AssetSourcesResponse,
  BgmDownloadRequest,
  CreateCodeAssetRequest,
  DownloadDoneEvent,
  DownloadEvent,
  DownloadStatus,
  ModulesStatusResponse,
  ModuleStatus,
  ModuleInstallResponse,
  RuntimeStatus,
  StartDownloadResponse,
  UpdateAssetRequest,
} from '../services/types'

/** 最大保留日志条数 / Max log entries to keep */
const MAX_EVENTS = 500

/** 资源管理状态接口 / Resources state interface */
interface ResourcesState {
  // ===== 运行时状态 / Runtime status =====
  runtimeStatus: RuntimeStatus | null
  loadingStatus: boolean

  // ===== 模块状态 / Module status =====
  modulesStatus: ModuleStatus[] | null
  modulesSummary: { total: number; installed: number; missing: number } | null
  loadingModules: boolean

  // ===== 下载（运行时/BGM）/ Download (runtime/BGM) =====
  downloadTaskId: string | null
  downloadEvents: DownloadEvent[]
  downloadStatus: DownloadStatus
  downloadProgress: number
  /** cleanup 函数（关闭 SSE）/ cleanup function (close SSE) */
  _cleanup: (() => void) | null

  // ===== 代码素材 / Code assets =====
  assets: AssetEntry[]
  categories: AssetCategoriesResponse | null
  loadingAssets: boolean

  // ===== 资源源清单（仅 BGM）/ Source catalog (BGM only) =====
  assetSources: AssetSourcesResponse | null
  loadingAssetSources: boolean

  // ===== Actions: 运行时 / Runtime actions =====
  fetchRuntimeStatus: () => Promise<void>

  // ===== Actions: 模块 / Module actions =====
  fetchModulesStatus: () => Promise<void>
  startModuleInstall: (moduleId: string) => Promise<void>

  // ===== Actions: 下载 / Download actions =====
  startRuntimeDownload: (target: 'godot' | 'ffmpeg' | 'all', force?: boolean) => Promise<void>
  /** 中文：启动 BGM 下载 / Start BGM download */
  startBgmDownload: (req: BgmDownloadRequest) => Promise<void>
  cancelDownload: () => Promise<void>
  clearEvents: () => void

  // ===== Actions: 代码素材 / Code asset actions =====
  fetchAssets: (source?: string, q?: string, type?: string) => Promise<void>
  fetchCategories: () => Promise<void>
  /** 中文：获取资产源清单（仅 BGM）/ Fetch source catalog (BGM only) */
  fetchAssetSources: () => Promise<void>
  /** 中文：创建代码化素材 / Create a code asset */
  createCodeAsset: (req: CreateCodeAssetRequest) => Promise<AssetEntry>
  removeAsset: (id: string) => Promise<void>
  updateAsset: (id: string, req: UpdateAssetRequest) => Promise<void>

  // ===== 通用 / General =====
  reset: () => void
  _subscribeSse: (taskId: string) => void
}

/**
 * 资源管理 Store / Resources store
 *
 * 中文：管理资源页面的全部状态，包括 SSE 下载订阅与代码素材 CRUD。
 * English: Manages all resources page state, including SSE download subscription
 *          and code asset CRUD.
 */
export const useResourcesStore = create<ResourcesState>((set, get) => ({
  runtimeStatus: null,
  loadingStatus: false,

  modulesStatus: null,
  modulesSummary: null,
  loadingModules: false,

  downloadTaskId: null,
  downloadEvents: [],
  downloadStatus: 'idle',
  downloadProgress: 0,
  _cleanup: null,

  assets: [],
  categories: null,
  loadingAssets: false,

  assetSources: null,
  loadingAssetSources: false,

  // ===== 运行时状态 / Runtime status =====

  fetchRuntimeStatus: async () => {
    set({ loadingStatus: true })
    try {
      const status = await api.get<RuntimeStatus>('/resources/runtime/status')
      set({ runtimeStatus: status, loadingStatus: false })
    } catch (err) {
      console.error('[ResourcesStore] 获取运行时状态失败 / Failed to fetch runtime status:', err)
      set({ loadingStatus: false })
    }
  },

  // ===== 模块状态 / Module status =====

  fetchModulesStatus: async () => {
    set({ loadingModules: true })
    try {
      const resp = await api.get<ModulesStatusResponse>('/resources/modules/status')
      set({
        modulesStatus: resp.modules,
        modulesSummary: {
          total: resp.total,
          installed: resp.installed,
          missing: resp.missing,
        },
        loadingModules: false,
      })
    } catch (err) {
      console.error('[ResourcesStore] 获取模块状态失败 / Failed to fetch module status:', err)
      set({ loadingModules: false })
    }
  },

  startModuleInstall: async (moduleId: string) => {
    // 先停止已有订阅 / Stop existing subscription first
    const prevCleanup = get()._cleanup
    if (prevCleanup) prevCleanup()

    set({
      downloadEvents: [],
      downloadProgress: 0,
      downloadStatus: 'running',
    })

    try {
      const resp = await api.post<ModuleInstallResponse>('/resources/modules/install', {
        module: moduleId,
      })
      set({ downloadTaskId: resp.task_id })
      get()._subscribeSse(resp.task_id)
    } catch (err) {
      set({ downloadStatus: 'failed' })
      console.error('[ResourcesStore] 启动模块安装失败 / Failed to start module install:', err)
    }
  },

  // ===== 下载 / Download =====

  startRuntimeDownload: async (target, force = false) => {
    // 先停止已有订阅 / Stop existing subscription first
    const prevCleanup = get()._cleanup
    if (prevCleanup) prevCleanup()

    set({
      downloadEvents: [],
      downloadProgress: 0,
      downloadStatus: 'running',
    })

    try {
      const resp = await api.post<StartDownloadResponse>('/resources/runtime/download', {
        target,
        force,
      })
      set({ downloadTaskId: resp.task_id })
      get()._subscribeSse(resp.task_id)
    } catch (err) {
      set({ downloadStatus: 'failed' })
      console.error('[ResourcesStore] 启动运行时下载失败 / Failed to start runtime download:', err)
    }
  },

  startBgmDownload: async (req: BgmDownloadRequest) => {
    const prevCleanup = get()._cleanup
    if (prevCleanup) prevCleanup()

    set({
      downloadEvents: [],
      downloadProgress: 0,
      downloadStatus: 'running',
    })

    try {
      const resp = await api.post<{ task_id: string }>('/resources/bgm/download', req)
      set({ downloadTaskId: resp.task_id })
      get()._subscribeSse(resp.task_id)
    } catch (err) {
      set({ downloadStatus: 'failed' })
      console.error('[ResourcesStore] 启动 BGM 下载失败 / Failed to start BGM download:', err)
    }
  },

  cancelDownload: async () => {
    const taskId = get().downloadTaskId
    if (!taskId) return
    try {
      await api.post(`/resources/download/${taskId}/cancel`)
    } catch (err) {
      console.error('[ResourcesStore] 取消下载失败 / Failed to cancel download:', err)
    }
    // SSE 会在收到 done(cancelled) 事件后自动关闭 / SSE auto-closes on done(cancelled) event
  },

  clearEvents: () => {
    set({ downloadEvents: [], downloadProgress: 0 })
  },

  // ===== 代码素材 / Code assets =====

  fetchAssets: async (source = 'all', q = '', type) => {
    set({ loadingAssets: true })
    try {
      const resp = await api.get<{ items: AssetEntry[]; total: number }>('/resources/assets', {
        source,
        q,
        type,
        limit: 200,
      })
      set({ assets: resp.items, loadingAssets: false })
    } catch (err) {
      console.error('[ResourcesStore] 获取代码素材列表失败 / Failed to fetch code assets:', err)
      set({ loadingAssets: false })
    }
  },

  fetchCategories: async () => {
    try {
      const cats = await api.get<AssetCategoriesResponse>('/resources/assets/categories')
      set({ categories: cats })
    } catch (err) {
      console.error('[ResourcesStore] 获取分类统计失败 / Failed to fetch categories:', err)
    }
  },

  fetchAssetSources: async () => {
    set({ loadingAssetSources: true })
    try {
      const resp = await api.get<AssetSourcesResponse>('/resources/asset-sources')
      set({ assetSources: resp, loadingAssetSources: false })
    } catch (err) {
      console.error('[ResourcesStore] 获取资源源清单失败 / Failed to fetch asset sources:', err)
      set({ loadingAssetSources: false })
    }
  },

  createCodeAsset: async (req: CreateCodeAssetRequest) => {
    const resp = await api.post<{ asset: AssetEntry; success: boolean }>(
      '/resources/assets/code',
      req,
    )
    // 刷新分类统计与列表 / Refresh categories and list
    get().fetchCategories()
    get().fetchAssets()
    return resp.asset
  },

  removeAsset: async (id: string) => {
    await api.delete(`/resources/assets/${id}`)
    // 从本地列表移除 / Remove from local list
    set((state) => ({
      assets: state.assets.filter((a) => a.id !== id),
    }))
    get().fetchCategories()
  },

  updateAsset: async (id: string, req: UpdateAssetRequest) => {
    const resp = await api.patch<{ asset: AssetEntry; success: boolean }>(
      `/resources/assets/${id}`,
      req,
    )
    // 更新本地列表 / Update local list
    set((state) => ({
      assets: state.assets.map((a) => (a.id === id ? resp.asset : a)),
    }))
    get().fetchCategories()
  },

  // ===== 通用 / General =====

  reset: () => {
    const cleanup = get()._cleanup
    if (cleanup) cleanup()
    set({
      downloadTaskId: null,
      downloadEvents: [],
      downloadStatus: 'idle',
      downloadProgress: 0,
      _cleanup: null,
    })
  },

  /**
   * 建立 SSE 订阅（内部方法）/ Establish SSE subscription (internal)
   *
   * 中文：订阅下载进度，收到 log 事件追加到列表，收到 done 事件更新最终状态。
   * English: Subscribes to download progress, appends log events, updates final status on done.
   */
  _subscribeSse: (taskId: string) => {
    const cleanup = subscribeDownload(
      taskId,
      (event: DownloadEvent) => {
        const state = get()
        // 追加事件，超过上限截断旧事件 / Append event, truncate old events if over limit
        const events = [...state.downloadEvents, event]
        if (events.length > MAX_EVENTS) {
          events.splice(0, events.length - MAX_EVENTS)
        }
        set({
          downloadEvents: events,
          downloadProgress: event.progress ?? state.downloadProgress,
          downloadStatus: 'running',
        })
      },
      (done: DownloadDoneEvent) => {
        set({
          downloadStatus: done.success ? 'done' : done.cancelled ? 'cancelled' : 'failed',
          downloadProgress: done.success ? 1 : get().downloadProgress,
        })
        // 下载/安装成功后刷新状态 / Refresh status after successful download/install
        if (done.success) {
          get().fetchRuntimeStatus()
          get().fetchModulesStatus()
          get().fetchCategories()
        }
      },
      () => {
        // 错误回调 / Error callback
        set({ downloadStatus: 'failed' })
      },
    )
    set({ _cleanup: cleanup })
  },
}))
