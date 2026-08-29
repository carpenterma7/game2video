/**
 * resourcesSse.ts - 下载进度 SSE 订阅 / Download Progress SSE Subscription
 *
 * 中文：用 EventSource 订阅资源下载任务的 SSE 进度流，解析 log/done 事件，忽略 ping。
 *      返回 cleanup 函数用于关闭连接。
 * English: Subscribes to resource download SSE stream via EventSource,
 *          parses log/done events, ignores ping. Returns cleanup to close.
 */

import { API_BASE } from './api'
import type { DownloadDoneEvent, DownloadEvent } from './types'

/**
 * 订阅下载进度 / Subscribe to download progress
 *
 * 中文：建立 EventSource 连接，收到 log 事件时回调 onEvent，收到 done 事件时回调 onDone。
 *      ping 事件忽略，连接出错回调 onError。
 * English: Opens EventSource, calls onEvent on log events, onDone on done events.
 *          Ignores ping; calls onError on error.
 *
 * @param taskId 下载任务 ID / Download task ID
 * @param onEvent 日志事件回调 / Log event callback
 * @param onDone 完成事件回调 / Done event callback
 * @param onError 错误回调 / Error callback
 * @returns cleanup 函数，调用以关闭连接 / cleanup function to close connection
 */
export function subscribeDownload(
  taskId: string,
  onEvent: (event: DownloadEvent) => void,
  onDone: (event: DownloadDoneEvent) => void,
  onError?: (error: Event) => void,
): () => void {
  const url = `${API_BASE}/resources/download/${taskId}/events`
  // EventSource 自动处理重连 / EventSource auto-reconnects
  const source = new EventSource(url)
  let closed = false

  // 监听 log 事件 / Listen for log events
  source.addEventListener('log', (e: MessageEvent) => {
    try {
      const data: DownloadEvent = JSON.parse(e.data)
      onEvent(data)
    } catch (err) {
      console.error('[ResourcesSSE] 解析日志事件失败 / Failed to parse log event:', err)
    }
  })

  // 监听 done 事件 / Listen for done events
  source.addEventListener('done', (e: MessageEvent) => {
    try {
      const data: DownloadDoneEvent = JSON.parse(e.data)
      closed = true
      source.close()
      onDone(data)
    } catch (err) {
      console.error('[ResourcesSSE] 解析完成事件失败 / Failed to parse done event:', err)
      // 解析失败也视为完成 / Treat parse failure as done
      closed = true
      source.close()
      onDone({ success: false, message: '解析完成事件失败 / Failed to parse done event' })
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
        // 未收到 done 事件就关闭，视为错误 / Closed without done event, treat as error
        onError?.(e)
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
