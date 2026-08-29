/**
 * CreationsPanel.tsx - Studio 创作面板 / Studio Creations Panel
 *
 * 中文：创作（渲染任务）列表 + 新建创作 + SSE 进度 + 结果预览。
 *      复用 useStudioStore（项目/草稿/创作列表）、useRenderStore（SSE 进度）、
 *      useAppStore（语言）。渲染提交流程携带 Studio 工作台新字段
 *      （story/dimension/llm_roles/skill_config/use_generated_code）。
 *      支持使用预生成代码（跳过 Stage 0+1），展示 LLM 信息。
 * English: Creations (render tasks) list + new creation + SSE progress + result preview.
 *          Reuses useStudioStore (project/drafts/renders), useRenderStore (SSE progress),
 *          useAppStore (language). Render submission carries Studio workspace new fields
 *          (story/dimension/llm_roles/skill_config/use_generated_code).
 *          Supports using pre-generated code (skipping Stage 0+1), shows LLM info.
 */

import React, { useEffect, useState, useRef } from 'react'
import {
  Card,
  Button,
  Table,
  Tag,
  Space,
  Modal,
  Select,
  Checkbox,
  Typography,
  Empty,
  Alert,
  Descriptions,
  Input,
  InputNumber,
  Switch,
  Row,
  Col,
  Form,
  Divider,
  ColorPicker,
  message,
  theme,
} from 'antd'
import {
  PlusOutlined,
  ReloadOutlined,
  PlayCircleOutlined,
  PauseCircleOutlined,
  EyeOutlined,
  VideoCameraOutlined,
  SoundOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useStudioStore } from '../../store/useStudioStore'
import { useRenderStore } from '../../store/useRenderStore'
import { useAppStore } from '../../store/useAppStore'
import { api } from '../../services/api'
import type {
  Render,
  RenderResult,
  RenderStatus,
  CreateRenderRequest,
  CreateRenderResponse,
  ProgressEvent,
  RenderOptions,
  BgmTrack,
} from '../../services/types'
import { listBgm, getBgmFileUrl } from '../../services/api'
import RenderProgress from '../../components/RenderProgress'
import VideoPreview from '../../components/VideoPreview'
import DistributionPanel from '../../components/DistributionPanel'
import GamePlayer from '../../components/GamePlayer'

const { Text, Title } = Typography

/** 渲染状态 → Tag 颜色 / Render status → tag color */
const STATUS_TAG_COLORS: Record<RenderStatus, string> = {
  queued: 'default',
  agent: 'processing',
  testing: 'processing',
  rendering: 'processing',
  postprocess: 'processing',
  done: 'success',
  failed: 'error',
}

/**
 * CreationsPanel - Studio 创作面板 / Studio creations panel
 *
 * 中文：展示当前项目的创作列表，支持新建创作（含预生成代码选项）、SSE 实时进度、结果预览。
 * English: Shows creations of the current project; supports new creation (with pre-generated code option),
 *          real-time SSE progress, and result preview.
 */
const CreationsPanel: React.FC = () => {
  const { t } = useTranslation(['studio', 'common', 'errors'])
  const { token } = theme.useToken()
  const {
    currentProject,
    renders,
    rendersLoading,
    fetchRenders,
    storyDraft,
    dimensionDraft,
    llmRolesDraft,
    skillConfigDraft,  // 项目级技能启用/禁用 / Project-level skill enable/disable
    globalMapping,
    availableProviders,
  } = useStudioStore()
  const { renderId, isDone, isFailed, events, startSubscription, reset, setCost } = useRenderStore()
  const { settings } = useAppStore()

  // 新建创作 Modal 状态 / New creation modal state
  const [modalOpen, setModalOpen] = useState(false)
  const [resolution, setResolution] = useState('1080p')
  const [fps, setFps] = useState(30)
  const [outputModes, setOutputModes] = useState<string[]>(['video', 'game'])
  const [submitting, setSubmitting] = useState(false)

  // 渲染选项状态（参考 MoneyPrinterTurbo）/ Render options state (inspired by MoneyPrinterTurbo)
  // TTS 配音 / TTS dubbing
  const [ttsEngine, setTtsEngine] = useState<string>('')           // 空=跟随系统配置 / Empty = follow system config
  const [ttsVoice, setTtsVoice] = useState<string>('')
  const [ttsRate, setTtsRate] = useState<string>('')               // 如 "+0%" / e.g. "+0%"
  const [ttsVolume, setTtsVolume] = useState<string>('')
  const [ttsPitch, setTtsPitch] = useState<string>('')
  // 字幕 / Subtitle
  const [subtitleEnabled, setSubtitleEnabled] = useState<boolean>(true)
  const [subtitleFont, setSubtitleFont] = useState<string>('Arial')
  const [subtitleFontSize, setSubtitleFontSize] = useState<number>(24)
  const [subtitleColor, setSubtitleColor] = useState<string>('#FFFFFF')
  const [subtitleOutlineColor, setSubtitleOutlineColor] = useState<string>('#000000')
  const [subtitlePosition, setSubtitlePosition] = useState<string>('bottom')
  const [subtitleMaxChars, setSubtitleMaxChars] = useState<number>(20)
  // BGM 背景音乐 / Background music
  const [bgmId, setBgmId] = useState<string>('')              // 选中的 BGM ID / Selected BGM ID
  const [bgmVolume, setBgmVolume] = useState<number>(0.3)
  const [bgmList, setBgmList] = useState<BgmTrack[]>([])      // BGM 列表 / BGM list
  const [bgmPlaying, setBgmPlaying] = useState<string | null>(null)  // 正在播放的 BGM ID / Playing BGM ID
  const bgmAudioRef = useRef<HTMLAudioElement | null>(null)
  // 视频编码 / Video encoding
  const [videoCrf, setVideoCrf] = useState<number>(23)
  const [videoPreset, setVideoPreset] = useState<string>('medium')

  // 选中查看的创作 / Selected creation to view
  const [selectedRenderId, setSelectedRenderId] = useState<string | null>(null)
  const [renderResult, setRenderResult] = useState<RenderResult | null>(null)

  // 解析 engine_code 角色的 LLM 信息 / Resolve LLM info for engine_code role
  const engineCodeProvider = llmRolesDraft['engine_code'] || globalMapping['engine_code'] || ''
  const providerInfo = availableProviders.find((p) => p.name === engineCodeProvider)
  // 是否有预生成代码 / Whether pre-generated code exists
  const hasGeneratedCode = !!currentProject?.generated_code

  /** 拉取渲染结果 / Fetch render result */
  const fetchResult = async (rid: string) => {
    try {
      const result = await api.get<RenderResult>(`/renders/${rid}/result`)
      setRenderResult(result)
      setCost(result.cost_cny, result.token_input, result.token_output)
      // 刷新创作列表状态 / Refresh creations list status
      await fetchRenders()
    } catch (err) {
      console.error('拉取渲染结果失败 / Fetch render result failed:', err)
    }
  }

  // 项目变化时拉取创作列表 / Fetch renders when project changes
  useEffect(() => {
    if (currentProject) {
      fetchRenders()
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [currentProject?.id])

  // 打开新建创作弹窗时加载 BGM 列表 / Load BGM list when modal opens
  useEffect(() => {
    if (modalOpen && bgmList.length === 0) {
      listBgm().then((resp) => setBgmList(resp.items)).catch(() => {})
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [modalOpen])

  // SSE 完成后拉取结果 / Fetch result on SSE done
  useEffect(() => {
    if (isDone && renderId && renderId === selectedRenderId) {
      fetchResult(renderId)
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [isDone, renderId, selectedRenderId])

  /** 提交新建创作 / Submit new creation */
  const handleSubmit = async () => {
    if (!currentProject) return
    if (outputModes.length === 0) {
      message.warning(t('studio:creations.newCreationModal.outputModes'))
      return
    }
    // 统一使用预生成代码；若无代码则提示用户先去生成 / Always use pre-generated code; prompt if none
    if (!hasGeneratedCode) {
      message.warning(t('studio:creations.noGeneratedCode'))
      return
    }
    setSubmitting(true)
    try {
      // 构造渲染选项（仅包含用户实际配置的字段）/ Build render options (only non-default fields)
      const renderOptions: RenderOptions = {}
      // TTS 配音（仅当用户指定了引擎或语音时传递）/ TTS (only when user specified engine or voice)
      if (ttsEngine || ttsVoice || ttsRate || ttsVolume || ttsPitch) {
        renderOptions.tts = {}
        if (ttsEngine) renderOptions.tts.engine = ttsEngine
        if (ttsVoice) renderOptions.tts.voice = ttsVoice
        if (ttsRate) renderOptions.tts.rate = ttsRate
        if (ttsVolume) renderOptions.tts.volume = ttsVolume
        if (ttsPitch) renderOptions.tts.pitch = ttsPitch
      }
      // 字幕 / Subtitle
      renderOptions.subtitle = {
        enabled: subtitleEnabled,
        font: subtitleFont,
        font_size: subtitleFontSize,
        color: subtitleColor,
        outline_color: subtitleOutlineColor,
        position: subtitlePosition,
        max_chars: subtitleMaxChars,
      }
      // BGM（仅当用户选择了 BGM 时传递）/ BGM (only when user selected a BGM)
      if (bgmId) {
        renderOptions.bgm = {
          bgm_id: bgmId,
          volume: bgmVolume,
        }
      }
      // 视频编码 / Video encoding
      renderOptions.video = {
        crf: videoCrf,
        preset: videoPreset,
      }

      // 构造渲染请求（携带 Studio 工作台字段）/ Build render request (with Studio fields)
      const renderReq: CreateRenderRequest = {
        project_id: currentProject.id,
        prompt: currentProject.prompt,
        template_id: null,
        output_modes: outputModes,
        resolution,
        fps,
        lang: settings?.i18n.language || 'zh',
        dry_run: false,  // 统一不使用 dry_run / Never dry run
        story: storyDraft,
        dimension: dimensionDraft,
        llm_roles: llmRolesDraft,
        skill_config: skillConfigDraft,  // 项目级技能配置 / Project-level skill config
        use_generated_code: true,  // 统一使用预生成代码 / Always use pre-generated code
        render_options: renderOptions,  // 渲染选项（TTS/字幕/BGM/编码）/ Render options
      }
      const renderRes = await api.post<CreateRenderResponse>('/renders', renderReq)

      // 订阅 SSE 进度 / Subscribe SSE progress
      reset()
      startSubscription(renderRes.render_id)
      setSelectedRenderId(renderRes.render_id)
      setRenderResult(null)
      await fetchRenders()

      message.success(t('studio:creations.submitted'))
      setModalOpen(false)
    } catch (err) {
      console.error('提交渲染失败 / Submit render failed:', err)
      message.error(t('errors:submitFailed'))
    } finally {
      setSubmitting(false)
    }
  }

  /** 查看进度（订阅 SSE）/ View progress (subscribe SSE) */
  const handleViewProgress = (render: Render) => {
    reset()
    startSubscription(render.id)
    setSelectedRenderId(render.id)
    setRenderResult(null)
  }

  /** 查看结果（已完成，直接拉取）/ View result (already done, fetch directly) */
  const handleViewResult = (render: Render) => {
    setSelectedRenderId(render.id)
    setRenderResult(null)
    fetchResult(render.id)
  }

  /** 格式化时间 / Format datetime */
  const formatTime = (iso: string) => {
    try {
      return new Date(iso).toLocaleString()
    } catch {
      return iso
    }
  }

  /** 创作列表表格列 / Creations table columns */
  const columns = [
    {
      title: 'ID',
      dataIndex: 'id',
      key: 'id',
      width: 120,
      ellipsis: true,
      render: (id: string) => <Text code>{id.slice(0, 8)}</Text>,
    },
    {
      title: t('studio:creations.status'),
      dataIndex: 'status',
      key: 'status',
      width: 110,
      render: (status: RenderStatus) => (
        <Tag color={STATUS_TAG_COLORS[status] || 'default'}>{status}</Tag>
      ),
    },
    {
      title: t('studio:creations.progress'),
      dataIndex: 'progress',
      key: 'progress',
      width: 90,
      render: (progress: number) => `${Math.round((progress || 0) * 100)}%`,
    },
    {
      title: t('studio:creations.createdAt'),
      dataIndex: 'created_at',
      key: 'created_at',
      render: (iso: string) => <Text type="secondary">{formatTime(iso)}</Text>,
    },
    {
      title: t('common:button.actions'),
      key: 'actions',
      width: 200,
      render: (_: unknown, record: Render) => (
        <Space size="small">
          <Button
            size="small"
            icon={<PlayCircleOutlined />}
            onClick={() => handleViewProgress(record)}
          >
            {t('studio:creations.viewProgress')}
          </Button>
          {record.status === 'done' && (
            <Button
              size="small"
              type="link"
              icon={<EyeOutlined />}
              onClick={() => handleViewResult(record)}
            >
              {t('studio:creations.viewResult')}
            </Button>
          )}
        </Space>
      ),
    },
  ]

  return (
    <div>
      {/* 操作栏 / Action bar */}
      <Space style={{ marginBottom: 12 }} wrap>
        <Button
          type="primary"
          icon={<PlusOutlined />}
          onClick={() => setModalOpen(true)}
          disabled={!currentProject}
        >
          {t('studio:creations.newCreation')}
        </Button>
        <Button
          icon={<ReloadOutlined />}
          onClick={() => fetchRenders()}
          loading={rendersLoading}
        >
          {t('common:button.refresh')}
        </Button>
      </Space>

      {/* 进度与结果区（提到创作列表前面）/ Progress & result section (moved above list) */}
      {selectedRenderId ? (
        <Card
          size="small"
          style={{ marginBottom: 16, borderRadius: 8 }}
          title={
            <Space>
              <VideoCameraOutlined />
              <Text strong>
                {t('studio:creations.viewProgress')}: {selectedRenderId.slice(0, 8)}
              </Text>
            </Space>
          }
        >
          {/* 失败提示 / Failure alert */}
          {isFailed && (
            <Alert
              type="error"
              showIcon
              message={t('errors:submitFailed')}
              style={{ marginBottom: 16 }}
            />
          )}

          {/* 渲染进度（使用预生成代码，隐藏 story/asset_gen 阶段）/ Render progress (using pre-generated code, hides story/asset_gen) */}
          <div style={{ marginBottom: 16 }}>
            <RenderProgress useGeneratedCode={true} />
          </div>

          {/* 渲染日志终端 / Render log shell */}
          {events.length > 0 && (
            <RenderLogShell events={events} />
          )}

          {/* 结果预览 / Result preview */}
          {renderResult ? (
            <div>
              <Title level={5}>{t('studio:creations.result')}</Title>
              <Space direction="vertical" style={{ width: '100%' }} size={16}>
                {renderResult.video_path && (
                  <VideoPreview videoPath={renderResult.video_path} renderId={renderId || ''} />
                )}
                {renderResult.game_path && (
                  <GamePlayer renderId={renderId} gamePath={renderResult.game_path} />
                )}
                {/* 中文：渲染完成后展示分发中心 / Show distribution center after render */}
                {renderResult.video_path && renderId && (
                  <DistributionPanel renderId={renderId} />
                )}
                {!renderResult.video_path && !renderResult.game_path && (
                  <Empty description={t('studio:creations.noResult')} />
                )}
              </Space>
            </div>
          ) : (
            !isFailed && (
              <Empty description={t('studio:creations.noResult')} />
            )
          )}
        </Card>
      ) : (
        <Card size="small" style={{ marginBottom: 16, borderRadius: 8 }}>
          <Empty description={t('studio:creations.selectHint')} />
        </Card>
      )}

      {/* 创作列表 / Creations list */}
      <Card size="small" style={{ borderRadius: 8 }}>
        <Table
          size="small"
          columns={columns}
          dataSource={renders}
          rowKey="id"
          loading={rendersLoading}
          pagination={{ pageSize: 10, showSizeChanger: true, size: 'small' }}
          locale={{ emptyText: t('studio:creations.empty') }}
        />
      </Card>

      {/* 新建创作 Modal / New creation modal */}
      <Modal
        title={t('studio:creations.newCreationModal.title')}
        open={modalOpen}
        onOk={handleSubmit}
        onCancel={() => setModalOpen(false)}
        confirmLoading={submitting}
        okText={t('studio:creations.newCreationModal.submit')}
        cancelText={t('common:button.cancel')}
        width={720}
      >
        <Space direction="vertical" style={{ width: '100%' }} size={16}>
          {/* 分辨率 + 帧率 / Resolution + FPS */}
          <Space style={{ width: '100%' }} size={24}>
            <div>
              <Text style={{ display: 'block', marginBottom: 4 }}>
                {t('studio:creations.newCreationModal.resolution')}
              </Text>
              <Select
                value={resolution}
                onChange={setResolution}
                style={{ width: 140 }}
                options={[
                  { value: '720p', label: '720p' },
                  { value: '1080p', label: '1080p' },
                  { value: '4k', label: '4K' },
                ]}
              />
            </div>
            <div>
              <Text style={{ display: 'block', marginBottom: 4 }}>
                {t('studio:creations.newCreationModal.fps')}
              </Text>
              <Select
                value={fps}
                onChange={setFps}
                style={{ width: 140 }}
                options={[
                  { value: 24, label: '24 fps' },
                  { value: 30, label: '30 fps' },
                  { value: 60, label: '60 fps' },
                ]}
              />
            </div>
          </Space>

          {/* 输出模式 / Output modes */}
          <div>
            <Text style={{ display: 'block', marginBottom: 4 }}>
              {t('studio:creations.newCreationModal.outputModes')}
            </Text>
            <Checkbox.Group
              value={outputModes}
              onChange={(values) => setOutputModes(values as string[])}
              options={[
                { value: 'video', label: t('studio:creations.newCreationModal.modeVideo') },
                { value: 'game', label: t('studio:creations.newCreationModal.modeGame') },
              ]}
            />
          </div>

          {/* 使用预生成代码提示 / Pre-generated code info */}
          <Alert
            type={hasGeneratedCode ? 'info' : 'warning'}
            showIcon
            message={hasGeneratedCode
              ? t('studio:creations.useGeneratedCodeHint')
              : t('studio:creations.noGeneratedCode')}
          />

          {/* LLM 信息 / LLM info */}
          <Descriptions size="small" column={2} bordered>
            <Descriptions.Item label={t('studio:llmLog.provider')}>
              {providerInfo?.name || engineCodeProvider || '-'}
            </Descriptions.Item>
            <Descriptions.Item label={t('studio:llmLog.model')}>
              {providerInfo?.model || '-'}
            </Descriptions.Item>
          </Descriptions>

          {/* ===== 渲染选项（参考 MoneyPrinterTurbo）/ Render options (MoneyPrinterTurbo-inspired) ===== */}
          <Divider style={{ margin: '4px 0' }}>
            <Space size={4}>
              <SoundOutlined style={{ color: token.colorPrimary }} />
              <Text strong>{t('studio:creations.newCreationModal.renderOptions')}</Text>
            </Space>
          </Divider>
          <Text type="secondary" style={{ fontSize: 12 }}>
            {t('studio:creations.newCreationModal.renderOptionsHint')}
          </Text>

          {/* TTS 语音配音 / TTS Voice Dubbing */}
          <Card size="small" style={{ borderRadius: 6 }} title={<Text strong style={{ fontSize: 13 }}>{t('studio:creations.newCreationModal.ttsSection')}</Text>}>
            <Form layout="vertical" size="small">
              <Row gutter={12}>
                <Col span={8}>
                  <Form.Item label={t('studio:creations.newCreationModal.ttsEngine')} style={{ marginBottom: 8 }}>
                    <Select
                      value={ttsEngine}
                      onChange={setTtsEngine}
                      allowClear
                      placeholder={t('studio:creations.newCreationModal.ttsDefault')}
                      options={[
                        { value: '', label: t('studio:creations.newCreationModal.ttsDefault') },
                        { value: 'edge_tts', label: 'Edge TTS' },
                        { value: 'azure', label: 'Azure' },
                        { value: 'openai_tts', label: 'OpenAI TTS' },
                        { value: 'gtts', label: 'gTTS' },
                        { value: 'cosyvoice', label: 'CosyVoice' },
                        { value: 'sherpa_onnx', label: 'Sherpa-ONNX' },
                        { value: 'polly', label: 'Amazon Polly' },
                        { value: 'elevenlabs', label: 'ElevenLabs' },
                      ]}
                    />
                  </Form.Item>
                </Col>
                <Col span={8}>
                  <Form.Item label={t('studio:creations.newCreationModal.ttsVoice')} style={{ marginBottom: 8 }}>
                    <Input
                      value={ttsVoice}
                      onChange={(e) => setTtsVoice(e.target.value)}
                      placeholder="zh-CN-XiaoxiaoNeural"
                    />
                  </Form.Item>
                </Col>
                <Col span={8}>
                  <Form.Item label={t('studio:creations.newCreationModal.ttsRate')} style={{ marginBottom: 8 }}>
                    <Input
                      value={ttsRate}
                      onChange={(e) => setTtsRate(e.target.value)}
                      placeholder="+0%"
                    />
                  </Form.Item>
                </Col>
              </Row>
              <Row gutter={12}>
                <Col span={12}>
                  <Form.Item label={t('studio:creations.newCreationModal.ttsVolume')} style={{ marginBottom: 0 }}>
                    <Input
                      value={ttsVolume}
                      onChange={(e) => setTtsVolume(e.target.value)}
                      placeholder="+0%"
                    />
                  </Form.Item>
                </Col>
                <Col span={12}>
                  <Form.Item label={t('studio:creations.newCreationModal.ttsPitch')} style={{ marginBottom: 0 }}>
                    <Input
                      value={ttsPitch}
                      onChange={(e) => setTtsPitch(e.target.value)}
                      placeholder="+0Hz"
                    />
                  </Form.Item>
                </Col>
              </Row>
            </Form>
          </Card>

          {/* 字幕渲染 / Subtitle Rendering */}
          <Card size="small" style={{ borderRadius: 6 }} title={<Text strong style={{ fontSize: 13 }}>{t('studio:creations.newCreationModal.subtitleSection')}</Text>}>
            <Form layout="vertical" size="small">
              <Form.Item label={t('studio:creations.newCreationModal.subtitleEnabled')} style={{ marginBottom: 8 }}>
                <Switch checked={subtitleEnabled} onChange={setSubtitleEnabled} />
              </Form.Item>
              {subtitleEnabled && (
                <>
                  <Row gutter={12}>
                    <Col span={8}>
                      <Form.Item label={t('studio:creations.newCreationModal.subtitleFont')} style={{ marginBottom: 8 }}>
                        <Input
                          value={subtitleFont}
                          onChange={(e) => setSubtitleFont(e.target.value)}
                          placeholder="Arial"
                        />
                      </Form.Item>
                    </Col>
                    <Col span={8}>
                      <Form.Item label={t('studio:creations.newCreationModal.subtitleFontSize')} style={{ marginBottom: 8 }}>
                        <InputNumber
                          min={8}
                          max={72}
                          value={subtitleFontSize}
                          onChange={(v) => setSubtitleFontSize(v ?? 24)}
                          style={{ width: '100%' }}
                        />
                      </Form.Item>
                    </Col>
                    <Col span={8}>
                      <Form.Item label={t('studio:creations.newCreationModal.subtitleMaxChars')} style={{ marginBottom: 8 }}>
                        <InputNumber
                          min={1}
                          max={100}
                          value={subtitleMaxChars}
                          onChange={(v) => setSubtitleMaxChars(v ?? 20)}
                          style={{ width: '100%' }}
                        />
                      </Form.Item>
                    </Col>
                  </Row>
                  <Row gutter={12}>
                    <Col span={6}>
                      <Form.Item label={t('studio:creations.newCreationModal.subtitleColor')} style={{ marginBottom: 8 }}>
                        <ColorPicker
                          value={subtitleColor}
                          onChange={(_, hex) => setSubtitleColor(hex)}
                          showText
                          format="hex"
                        />
                      </Form.Item>
                    </Col>
                    <Col span={6}>
                      <Form.Item label={t('studio:creations.newCreationModal.subtitleOutlineColor')} style={{ marginBottom: 8 }}>
                        <ColorPicker
                          value={subtitleOutlineColor}
                          onChange={(_, hex) => setSubtitleOutlineColor(hex)}
                          showText
                          format="hex"
                        />
                      </Form.Item>
                    </Col>
                    <Col span={12}>
                      <Form.Item label={t('studio:creations.newCreationModal.subtitlePosition')} style={{ marginBottom: 0 }}>
                        <Select
                          value={subtitlePosition}
                          onChange={setSubtitlePosition}
                          options={[
                            { value: 'top', label: t('studio:creations.newCreationModal.subtitlePosTop') },
                            { value: 'center', label: t('studio:creations.newCreationModal.subtitlePosCenter') },
                            { value: 'bottom', label: t('studio:creations.newCreationModal.subtitlePosBottom') },
                          ]}
                        />
                      </Form.Item>
                    </Col>
                  </Row>
                </>
              )}
            </Form>
          </Card>

          {/* 背景音乐 + 视频编码 / BGM + Video Encoding */}
          <Row gutter={12}>
            <Col span={12}>
              <Card size="small" style={{ borderRadius: 6, height: '100%' }} title={<Text strong style={{ fontSize: 13 }}>{t('studio:creations.newCreationModal.bgmSection')}</Text>}>
                <Form layout="vertical" size="small">
                  <Form.Item label={t('studio:creations.newCreationModal.bgmSelect')} style={{ marginBottom: 8 }}>
                    <Space.Compact style={{ width: '100%' }}>
                      <Select
                        value={bgmId || undefined}
                        onChange={setBgmId}
                        allowClear
                        placeholder={t('studio:creations.newCreationModal.bgmSelectPlaceholder')}
                        style={{ flex: 1 }}
                        options={bgmList.map((b) => ({
                          value: b.id,
                          label: `${b.name} (${b.source === 'builtin' ? t('studio:creations.newCreationModal.bgmSourceBuiltin') : t('studio:creations.newCreationModal.bgmSourceCustom')})`,
                        }))}
                      />
                      {bgmId && (
                        <Button
                          icon={bgmPlaying === bgmId ? <PauseCircleOutlined /> : <PlayCircleOutlined />}
                          onClick={() => {
                            if (bgmPlaying === bgmId && bgmAudioRef.current) {
                              bgmAudioRef.current.pause()
                              setBgmPlaying(null)
                            } else {
                              if (bgmAudioRef.current) bgmAudioRef.current.pause()
                              const audio = new Audio(getBgmFileUrl(bgmId))
                              audio.volume = 0.5
                              audio.play()
                              audio.onended = () => setBgmPlaying(null)
                              bgmAudioRef.current = audio
                              setBgmPlaying(bgmId)
                            }
                          }}
                        />
                      )}
                    </Space.Compact>
                  </Form.Item>
                  <Form.Item label={t('studio:creations.newCreationModal.bgmVolume')} style={{ marginBottom: 0 }}>
                    <InputNumber
                      min={0}
                      max={1}
                      step={0.1}
                      value={bgmVolume}
                      onChange={(v) => setBgmVolume(v ?? 0.3)}
                      style={{ width: '100%' }}
                    />
                  </Form.Item>
                </Form>
              </Card>
            </Col>
            <Col span={12}>
              <Card size="small" style={{ borderRadius: 6, height: '100%' }} title={<Text strong style={{ fontSize: 13 }}>{t('studio:creations.newCreationModal.videoSection')}</Text>}>
                <Form layout="vertical" size="small">
                  <Form.Item label={t('studio:creations.newCreationModal.videoCrf')} style={{ marginBottom: 8 }}
                    extra={<Text type="secondary" style={{ fontSize: 11 }}>{t('studio:creations.newCreationModal.crfHint')}</Text>}
                  >
                    <InputNumber
                      min={0}
                      max={51}
                      value={videoCrf}
                      onChange={(v) => setVideoCrf(v ?? 23)}
                      style={{ width: '100%' }}
                    />
                  </Form.Item>
                  <Form.Item label={t('studio:creations.newCreationModal.videoPreset')} style={{ marginBottom: 0 }}
                    extra={<Text type="secondary" style={{ fontSize: 11 }}>{t('studio:creations.newCreationModal.presetHint')}</Text>}
                  >
                    <Select
                      value={videoPreset}
                      onChange={setVideoPreset}
                      options={[
                        { value: 'ultrafast', label: 'ultrafast' },
                        { value: 'superfast', label: 'superfast' },
                        { value: 'veryfast', label: 'veryfast' },
                        { value: 'faster', label: 'faster' },
                        { value: 'fast', label: 'fast' },
                        { value: 'medium', label: 'medium' },
                        { value: 'slow', label: 'slow' },
                        { value: 'slower', label: 'slower' },
                        { value: 'veryslow', label: 'veryslow' },
                      ]}
                    />
                  </Form.Item>
                </Form>
              </Card>
            </Col>
          </Row>
        </Space>
      </Modal>
    </div>
  )
}

/** 渲染日志终端组件 / Render log shell component
 *
 * 中文：以终端样式展示渲染进度事件流，自动滚动到底部。
 * English: Displays render progress events in terminal style, auto-scrolls to bottom.
 */
const RenderLogShell: React.FC<{ events: ProgressEvent[] }> = ({ events }) => {
  const logRef = useRef<HTMLDivElement>(null)

  // 自动滚动到底部 / Auto-scroll to bottom
  useEffect(() => {
    if (logRef.current) {
      logRef.current.scrollTop = logRef.current.scrollHeight
    }
  }, [events])

  /** 阶段 → 颜色 / Stage → color */
  const stageColor = (stage: string): string => {
    if (stage === 'done') return '#52c41a'
    if (stage === 'failed') return '#ff4d6d'
    if (stage === 'agent' || stage === 'test') return '#faad14'
    return '#e0e0e0'
  }

  return (
    <div
      style={{
        border: '1px solid #333',
        borderRadius: 6,
        overflow: 'hidden',
        background: '#1e1e1e',
        marginBottom: 16,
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
        <Typography.Text style={{ color: '#ccc', fontSize: 12 }}>
          📋 渲染日志 / Render Log
        </Typography.Text>
        <Typography.Text style={{ color: '#666', fontSize: 11 }}>
          {events.length} events
        </Typography.Text>
      </div>
      {/* 日志内容 / Log content */}
      <div
        ref={logRef}
        style={{
          height: 280,
          overflowY: 'auto',
          padding: '8px 12px',
          fontFamily: 'Menlo, Monaco, "Courier New", monospace',
          fontSize: 12,
          lineHeight: 1.6,
        }}
      >
        {events.map((evt, idx) => (
          <div key={idx} style={{ marginBottom: 4, color: stageColor(evt.stage) }}>
            <span style={{ color: '#666' }}>[{evt.stage}]</span>{' '}
            <span>{evt.message}</span>
            {evt.detail && (
              <div style={{ color: '#888', fontSize: 11, whiteSpace: 'pre-wrap', paddingLeft: 8 }}>
                {evt.detail}
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  )
}

export default CreationsPanel
