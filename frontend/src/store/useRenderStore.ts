/**
 * useRenderStore.ts - 渲染任务状态 / Render Task State (Zustand)
 *
 * 中文：管理当前渲染任务的状态：render_id、进度事件列表、SSE 连接状态。
 *      提供开始/停止订阅的方法。
 * English: Manages current render task state: render_id, progress events, SSE status.
 *          Provides methods to start/stop subscription.
 */

import { create } from 'zustand'
import { subscribeProgress } from '../services/sse'
import type { ProgressEvent, ProgressStage } from '../services/types'

/** SSE 连接状态 / SSE connection status */
export type SSEStatus = 'idle' | 'connecting' | 'connected' | 'closed' | 'error'

/** 渲染状态接口 / Render state interface */
interface RenderState {
  /** 当前渲染任务 ID / Current render task ID */
  renderId: string | null
  /** 进度事件列表（按时间顺序）/ Progress events (chronological) */
  events: ProgressEvent[]
  /** 最新进度事件 / Latest progress event */
  latest: ProgressEvent | null
  /** SSE 连接状态 / SSE connection status */
  sseStatus: SSEStatus
  /** 当前阶段 / Current stage */
  stage: ProgressStage | null
  /** 当前进度 0.0-1.0 / Current progress 0.0-1.0 */
  progress: number
  /** 是否已完成 / Whether completed */
  isDone: boolean
  /** 是否失败 / Whether failed */
  isFailed: boolean
  /** 当前修复尝试次数 / Current repair attempts */
  attempts: number
  /** 累计成本 / Accumulated cost */
  cost: number
  /** 累计输入 token / Accumulated input tokens */
  tokenInput: number
  /** 累计输出 token / Accumulated output tokens */
  tokenOutput: number
  /** cleanup 函数（关闭 SSE）/ cleanup function (close SSE) */
  _cleanup: (() => void) | null

  /** 开始订阅渲染进度 / Start subscribing to render progress */
  startSubscription: (renderId: string) => void
  /** 停止订阅 / Stop subscription */
  stopSubscription: () => void
  /** 重置状态 / Reset state */
  reset: () => void
  /** 设置成本数据 / Set cost data */
  setCost: (cost: number, input: number, output: number) => void
}

/**
 * 渲染状态 Store / Render state store
 *
 * 中文：管理渲染进度的实时状态，订阅 SSE 并更新进度事件。
 * English: Manages real-time render progress state, subscribes SSE and updates events.
 */
export const useRenderStore = create<RenderState>((set, get) => ({
  renderId: null,
  events: [],
  latest: null,
  sseStatus: 'idle',
  stage: null,
  progress: 0,
  isDone: false,
  isFailed: false,
  attempts: 0,
  cost: 0,
  tokenInput: 0,
  tokenOutput: 0,
  _cleanup: null,

  startSubscription: (renderId) => {
    // 先停止已有订阅 / Stop existing subscription first
    const prevCleanup = get()._cleanup
    if (prevCleanup) prevCleanup()

    set({
      renderId,
      events: [],
      latest: null,
      sseStatus: 'connecting',
      stage: null,
      progress: 0,
      isDone: false,
      isFailed: false,
      attempts: 0,
      cost: 0,
      tokenInput: 0,
      tokenOutput: 0,
    })

    // 建立 SSE 订阅 / Establish SSE subscription
    const cleanup = subscribeProgress(
      renderId,
      (event) => {
        const state = get()
        set({
          events: [...state.events, event],
          latest: event,
          stage: event.stage,
          progress: event.progress,
          attempts: event.attempts ?? state.attempts,
          isDone: event.stage === 'done',
          isFailed: event.stage === 'failed',
          sseStatus: 'connected',
        })
      },
      () => {
        // 错误回调 / Error callback
        set({ sseStatus: 'error' })
      },
      () => {
        // 关闭回调 / Close callback
        set({ sseStatus: 'closed' })
      },
    )

    set({ _cleanup: cleanup, sseStatus: 'connected' })
  },

  stopSubscription: () => {
    const cleanup = get()._cleanup
    if (cleanup) {
      cleanup()
    }
    set({ _cleanup: null, sseStatus: 'closed' })
  },

  reset: () => {
    const cleanup = get()._cleanup
    if (cleanup) cleanup()
    set({
      renderId: null,
      events: [],
      latest: null,
      sseStatus: 'idle',
      stage: null,
      progress: 0,
      isDone: false,
      isFailed: false,
      attempts: 0,
      cost: 0,
      tokenInput: 0,
      tokenOutput: 0,
      _cleanup: null,
    })
  },

  setCost: (cost, input, output) => {
    set({ cost, tokenInput: input, tokenOutput: output })
  },
}))
