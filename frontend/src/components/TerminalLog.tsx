/**
 * TerminalLog.tsx - 终端式日志面板 / Terminal-style Log Panel
 *
 * 中文：只读终端面板，显示 DownloadEvent[]，按级别着色，自动滚动到底部。
 *      顶部工具栏：清空按钮、自动滚动开关。
 *      非交互式 shell（安全考虑），仅展示下载子进程的 stdout/stderr。
 * English: Read-only terminal panel, displays DownloadEvent[], colored by level,
 *          auto-scrolls to bottom. Toolbar: clear button, auto-scroll toggle.
 *          Not an interactive shell (security), only displays download subprocess output.
 */

import React, { useEffect, useRef, useState } from 'react'
import { Button, Progress, Space, Switch, Tooltip, Typography } from 'antd'
import {
  ClearOutlined,
  DownOutlined,
  VerticalAlignBottomOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import type { DownloadEvent, DownloadLogLevel, DownloadStatus } from '../services/types'

const { Text } = Typography

/** 级别 → 颜色 / Level → color mapping */
const LEVEL_COLORS: Record<DownloadLogLevel, string> = {
  info: '#e0e0e0',
  warning: '#faad14',
  error: '#ff4d4f',
  success: '#52c41a',
}

/** 级别 → 标签 / Level → label prefix */
const LEVEL_PREFIX: Record<DownloadLogLevel, string> = {
  info: '',
  warning: '[WARN] ',
  error: '[ERROR] ',
  success: '[OK] ',
}

interface TerminalLogProps {
  /** 日志事件列表 / Log event list */
  events: DownloadEvent[]
  /** 当前进度 0.0-1.0 / Current progress */
  progress: number
  /** 下载状态 / Download status */
  status: DownloadStatus
  /** 清空回调 / Clear callback */
  onClear?: () => void
  /** 面板高度（默认 400px）/ Panel height (default 400px) */
  height?: number | string
}

/**
 * TerminalLog - 终端式日志面板 / Terminal-style log panel
 *
 * 中文：以终端样式渲染下载日志，支持自动滚动、清空、进度显示。
 * English: Renders download logs in terminal style with auto-scroll, clear, progress bar.
 */
const TerminalLog: React.FC<TerminalLogProps> = ({
  events,
  progress,
  status,
  onClear,
  height = 400,
}) => {
  const { t } = useTranslation(['resources'])
  const containerRef = useRef<HTMLDivElement>(null)
  const [autoScroll, setAutoScroll] = useState(true)

  // 自动滚动到底部 / Auto-scroll to bottom
  useEffect(() => {
    if (autoScroll && containerRef.current) {
      containerRef.current.scrollTop = containerRef.current.scrollHeight
    }
  }, [events, autoScroll])

  /** 是否正在下载 / Whether currently downloading */
  const isRunning = status === 'running'
  /** 进度百分比 / Progress percentage */
  const progressPercent = Math.round(progress * 100)

  return (
    <div
      style={{
        border: '1px solid #333',
        borderRadius: 6,
        overflow: 'hidden',
        background: '#1e1e1e',
      }}
    >
      {/* 工具栏 / Toolbar */}
      <div
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          padding: '6px 12px',
          background: '#252526',
          borderBottom: '1px solid #333',
        }}
      >
        <Space size="small">
          {/* 状态指示灯 / Status indicator */}
          <span
            style={{
              display: 'inline-block',
              width: 8,
              height: 8,
              borderRadius: '50%',
              background: isRunning
                ? '#52c41a'
                : status === 'done'
                  ? '#52c41a'
                  : status === 'failed'
                    ? '#ff4d4f'
                    : status === 'cancelled'
                      ? '#faad14'
                      : '#666',
              marginRight: 4,
            }}
          />
          <Text style={{ color: '#ccc', fontSize: 12 }}>
            {isRunning
              ? t('resources:terminal.running')
              : status === 'done'
                ? t('resources:terminal.done')
                : status === 'failed'
                  ? t('resources:terminal.failed')
                  : status === 'cancelled'
                    ? t('resources:terminal.cancelled')
                    : t('resources:terminal.idle')}
          </Text>
          {isRunning && progress > 0 && (
            <Text style={{ color: '#888', fontSize: 12 }}>{progressPercent}%</Text>
          )}
        </Space>

        <Space size="small">
          {/* 自动滚动开关 / Auto-scroll toggle */}
          <Tooltip title={t('resources:terminal.autoScroll')}>
            <Switch
              size="small"
              checked={autoScroll}
              onChange={setAutoScroll}
              checkedChildren={<VerticalAlignBottomOutlined />}
              unCheckedChildren={<DownOutlined />}
            />
          </Tooltip>
          {/* 清空按钮 / Clear button */}
          {onClear && (
            <Button
              size="small"
              type="text"
              icon={<ClearOutlined />}
              onClick={onClear}
              style={{ color: '#888' }}
            />
          )}
        </Space>
      </div>

      {/* 进度条 / Progress bar */}
      {isRunning && progress > 0 && (
        <Progress
          percent={progressPercent}
          size="small"
          strokeColor={{ from: '#1677ff', to: '#52c41a' }}
          style={{ margin: 0, padding: 0 }}
          showInfo={false}
        />
      )}

      {/* 日志内容区 / Log content area */}
      <div
        ref={containerRef}
        style={{
          height,
          overflowY: 'auto',
          padding: '8px 12px',
          fontFamily: 'Menlo, Monaco, "Courier New", monospace',
          fontSize: 13,
          lineHeight: 1.6,
        }}
      >
        {events.length === 0 ? (
          <div style={{ color: '#666' }}>
            {t('resources:terminal.empty')}
          </div>
        ) : (
          events.map((event, idx) => (
            <div
              key={idx}
              style={{
                color: LEVEL_COLORS[event.level] || '#e0e0e0',
                whiteSpace: 'pre-wrap',
                wordBreak: 'break-all',
              }}
            >
              {/* 时间戳 / Timestamp */}
              {event.timestamp && (
                <span style={{ color: '#666' }}>
                  [{event.timestamp.slice(11, 19)}]{' '}
                </span>
              )}
              {/* 级别前缀 / Level prefix */}
              {LEVEL_PREFIX[event.level]}
              {/* 消息内容 / Message content */}
              {event.message}
              {/* 进度详情 / Progress detail */}
              {event.detail && (
                <span style={{ color: '#888' }}> ({event.detail})</span>
              )}
            </div>
          ))
        )}
      </div>
    </div>
  )
}

export default TerminalLog
