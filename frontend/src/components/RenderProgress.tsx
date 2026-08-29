/**
 * RenderProgress.tsx - 渲染进度组件 / Render Progress Component
 *
 * 中文：用 Steps 显示当前阶段，Progress 显示进度条，日志区流式显示 AI 思考过程。
 * English: Uses Steps for current stage, Progress for progress bar, log area for streaming AI thoughts.
 */

import React, { useEffect, useRef } from 'react'
import { Steps, Progress, Typography, Card, Tag, Space, theme } from 'antd'
import {
  ReadOutlined,
  PictureOutlined,
  RobotOutlined,
  BugOutlined,
  VideoCameraOutlined,
  ToolOutlined,
  CheckCircleOutlined,
  CloseCircleOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useRenderStore } from '../store/useRenderStore'
import type { ProgressStage } from '../services/types'

const { Text, Paragraph } = Typography

/** 全部阶段顺序（用于 Steps）/ Full stage order (for Steps)
 *
 * 中文：含故事分析与素材生成前置阶段（Stage 0/0.5）。
 * English: Includes story analysis and asset generation pre-stages (Stage 0/0.5).
 */
const FULL_STAGE_ORDER: ProgressStage[] = ['story', 'asset_gen', 'agent', 'test', 'render', 'postprocess', 'done']

/** 使用预生成代码时的阶段顺序（跳过 story/asset_gen）/ Stage order when using pre-generated code */
const SHORT_STAGE_ORDER: ProgressStage[] = ['agent', 'test', 'render', 'postprocess', 'done']

interface RenderProgressProps {
  /** 是否使用预生成代码（隐藏 story/asset_gen 阶段）/ Whether using pre-generated code (hides story/asset_gen stages) */
  useGeneratedCode?: boolean
}

/**
 * RenderProgress - 渲染进度组件 / Render progress component
 *
 * 中文：根据 useRenderStore 状态渲染 Steps、进度条与日志流。
 *      useGeneratedCode=true 时隐藏 story/asset_gen 前置阶段（已在前面页面完成）。
 * English: Renders Steps, progress bar and log stream based on useRenderStore state.
 *          When useGeneratedCode=true, hides story/asset_gen pre-stages (already done in prior pages).
 */
const RenderProgress: React.FC<RenderProgressProps> = ({ useGeneratedCode = false }) => {
  const { t } = useTranslation(['home', 'common'])
  const { stage, progress, events, isFailed, attempts } = useRenderStore()
  const logRef = useRef<HTMLDivElement>(null)
  // 主题 token / Theme token（适配亮暗模式）
  const { token } = theme.useToken()

  // 根据是否使用预生成代码选择阶段列表 / Select stage list based on pre-generated code
  const stageOrder = useGeneratedCode ? SHORT_STAGE_ORDER : FULL_STAGE_ORDER

  // 自动滚动日志到底部 / Auto-scroll log to bottom
  useEffect(() => {
    if (logRef.current) {
      logRef.current.scrollTop = logRef.current.scrollHeight
    }
  }, [events])

  // 计算当前 Steps 项 / Compute current Steps item
  const currentStep = stage ? stageOrder.indexOf(stage) : -1
  const failedStep = isFailed ? (stage ? stageOrder.indexOf(stage) : 0) : -1

  /** Steps 项配置 / Steps items config */
  const stepsItems = stageOrder.map((s, idx) => ({
    title: t(`common:status.${s}`),
    icon:
      s === 'story' ? (
        <ReadOutlined />
      ) : s === 'asset_gen' ? (
        <PictureOutlined />
      ) : s === 'agent' ? (
        <RobotOutlined />
      ) : s === 'test' ? (
        <BugOutlined />
      ) : s === 'render' ? (
        <VideoCameraOutlined />
      ) : s === 'postprocess' ? (
        <ToolOutlined />
      ) : (
        <CheckCircleOutlined />
      ),
    status:
      isFailed && idx === failedStep
        ? ('error' as const)
        : idx < currentStep
          ? ('finish' as const)
          : idx === currentStep
            ? ('process' as const)
            : ('wait' as const),
  }))

  return (
    <Card>
      {/* 阶段步骤 / Stage steps */}
      <Steps
        current={currentStep}
        size="small"
        items={stepsItems}
        style={{ marginBottom: 16 }}
      />

      {/* 进度条 / Progress bar */}
      <Progress
        percent={Math.round(progress * 100)}
        status={isFailed ? 'exception' : isDone(progress) ? 'success' : 'active'}
        strokeColor={{ from: token.colorPrimary, to: token.colorSuccess }}
      />

      {/* 修复轮次 / Repair attempts */}
      {attempts > 0 && (
        <Space style={{ marginTop: 8 }}>
          <Tag color="orange">
            {t('home:attempts')}: {attempts}
          </Tag>
        </Space>
      )}

      {/* AI 思考过程日志 / AI thinking process log */}
      <div style={{ marginTop: 16 }}>
        <Text strong>{t('home:thinking')}</Text>
        <div
          ref={logRef}
          style={{
            marginTop: 8,
            maxHeight: 240,
            overflowY: 'auto',
            background: token.colorFillQuaternary,
            borderRadius: 6,
            padding: 12,
            fontFamily: 'monospace',
            fontSize: 12,
            lineHeight: 1.6,
          }}
        >
          {events.length === 0 ? (
            <Text type="secondary">...</Text>
          ) : (
            events.map((evt, idx) => (
              <div key={idx} style={{ marginBottom: 4 }}>
                <Tag
                  color={evt.stage === 'failed' ? 'red' : evt.stage === 'done' ? 'green' : 'blue'}
                  style={{ fontSize: 11 }}
                >
                  {t(`common:status.${evt.stage}`)}
                </Tag>
                <span style={{ color: token.colorText }}>{evt.message}</span>
                {evt.detail && (
                  <Paragraph
                    type="secondary"
                    style={{ fontSize: 11, margin: '2px 0 0 0', whiteSpace: 'pre-wrap' }}
                  >
                    {evt.detail}
                  </Paragraph>
                )}
              </div>
            ))
          )}
          {/* 失败标记 / Failed marker */}
          {isFailed && (
            <div style={{ marginTop: 8 }}>
              <CloseCircleOutlined style={{ color: token.colorError, marginRight: 4 }} />
              <Text type="danger">{t('home:renderFailed')}</Text>
            </div>
          )}
        </div>
      </div>
    </Card>
  )

  /** 判断是否完成（progress=1）/ Check if done (progress=1) */
  function isDone(p: number): boolean {
    return p >= 1.0
  }
}

export default RenderProgress
