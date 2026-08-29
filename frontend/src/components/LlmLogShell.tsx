/**
 * LlmLogShell.tsx - LLM 交互日志终端 / LLM Interaction Log Terminal
 *
 * 中文：展示 LLM 任务的 SSE 日志流，深色终端样式，按级别着色，自动滚动。
 *      顶部工具栏含 LLM 信息（provider + model）、状态指示灯、自动滚动开关、清空按钮。
 *      支持 log / result / done 三种事件类型，result 事件以高亮区块展示。
 * English: Displays LLM task SSE log stream in dark terminal style, colored by level,
 *          auto-scrolls. Toolbar shows LLM info (provider + model), status indicator,
 *          auto-scroll toggle, clear button. Supports log / result / done event types.
 */

import React, { useEffect, useRef, useState } from 'react'
import { Button, Space, Switch, Tooltip, Typography, Tag } from 'antd'
import {
  ClearOutlined,
  DownOutlined,
  VerticalAlignBottomOutlined,
  RobotOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import type { LlmLogEvent } from '../services/types'

const { Text } = Typography

/** 级别 → 颜色 / Level → color mapping */
const LEVEL_COLORS: Record<string, string> = {
  info: '#e0e0e0',
  warning: '#faad14',
  error: '#ff4d6d',
  success: '#52c41a',
}

/** 级别 → 标签前缀 / Level → label prefix */
const LEVEL_PREFIX: Record<string, string> = {
  info: '',
  warning: '[WARN] ',
  error: '[ERROR] ',
  success: '[OK] ',
}

interface LlmLogShellProps {
  /** 日志事件列表 / Log event list */
  events: LlmLogEvent[]
  /** 是否正在运行 / Whether currently running */
  running: boolean
  /** LLM Provider 名称 / LLM provider name */
  providerName?: string
  /** LLM 模型名称 / LLM model name */
  modelName?: string
  /** 是否完成（成功/失败）/ Whether done (success/failure) */
  done?: boolean
  /** 是否成功 / Whether succeeded */
  success?: boolean
  /** 清空回调 / Clear callback */
  onClear?: () => void
  /** 面板高度（默认 300px）/ Panel height (default 300px) */
  height?: number | string
}

/**
 * LlmLogShell - LLM 交互日志终端 / LLM interaction log terminal
 *
 * 中文：以终端样式渲染 LLM 交互日志，支持自动滚动、清空、LLM 信息展示。
 * English: Renders LLM interaction logs in terminal style with auto-scroll, clear, LLM info.
 */
const LlmLogShell: React.FC<LlmLogShellProps> = ({
  events,
  running,
  providerName,
  modelName,
  done,
  success,
  onClear,
  height = 300,
}) => {
  const { t } = useTranslation(['studio'])
  const containerRef = useRef<HTMLDivElement>(null)
  const [autoScroll, setAutoScroll] = useState(true)

  // 自动滚动到底部 / Auto-scroll to bottom
  useEffect(() => {
    if (autoScroll && containerRef.current) {
      containerRef.current.scrollTop = containerRef.current.scrollHeight
    }
  }, [events, autoScroll])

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
          flexWrap: 'wrap',
          gap: 4,
        }}
      >
        <Space size="small" wrap>
          {/* 状态指示灯 / Status indicator */}
          <span
            style={{
              display: 'inline-block',
              width: 8,
              height: 8,
              borderRadius: '50%',
              background: running
                ? '#52c41a'
                : done
                  ? success
                    ? '#52c41a'
                    : '#ff4d6d'
                  : '#666',
              marginRight: 4,
              animation: running ? 'pulse 1.5s infinite' : 'none',
            }}
          />
          <Text style={{ color: '#ccc', fontSize: 12 }}>
            {running
              ? t('studio:llmLog.running')
              : done
                ? success
                  ? t('studio:llmLog.done')
                  : t('studio:llmLog.failed')
                : t('studio:llmLog.empty')}
          </Text>
          {/* LLM 信息 / LLM info */}
          {providerName && (
            <Tag
              icon={<RobotOutlined />}
              color="purple"
              style={{ fontSize: 11, margin: 0, lineHeight: '18px' }}
            >
              {providerName}
            </Tag>
          )}
          {modelName && (
            <Text style={{ color: '#888', fontSize: 11 }}>{modelName}</Text>
          )}
        </Space>

        <Space size="small">
          {/* 自动滚动开关 / Auto-scroll toggle */}
          <Tooltip title={t('studio:llmLog.autoScroll')}>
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
            {t('studio:llmLog.empty')}
          </div>
        ) : (
          events.map((event, idx) => {
            // result 事件以高亮区块展示 / Render result events as highlighted blocks
            if (event.type === 'result') {
              return (
                <div
                  key={idx}
                  style={{
                    color: '#52c41a',
                    whiteSpace: 'pre-wrap',
                    wordBreak: 'break-all',
                    borderTop: '1px dashed #444',
                    paddingTop: 4,
                    marginTop: 4,
                  }}
                >
                  {event.timestamp && (
                    <span style={{ color: '#666' }}>
                      [{event.timestamp.slice(11, 19)}]{' '}
                    </span>
                  )}
                  [RESULT] {JSON.stringify(event.data, null, 2)}
                </div>
              )
            }
            // done 事件 / done events
            if (event.type === 'done') {
              return (
                <div
                  key={idx}
                  style={{
                    color: event.success ? '#52c41a' : '#ff4d6d',
                    whiteSpace: 'pre-wrap',
                    wordBreak: 'break-all',
                    borderTop: '1px dashed #444',
                    paddingTop: 4,
                    marginTop: 4,
                  }}
                >
                  {event.timestamp && (
                    <span style={{ color: '#666' }}>
                      [{event.timestamp.slice(11, 19)}]{' '}
                    </span>
                  )}
                  {event.success ? '[DONE] ✅' : '[DONE] ❌'}
                  {event.error ? ` ${event.error}` : ''}
                </div>
              )
            }
            // log 事件 / log events
            const level = event.level || 'info'
            return (
              <div
                key={idx}
                style={{
                  color: LEVEL_COLORS[level] || '#e0e0e0',
                  whiteSpace: 'pre-wrap',
                  wordBreak: 'break-all',
                }}
              >
                {event.timestamp && (
                  <span style={{ color: '#666' }}>
                    [{event.timestamp.slice(11, 19)}]{' '}
                  </span>
                )}
                {LEVEL_PREFIX[level]}
                {event.message}
              </div>
            )
          })
        )}
      </div>
    </div>
  )
}

export default LlmLogShell
