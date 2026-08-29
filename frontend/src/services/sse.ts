/**
 * sse.ts - SSE 进度订阅 / SSE Progress Subscription
 *
 * 中文：用 EventSource 订阅渲染任务的 SSE 进度流，解析 progress 事件，忽略 ping。
 *      返回 cleanup 函数用于关闭连接。
 * English: Subscribes to render task SSE progress stream via EventSource,
 *          parses progress events, ignores ping. Returns cleanup to close.
 */

import { API_BASE } from './api'
import type { ProgressEvent, LlmLogEvent } from './types'

/**
 * 订阅渲染进度 / Subscribe to render progress
 *
 * 中文：建立 EventSource 连接，收到 progress 事件时回调 onEvent。
 *      ping 事件忽略，连接出错回调 onError，连接关闭回调 onClose。
 * English: Opens EventSource, calls onEvent on progress events.
 *          Ignores ping; calls onError on error, onClose on close.
 *
 * @param renderId 渲染任务 ID / Render task ID
 * @param onEvent 进度事件回调 / Progress event callback
 * @param onError 错误回调 / Error callback
 * @param onClose 关闭回调 / Close callback
 * @returns cleanup 函数，调用以关闭连接 / cleanup function to close connection
 */
export function subscribeProgress(
  renderId: string,
  onEvent: (event: ProgressEvent) => void,
  onError?: (error: Event) => void,
  onClose?: () => void,
): () => void {
  const url = `${API_BASE}/renders/${renderId}/events`
  // EventSource 自动处理重连 / EventSource auto-reconnects
  const source = new EventSource(url)
  let closed = false

  // 监听 progress 事件 / Listen for progress events
  source.addEventListener('progress', (e: MessageEvent) => {
    try {
      const data: ProgressEvent = JSON.parse(e.data)
      onEvent(data)

      // done / failed 后自动关闭 / Auto-close on done/failed
      if (data.stage === 'done' || data.stage === 'failed') {
        closed = true
        source.close()
        onClose?.()
      }
    } catch (err) {
      console.error('[SSE] 解析进度事件失败 / Failed to parse progress event:', err)
    }
  })

  // ping 事件忽略（保持连接活跃）/ Ignore ping events (keep-alive)
  source.addEventListener('ping', () => {
    // 心跳，无需处理 / Heartbeat, no action needed
  })

  // 错误处理 / Error handling
  source.onerror = (e) => {
    // EventSource 在连接关闭时也会触发 onerror / onerror fires on close too
    if (source.readyState === EventSource.CLOSED) {
      if (!closed) {
        closed = true
        onClose?.()
      }
    } else {
      onError?.(e)
    }
  }

  // 返回 cleanup 函数 / Return cleanup function
  return () => {
    if (!closed) {
      closed = true
      source.close()
      onClose?.()
    }
  }
}

/**
 * 订阅 LLM 任务日志 / Subscribe to LLM task logs
 *
 * 中文：建立 EventSource 连接，监听 log/result/done/ping 四种事件。
 *      log 事件调用 onLog，result 事件调用 onResult，done 事件调用 onDone 后自动关闭。
 * English: Opens EventSource, listens for log/result/done/ping events.
 *          Calls onLog on log events, onResult on result events,
 *          onDone on done events then auto-closes.
 *
 * @param taskId LLM 任务 ID / LLM task ID
 * @param onLog 日志事件回调 / Log event callback
 * @param onResult 结果事件回调 / Result event callback
 * @param onDone 完成事件回调 / Done event callback
 * @param onError 错误回调 / Error callback
 * @returns cleanup 函数，调用以关闭连接 / cleanup function to close connection
 */
export function subscribeLlmTask(
  taskId: string,
  onLog: (event: LlmLogEvent) => void,
  onResult: (event: LlmLogEvent) => void,
  onDone: (event: LlmLogEvent) => void,
  onError?: (error: Event) => void,
): () => void {
  const url = `${API_BASE}/llm-tasks/${taskId}/events`
  const source = new EventSource(url)
  let closed = false

  // log 事件 / log events
  source.addEventListener('log', (e: MessageEvent) => {
    try {
      const data: LlmLogEvent = JSON.parse(e.data)
      onLog(data)
    } catch (err) {
      console.error('[SSE] 解析 LLM 日志事件失败 / Failed to parse LLM log event:', err)
    }
  })

  // result 事件 / result events
  source.addEventListener('result', (e: MessageEvent) => {
    try {
      const data: LlmLogEvent = JSON.parse(e.data)
      onResult(data)
    } catch (err) {
      console.error('[SSE] 解析 LLM 结果事件失败 / Failed to parse LLM result event:', err)
    }
  })

  // done 事件：自动关闭 / done events: auto-close
  source.addEventListener('done', (e: MessageEvent) => {
    try {
      const data: LlmLogEvent = JSON.parse(e.data)
      onDone(data)
    } catch (err) {
      console.error('[SSE] 解析 LLM 完成事件失败 / Failed to parse LLM done event:', err)
    }
    closed = true
    source.close()
  })

  // ping 事件忽略（保持连接活跃）/ Ignore ping events (keep-alive)
  source.addEventListener('ping', () => {
    // 心跳，无需处理 / Heartbeat, no action needed
  })

  // 错误处理 / Error handling
  source.onerror = (e) => {
    if (source.readyState === EventSource.CLOSED) {
      if (!closed) {
        closed = true
      }
    } else {
      onError?.(e)
    }
  }

  // 返回 cleanup 函数 / Return cleanup function
  return () => {
    if (!closed) {
      closed = true
      source.close()
    }
  }
}

