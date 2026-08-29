/**
 * useNarrationStore.ts - 旁白编辑器状态 / Narration Editor State (Zustand)
 *
 * 中文：管理旁白编辑器的项目数据、内容图谱、场景选择、编辑中的旁白文本、
 *      按场景语音映射，以及加载/保存/重新生成的异步状态。
 * English: Manages narration editor state: project data, content graph,
 *          scene selection, in-progress narration edits, per-scene voice mapping,
 *          and async loading/saving/regenerating flags.
 */

import { create } from 'zustand'
import type { Project, ContentGraph, Scene } from '../services/types'
import { getProjectContentGraph, editNarration } from '../services/api'

/** 旁白编辑器状态接口 / Narration editor state interface */
interface NarrationState {
  /** 当前项目 ID / Current project ID */
  projectId: string | null
  /** 项目元数据 / Project metadata */
  project: Project | null
  /** 内容图谱 / Content graph */
  graph: ContentGraph | null
  /** 当前选中场景 ID / Currently selected scene ID */
  selectedSceneId: string | null
  /**
   * 编辑中的旁白文本（场景 ID → 文本）/ In-progress narration edits
   *
   * 中文：与原始 scene.narration 区分，用于 dirty 检测。
   * English: Separate from original scene.narration for dirty detection.
   */
  editedNarrations: Record<string, string>
  /** 按场景语音映射 / Per-scene voice mapping */
  sceneVoices: Record<string, string>

  /** 异步状态 / Async flags */
  loading: boolean
  saving: boolean
  regenerating: boolean
  /** 错误信息 / Error message */
  error: string | null

  // ===== Actions =====
  /** 加载项目与内容图谱 / Load project and content graph */
  loadProject: (projectId: string) => Promise<void>
  /** 选择场景 / Select a scene */
  selectScene: (sceneId: string) => void
  /** 设置场景旁白文本（编辑中）/ Set in-progress narration text for a scene */
  setNarration: (sceneId: string, text: string) => void
  /** 设置场景语音 / Set voice for a scene */
  setSceneVoice: (sceneId: string, voice: string) => void
  /**
   * 保存单个场景旁白 / Save a single scene's narration
   *
   * 中文：调用后端 /narration/edit，成功后同步原始 graph 中的 narration 并清除该场景 dirty。
   * English: Calls backend /narration/edit; on success syncs original graph narration
   *          and clears dirty state for that scene.
   */
  saveScene: (sceneId: string) => Promise<boolean>
  /**
   * 保存所有已编辑场景 / Save all edited scenes
   *
   * 中文：遍历 editedNarrations 中与原始 narration 不同的场景，逐个保存。
   * English: Iterates edited scenes differing from original, saves each.
   */
  saveAll: () => Promise<boolean>
  /**
   * 应用上传脚本分段到编辑器 / Apply uploaded script segments to editor
   *
   * 中文：将解析后的分段填入 editedNarrations（按场景顺序），不立即保存。
   * English: Fills parsed segments into editedNarrations (by scene order), no save yet.
   */
  applySegments: (segments: string[]) => void
  /** 重置 dirty 状态（从 graph 同步）/ Reset dirty state (sync from graph) */
  resetDirty: () => void
  /** 清空状态 / Clear all state */
  clear: () => void
}

/**
 * 旁白编辑器 Store / Narration editor store
 *
 * 中文：使用 Zustand 创建，状态变更触发 React 重渲染。
 * English: Created with Zustand; state changes trigger React re-render.
 */
export const useNarrationStore = create<NarrationState>((set, get) => ({
  projectId: null,
  project: null,
  graph: null,
  selectedSceneId: null,
  editedNarrations: {},
  sceneVoices: {},
  loading: false,
  saving: false,
  regenerating: false,
  error: null,

  loadProject: async (projectId: string) => {
    set({ loading: true, error: null, projectId })
    try {
      const { project, graph } = await getProjectContentGraph(projectId)
      // 默认选中第一个场景 / Select first scene by default
      const firstSceneId = graph && graph.scenes.length > 0 ? graph.scenes[0].id : null
      set({
        project,
        graph,
        selectedSceneId: firstSceneId,
        // 用原始旁白初始化编辑缓冲 / Init edit buffer from original narration
        editedNarrations: {},
        sceneVoices: {},
      })
      // 初始化编辑缓冲 / Initialize edit buffer
      if (graph) {
        const buffer: Record<string, string> = {}
        graph.scenes.forEach((s) => {
          buffer[s.id] = s.narration ?? ''
        })
        set({ editedNarrations: buffer })
      }
    } catch (err) {
      console.error('加载项目失败 / Load project failed:', err)
      set({ error: String(err) })
    } finally {
      set({ loading: false })
    }
  },

  selectScene: (sceneId: string) => {
    set({ selectedSceneId: sceneId })
  },

  setNarration: (sceneId: string, text: string) => {
    set((state) => ({
      editedNarrations: { ...state.editedNarrations, [sceneId]: text },
    }))
  },

  setSceneVoice: (sceneId: string, voice: string) => {
    set((state) => ({
      sceneVoices: { ...state.sceneVoices, [sceneId]: voice },
    }))
  },

  saveScene: async (sceneId: string) => {
    const { projectId, editedNarrations } = get()
    if (!projectId) return false
    const text = editedNarrations[sceneId] ?? ''
    set({ saving: true, error: null })
    try {
      await editNarration(projectId, sceneId, text)
      // 同步原始 graph 中的 narration / Sync original graph narration
      set((state) => {
        if (!state.graph) return {}
        const scenes = state.graph.scenes.map((s) =>
          s.id === sceneId ? { ...s, narration: text } : s,
        )
        return { graph: { ...state.graph, scenes } }
      })
      return true
    } catch (err) {
      console.error('保存旁白失败 / Save narration failed:', err)
      set({ error: String(err) })
      return false
    } finally {
      set({ saving: false })
    }
  },

  saveAll: async () => {
    const { projectId, graph, editedNarrations } = get()
    if (!projectId || !graph) return false
    // 找出与原始 narration 不同的场景 / Find scenes differing from original
    const dirtySceneIds = graph.scenes
      .filter((s) => (editedNarrations[s.id] ?? '') !== (s.narration ?? ''))
      .map((s) => s.id)
    if (dirtySceneIds.length === 0) return true

    set({ saving: true, error: null })
    try {
      // 逐个保存（后端单场景接口）/ Save each (backend is single-scene)
      for (const sceneId of dirtySceneIds) {
        const text = editedNarrations[sceneId] ?? ''
        await editNarration(projectId, sceneId, text)
      }
      // 同步原始 graph / Sync original graph
      set((state) => {
        if (!state.graph) return {}
        const scenes = state.graph.scenes.map((s) => ({
          ...s,
          narration: editedNarrations[s.id] ?? s.narration ?? '',
        }))
        return { graph: { ...state.graph, scenes } }
      })
      return true
    } catch (err) {
      console.error('批量保存旁白失败 / Save all narration failed:', err)
      set({ error: String(err) })
      return false
    } finally {
      set({ saving: false })
    }
  },

  applySegments: (segments: string[]) => {
    const { graph } = get()
    if (!graph) return
    const buffer: Record<string, string> = {}
    graph.scenes.forEach((s, i) => {
      // 保留已有编辑，仅覆盖有对应分段的场景 / Keep existing edits, overwrite where segment exists
      buffer[s.id] = i < segments.length ? segments[i] : (get().editedNarrations[s.id] ?? '')
    })
    set({ editedNarrations: buffer })
  },

  resetDirty: () => {
    const { graph } = get()
    if (!graph) return
    const buffer: Record<string, string> = {}
    graph.scenes.forEach((s) => {
      buffer[s.id] = s.narration ?? ''
    })
    set({ editedNarrations: buffer })
  },

  clear: () => {
    set({
      projectId: null,
      project: null,
      graph: null,
      selectedSceneId: null,
      editedNarrations: {},
      sceneVoices: {},
      loading: false,
      saving: false,
      regenerating: false,
      error: null,
    })
  },
}))

/**
 * 选择器：当前选中场景 / Selector: currently selected scene
 *
 * 中文：从 graph 中取出 selectedSceneId 对应的场景对象。
 * English: Returns the scene object matching selectedSceneId from graph.
 */
export function useSelectedScene(): Scene | null {
  return useNarrationStore((s) => {
    if (!s.graph || !s.selectedSceneId) return null
    return s.graph.scenes.find((sc) => sc.id === s.selectedSceneId) ?? null
  })
}

/**
 * 选择器：是否有未保存的修改 / Selector: has unsaved changes
 *
 * 中文：比较 editedNarrations 与原始 graph narration，任一不同即 dirty。
 * English: Compares editedNarrations with original graph narration; any diff = dirty.
 */
export function useIsDirty(): boolean {
  return useNarrationStore((s) => {
    if (!s.graph) return false
    return s.graph.scenes.some(
      (sc) => (s.editedNarrations[sc.id] ?? '') !== (sc.narration ?? ''),
    )
  })
}
