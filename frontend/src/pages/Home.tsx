/**
 * Home.tsx - 创作主界面 / Creation Main Page
 *
 * 中文：用户输入需求 → 选模板 → 选输出模式 → 高级选项 → 生成。
 *      提交后创建项目、提交渲染、订阅 SSE 显示进度，完成后展示视频预览与游戏试玩。
 * English: User enters prompt → pick template → pick output modes → advanced options → generate.
 *          On submit: create project, submit render, subscribe SSE for progress, show video & game on done.
 */

import React, { useEffect, useState, useCallback } from 'react'
import {
  Card,
  Input,
  Button,
  Row,
  Col,
  Checkbox,
  Collapse,
  Select,
  Typography,
  Space,
  message,
  Divider,
  Statistic,
  Empty,
  Spin,
  Alert,
} from 'antd'
import { ThunderboltOutlined, ReloadOutlined, SettingOutlined } from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useSearchParams, useNavigate } from 'react-router-dom'
import { api } from '../services/api'
import { useAppStore } from '../store/useAppStore'
import { useRenderStore } from '../store/useRenderStore'
import {
  type Template,
  type CreateProjectRequest,
  type CreateRenderRequest,
  type CreateRenderResponse,
  type RenderResult,
  type TemplateListResponse,
} from '../services/types'
import TemplateCard from '../components/TemplateCard'
import RenderProgress from '../components/RenderProgress'
import VideoPreview from '../components/VideoPreview'
import GamePlayer from '../components/GamePlayer'

const { TextArea } = Input
const { Title, Text } = Typography

/** 生成状态 / Generation status */
type GenStatus = 'idle' | 'generating' | 'done' | 'failed'

/**
 * Home - 创作主界面 / Creation main page
 *
 * 中文：整合需求输入、模板选择、输出配置、进度展示与结果预览。
 * English: Integrates prompt input, template selection, output config, progress & result preview.
 */
const Home: React.FC = () => {
  const { t } = useTranslation(['home', 'common', 'errors'])
  const [searchParams] = useSearchParams()
  const navigate = useNavigate()
  const { settings } = useAppStore()
  const {
    renderId,
    isDone,
    isFailed,
    startSubscription,
    stopSubscription,
    reset,
    setCost,
  } = useRenderStore()

  // ===== 表单状态 / Form state =====
  const [prompt, setPrompt] = useState('')
  const [templates, setTemplates] = useState<Template[]>([])
  const [selectedTemplate, setSelectedTemplate] = useState<Template | null>(null)
  const [outputModes, setOutputModes] = useState<string[]>(['video', 'game'])
  const [resolution, setResolution] = useState('1080p')
  const [fps, setFps] = useState(30)
  const [templatesLoading, setTemplatesLoading] = useState(false)
  const [genStatus, setGenStatus] = useState<GenStatus>('idle')
  const [submitting, setSubmitting] = useState(false)
  const [renderResult, setRenderResult] = useState<RenderResult | null>(null)
  const [elapsed, setElapsed] = useState(0)

  // ===== 加载模板列表 / Load template list =====
  const loadTemplates = useCallback(async () => {
    setTemplatesLoading(true)
    try {
      const res = await api.get<TemplateListResponse>('/templates')
      setTemplates(res.items)
    } catch (err) {
      console.error('加载模板失败 / Load templates failed:', err)
    } finally {
      setTemplatesLoading(false)
    }
  }, [])

  useEffect(() => {
    loadTemplates()
  }, [loadTemplates])

  // ===== 处理 URL 预填（从项目页"重新生成"跳转）/ Handle URL prefill (from projects "regenerate") =====
  useEffect(() => {
    const prefillPrompt = searchParams.get('prompt')
    const prefillTemplate = searchParams.get('template')
    if (prefillPrompt) setPrompt(prefillPrompt)
    if (prefillTemplate) {
      // 模板 ID 匹配 / Match template by ID
      const tpl = templates.find((tp) => tp.id === prefillTemplate)
      if (tpl) setSelectedTemplate(tpl)
    }
  }, [searchParams, templates])

  // ===== 计时器（生成耗时）/ Timer (generation elapsed) =====
  useEffect(() => {
    let timer: ReturnType<typeof setInterval> | null = null
    if (genStatus === 'generating') {
      setElapsed(0)
      timer = setInterval(() => setElapsed((e) => e + 1), 1000)
    }
    return () => {
      if (timer) clearInterval(timer)
    }
  }, [genStatus])

  // ===== 完成后拉取结果 / Fetch result on done =====
  useEffect(() => {
    if (isDone && renderId) {
      fetchResult(renderId)
      setGenStatus('done')
    } else if (isFailed) {
      setGenStatus('failed')
    }
  }, [isDone, isFailed, renderId])

  /** 拉取渲染结果 / Fetch render result */
  const fetchResult = async (rid: string) => {
    try {
      const result = await api.get<RenderResult>(`/renders/${rid}/result`)
      setRenderResult(result)
      // 更新成本 / Update cost
      setCost(result.cost_cny, result.token_input, result.token_output)
    } catch (err) {
      console.error('拉取结果失败 / Fetch result failed:', err)
    }
  }

  // ===== 提交生成 / Submit generation =====
  const handleGenerate = async () => {
    // 校验 prompt / Validate prompt
    if (!prompt.trim()) {
      message.warning(t('home:promptRequired'))
      return
    }

    setSubmitting(true)
    setGenStatus('generating')
    setRenderResult(null)
    reset()

    try {
      // 1. 创建项目 / Create project
      const projectReq: CreateProjectRequest = {
        name: prompt.slice(0, 30) + (prompt.length > 30 ? '...' : ''),
        prompt: prompt.trim(),
        template_id: selectedTemplate?.id || null,
      }
      const project = await api.post<{ id: string }>('/projects', projectReq)

      // 2. 提交渲染任务 / Submit render task
      const renderReq: CreateRenderRequest = {
        project_id: project.id,
        prompt: prompt.trim(),
        template_id: selectedTemplate?.id || null,
        output_modes: outputModes,
        resolution,
        fps,
        lang: settings?.i18n.language || 'zh',
      }
      const renderRes = await api.post<CreateRenderResponse>('/renders', renderReq)

      // 3. 订阅 SSE 进度 / Subscribe SSE progress
      startSubscription(renderRes.render_id)
      message.success(t('home:startGenerate'))
    } catch (err) {
      console.error('提交生成失败 / Submit failed:', err)
      message.error(t('errors:submitFailed'))
      setGenStatus('failed')
    } finally {
      setSubmitting(false)
    }
  }

  /** 重新生成 / Retry generation */
  const handleRetry = () => {
    stopSubscription()
    reset()
    setRenderResult(null)
    setGenStatus('idle')
  }

  // ===== 渲染区域 / Render sections =====
  /** 是否显示结果区 / Whether to show result section */
  const showResult = genStatus === 'generating' || genStatus === 'done' || genStatus === 'failed'

  // ===== 配置完整性检测（非阻塞提示）/ Config completeness check (non-blocking) =====
  // 中文：检测当前活跃 LLM Provider 的 API Key 与 Godot 路径是否已配置。
  //      API 返回的 api_key 若已配置则为脱敏非空字符串，未配置则为空字符串。
  // English: Detect whether the active LLM provider's API key and Godot path are configured.
  //          A configured api_key is a masked non-empty string; unconfigured is empty string.
  const activeProvider = settings?.llm?.provider
  const hasApiKey = !!(
    activeProvider &&
    settings?.llm?.providers?.[activeProvider]?.api_key
  )
  const hasGodot = !!settings?.paths?.godot_bin
  /** 未配置提示文案 / Missing-config warning message */
  const configWarningKey: string = !hasApiKey && !hasGodot
    ? 'home:configWarning.both'
    : !hasApiKey
      ? 'home:configWarning.apiKey'
      : !hasGodot
        ? 'home:configWarning.godot'
        : ''
  const showConfigWarning = !!configWarningKey && genStatus === 'idle'

  return (
    <div style={{ maxWidth: 960, margin: '0 auto' }}>
      {/* 标题区 / Title section */}
      <div style={{ marginBottom: 24, textAlign: 'center' }}>
        <Title level={3}>{t('home:title')}</Title>
        <Text type="secondary">{t('home:subtitle')}</Text>
      </div>

      {/* 未配置提示（非阻塞，可一键跳转设置）/ Missing-config alert (non-blocking, one-click to Settings) */}
      {showConfigWarning && (
        <Alert
          type="warning"
          showIcon
          style={{ marginBottom: 16, textAlign: 'left' }}
          message={t(configWarningKey)}
          action={
            <Button
              size="small"
              type="primary"
              icon={<SettingOutlined />}
              onClick={() => navigate('/settings')}
            >
              {t('home:configWarning.goSettings')}
            </Button>
          }
        />
      )}

      {/* 需求输入 / Prompt input */}
      <Card style={{ marginBottom: 16 }}>
        <TextArea
          value={prompt}
          onChange={(e) => setPrompt(e.target.value)}
          placeholder={t('home:placeholder')}
          autoSize={{ minRows: 3, maxRows: 6 }}
          disabled={genStatus === 'generating'}
        />
      </Card>

      {/* 模板选择 / Template selection */}
      <Card title={t('home:template')} style={{ marginBottom: 16 }}>
        <Spin spinning={templatesLoading}>
          {templates.length === 0 && !templatesLoading ? (
            <Empty />
          ) : (
            <Row gutter={[12, 12]}>
              {templates.map((tpl) => (
                <Col key={tpl.id} xs={12} sm={8} md={6}>
                  <TemplateCard
                    template={tpl}
                    selected={selectedTemplate?.id === tpl.id}
                    onSelect={setSelectedTemplate}
                  />
                </Col>
              ))}
            </Row>
          )}
        </Spin>
        {/* 取消选择按钮 / Deselect button */}
        {selectedTemplate && (
          <Button
            type="link"
            size="small"
            onClick={() => setSelectedTemplate(null)}
            style={{ marginTop: 8, padding: 0 }}
          >
            {t('home:templateOptional')}
          </Button>
        )}
      </Card>

      {/* 输出模式 + 高级选项 / Output modes + advanced options */}
      <Card style={{ marginBottom: 16 }}>
        {/* 输出模式 / Output modes */}
        <div style={{ marginBottom: 16 }}>
          <Text strong style={{ display: 'block', marginBottom: 8 }}>
            {t('home:outputMode.label')}
          </Text>
          <Checkbox.Group
            value={outputModes}
            onChange={(values) => setOutputModes(values as string[])}
            disabled={genStatus === 'generating'}
          >
            <Checkbox value="video">{t('home:outputMode.video')}</Checkbox>
            <Checkbox value="game">{t('home:outputMode.game')}</Checkbox>
          </Checkbox.Group>
        </div>

        <Divider style={{ margin: '12px 0' }} />

        {/* 高级选项折叠面板 / Advanced options collapse */}
        <Collapse
          ghost
          items={[
            {
              key: 'advanced',
              label: t('home:advanced.label'),
              children: (
                <Row gutter={16}>
                  <Col span={12}>
                    <Text style={{ display: 'block', marginBottom: 4 }}>
                      {t('home:advanced.resolution')}
                    </Text>
                    <Select
                      value={resolution}
                      onChange={setResolution}
                      style={{ width: '100%' }}
                      disabled={genStatus === 'generating'}
                      options={[
                        { value: '720p', label: '720p' },
                        { value: '1080p', label: '1080p' },
                        { value: '4k', label: '4K' },
                      ]}
                    />
                  </Col>
                  <Col span={12}>
                    <Text style={{ display: 'block', marginBottom: 4 }}>
                      {t('home:advanced.fps')}
                    </Text>
                    <Select
                      value={fps}
                      onChange={setFps}
                      style={{ width: '100%' }}
                      disabled={genStatus === 'generating'}
                      options={[
                        { value: 24, label: '24 fps' },
                        { value: 30, label: '30 fps' },
                        { value: 60, label: '60 fps' },
                      ]}
                    />
                  </Col>
                </Row>
              ),
            },
          ]}
        />
      </Card>

      {/* 生成按钮 / Generate button */}
      <div style={{ textAlign: 'center', marginBottom: 16 }}>
        {genStatus === 'idle' && (
          <Button
            type="primary"
            size="large"
            icon={<ThunderboltOutlined />}
            onClick={handleGenerate}
            loading={submitting}
          >
            {t('home:startGenerate')}
          </Button>
        )}
        {genStatus === 'generating' && (
          <Space>
            <Spin />
            <Text type="secondary">{t('home:generatingTip')}</Text>
          </Space>
        )}
        {(genStatus === 'done' || genStatus === 'failed') && (
          <Space>
            <Button icon={<ReloadOutlined />} onClick={handleRetry}>
              {genStatus === 'failed' ? t('common:button.retry') : t('home:newCreation')}
            </Button>
          </Space>
        )}
      </div>

      {/* 进度与结果区 / Progress & result section */}
      {showResult && (
        <div>
          {/* 耗时统计 / Elapsed stats */}
          {genStatus === 'generating' && (
            <Card style={{ marginBottom: 16 }}>
              <Statistic title={t('home:elapsed')} value={elapsed} suffix="s" />
            </Card>
          )}

          {/* 渲染进度 / Render progress */}
          <div style={{ marginBottom: 16 }}>
            <RenderProgress />
          </div>

          {/* 完成后结果 / Result on done */}
          {genStatus === 'done' && renderResult && (
            <Row gutter={16}>
              {outputModes.includes('video') && renderResult.video_path && (
                <Col span={24} style={{ marginBottom: 16 }}>
                  <VideoPreview videoPath={renderResult.video_path} renderId={renderId || ''} />
                </Col>
              )}
              {outputModes.includes('game') && renderResult.game_path && (
                <Col span={24} style={{ marginBottom: 16 }}>
                  <GamePlayer renderId={renderId} gamePath={renderResult.game_path} />
                </Col>
              )}
            </Row>
          )}
        </div>
      )}
    </div>
  )
}

export default Home
