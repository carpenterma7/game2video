/**
 * Voice.tsx - 语音合成配置页面 / Voice (TTS) Configuration Page
 *
 * 中文：从 Settings 页面提取的独立页面，管理 TTS 引擎配置。
 *      支持引擎选择、语音配置、预览、云端配置、CosyVoice、模型下载管理。
 * English: Standalone page extracted from Settings, manages TTS engine configuration.
 *          Supports engine selection, voice config, preview, cloud config,
 *          CosyVoice, and model download management.
 */

import React, { useEffect, useState, useCallback, useRef } from 'react'
import {
  Card,
  Form,
  Input,
  Button,
  Select,
  Space,
  Typography,
  message,
  Tag,
  Spin,
  Slider,
  Switch,
  Divider,
  Progress,
  theme,
} from 'antd'
import {
  CheckCircleOutlined,
  CloudOutlined,
  DesktopOutlined,
  SoundOutlined,
  PlayCircleOutlined,
  DownloadOutlined,
  ReloadOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import {
  api,
  getTTSEngines,
  getTTSVoices,
  ttsPreview,
  testTTSEngine,
  getTTSModelsStatus,
  startTTSModelDownload,
} from '../services/api'
import { subscribeDownload } from '../services/resourcesSse'
import { useAppStore } from '../store/useAppStore'
import {
  type Settings as SettingsType,
  type TTSEngineInfo,
  type VoiceInfo,
  type TTSModelInfo,
} from '../services/types'
import VoiceClonePanel from '../components/VoiceClonePanel'

const { Text, Title } = Typography

/**
 * Voice - 语音合成配置页面 / Voice (TTS) configuration page
 *
 * 中文：独立的 TTS 配置页面，自包含状态管理。
 * English: Standalone TTS configuration page with self-contained state management.
 */
const Voice: React.FC = () => {
  const { t } = useTranslation(['settings', 'common', 'errors'])
  const { setSettings: setGlobalSettings } = useAppStore()
  // 主题 token / Theme token（适配亮暗模式）
  const { token } = theme.useToken()

  // ===== 数据状态 / Data state =====
  const [loading, setLoading] = useState(false)
  const [saving, setSaving] = useState(false)

  // TTS 引擎与语音 / TTS engines and voices
  const [ttsEngines, setTtsEngines] = useState<TTSEngineInfo[]>([])
  const [ttsVoices, setTtsVoices] = useState<VoiceInfo[]>([])
  const [voicesLoading, setVoicesLoading] = useState(false)

  // ===== 表单状态 / Form state =====
  const [voiceZh, setVoiceZh] = useState('')
  const [voiceEn, setVoiceEn] = useState('')
  const [ttsEngine, setTtsEngine] = useState('edge_tts')
  const [ttsRate, setTtsRate] = useState(0)
  const [ttsVolume, setTtsVolume] = useState(0)
  const [ttsSSML, setTtsSSML] = useState(false)
  const [ttsNarrationSource, setTtsNarrationSource] = useState<'llm' | 'user_upload' | 'editable'>('editable')
  // TTS 预览 / TTS preview
  const [previewText, setPreviewText] = useState('')
  const [previewAudio, setPreviewAudio] = useState<string | null>(null)
  const [previewLoading, setPreviewLoading] = useState(false)
  const [previewPlaying, setPreviewPlaying] = useState(false)
  const [ttsTesting, setTtsTesting] = useState(false)
  // 云端 TTS 配置 / Cloud TTS config
  const [cloudProvider, setCloudProvider] = useState('')
  const [cloudApiKey, setCloudApiKey] = useState('')
  const [cloudRegion, setCloudRegion] = useState('')
  // CosyVoice 配置 / CosyVoice config
  const [cosyvoiceModelPath, setCosyvoiceModelPath] = useState('')
  const [cosyvoiceDevice, setCosyvoiceDevice] = useState('auto')
  // TTS 模型下载管理 / TTS model download management
  const [ttsModels, setTtsModels] = useState<TTSModelInfo[]>([])
  const [ttsModelsLoading, setTtsModelsLoading] = useState(false)
  const [ttsModelsDir, setTtsModelsDir] = useState('')
  const [ttsDownloadingKey, setTtsDownloadingKey] = useState<string | null>(null)
  const [ttsDownloadProgress, setTtsDownloadProgress] = useState(0)
  const [ttsDownloadDetail, setTtsDownloadDetail] = useState('')
  const [ttsDownloadMessage, setTtsDownloadMessage] = useState('')
  const ttsDownloadCleanupRef = useRef<(() => void) | null>(null)

  // ===== 加载设置 / Load settings =====
  const loadSettings = useCallback(async () => {
    setLoading(true)
    try {
      const [settingsRes, enginesRes] = await Promise.all([
        api.get<SettingsType>('/settings'),
        getTTSEngines().catch(() => null),
      ])
      setGlobalSettings(settingsRes)
      if (enginesRes) setTtsEngines(enginesRes.engines)

      // 初始化 TTS 表单 / Init TTS form
      setVoiceZh(settingsRes.tts.voice_zh)
      setVoiceEn(settingsRes.tts.voice_en)
      setTtsEngine(settingsRes.tts.engine || 'edge_tts')
      const rateNum = parseInt(String(settingsRes.tts.rate || '+0%').replace(/[^\d-]/g, '')) || 0
      setTtsRate(rateNum)
      setTtsSSML(settingsRes.tts.enable_ssml || false)
      setTtsNarrationSource(settingsRes.tts.narration_source || 'editable')
      setCloudProvider(settingsRes.tts.cloud_provider || '')
      setCloudApiKey(settingsRes.tts.cloud_api_key || '')
      setCloudRegion(settingsRes.tts.cloud_region || '')
      setCosyvoiceModelPath(settingsRes.tts.cosyvoice_model_path || '')
      setCosyvoiceDevice(settingsRes.tts.cosyvoice_device || 'auto')

      // 加载当前引擎的语音列表 / Load voices for current engine
      const currentEngine = settingsRes.tts.engine || 'edge_tts'
      try {
        const voicesRes = await getTTSVoices(currentEngine)
        setTtsVoices(voicesRes.voices)
      } catch {
        setTtsVoices([])
      }
    } catch (err) {
      console.error('加载设置失败 / Load settings failed:', err)
      message.error(t('errors:loadFailed'))
    } finally {
      setLoading(false)
    }
  }, [setGlobalSettings, t])

  useEffect(() => {
    loadSettings()
  }, [loadSettings])

  // 组件卸载时关闭 SSE 连接 / Close SSE connection on unmount
  useEffect(() => {
    return () => {
      if (ttsDownloadCleanupRef.current) {
        ttsDownloadCleanupRef.current()
        ttsDownloadCleanupRef.current = null
      }
    }
  }, [])

  /** 加载 TTS 模型下载状态 / Load TTS model download status */
  const loadTtsModels = useCallback(async () => {
    setTtsModelsLoading(true)
    try {
      const res = await getTTSModelsStatus()
      setTtsModels(res.models)
      setTtsModelsDir(res.models_dir)
    } catch (err) {
      console.error('加载 TTS 模型状态失败 / Load TTS models failed:', err)
      message.error(t('settings:tts.modelsLoadFail'))
    } finally {
      setTtsModelsLoading(false)
    }
  }, [t])

  // 加载 TTS 模型状态（不阻塞主设置加载）/ Load TTS model status (non-blocking)
  useEffect(() => {
    loadTtsModels().catch(() => {
      // 静默失败，不阻塞页面 / Silent failure, non-blocking
    })
  }, [loadTtsModels])

  /** 切换 TTS 引擎 / Switch TTS engine */
  const handleTtsEngineChange = async (engine: string) => {
    setTtsEngine(engine)
    setTtsVoices([])
    setVoicesLoading(true)
    try {
      const voicesRes = await getTTSVoices(engine)
      setTtsVoices(voicesRes.voices)
    } catch {
      setTtsVoices([])
    } finally {
      setVoicesLoading(false)
    }
  }

  /** 保存 TTS 配置 / Save TTS config */
  const handleSaveTts = async () => {
    setSaving(true)
    try {
      await api.patch('/settings', {
        tts: {
          voice_zh: voiceZh,
          voice_en: voiceEn,
          engine: ttsEngine,
          rate: `${ttsRate >= 0 ? '+' : ''}${ttsRate}%`,
          pitch: `+0Hz`,
          volume: `${ttsVolume >= 0 ? '+' : ''}${ttsVolume}%`,
          enable_ssml: ttsSSML,
          narration_source: ttsNarrationSource,
          cloud_provider: cloudProvider,
          cloud_api_key: cloudApiKey,
          cloud_region: cloudRegion,
          cosyvoice_model_path: cosyvoiceModelPath,
          cosyvoice_device: cosyvoiceDevice,
        },
      })
      message.success(t('settings:saveSuccess'))
    } catch (err) {
      console.error('保存 TTS 失败 / Save TTS failed:', err)
      message.error(t('settings:saveFail'))
    } finally {
      setSaving(false)
    }
  }

  /** TTS 预览 / TTS preview */
  const handlePreview = async () => {
    if (!previewText.trim()) {
      message.warning(t('settings:tts.previewPlaceholder'))
      return
    }
    setPreviewLoading(true)
    setPreviewAudio(null)
    try {
      const result = await ttsPreview(previewText, ttsEngine, voiceZh)
      setPreviewAudio(result.audio_base64)
      message.success(t('settings:tts.previewSuccess'))
    } catch (err) {
      console.error('TTS 预览失败 / TTS preview failed:', err)
      message.error(t('settings:tts.previewFail'))
    } finally {
      setPreviewLoading(false)
    }
  }

  /** 播放预览音频 / Play preview audio */
  const playPreview = () => {
    if (!previewAudio) return
    const audio = new Audio(`data:audio/mp3;base64,${previewAudio}`)
    setPreviewPlaying(true)
    audio.onended = () => setPreviewPlaying(false)
    audio.onerror = () => {
      setPreviewPlaying(false)
      message.error(t('settings:tts.previewFail'))
    }
    audio.play()
  }

  /** 测试 TTS 引擎 / Test TTS engine */
  const handleTestTts = async () => {
    setTtsTesting(true)
    try {
      const result = await testTTSEngine(ttsEngine)
      if (result.success) {
        message.success(t('settings:tts.testSuccess'))
      } else {
        message.error(result.message || t('settings:tts.testFail'))
      }
    } catch (err) {
      message.error(t('settings:tts.testFail'))
    } finally {
      setTtsTesting(false)
    }
  }

  /** 启动 TTS 模型下载 / Start TTS model download */
  const handleDownloadTtsModel = async (model: TTSModelInfo) => {
    if (ttsDownloadingKey) {
      message.warning(t('settings:tts.downloadInProgress'))
      return
    }
    const modelKey = `${model.engine}/${model.voice_id || 'all'}`
    setTtsDownloadingKey(modelKey)
    setTtsDownloadProgress(0)
    setTtsDownloadDetail('')
    setTtsDownloadMessage('')
    try {
      const res = await startTTSModelDownload(model.engine, model.voice_id ?? undefined, false)
      message.info(t('settings:tts.downloadStarted', { engine: model.engine }))
      ttsDownloadCleanupRef.current = subscribeDownload(
        res.task_id,
        (event) => {
          if (event.progress != null) setTtsDownloadProgress(event.progress)
          if (event.detail) setTtsDownloadDetail(event.detail)
          if (event.message) setTtsDownloadMessage(event.message)
        },
        (doneEvent) => {
          if (doneEvent.success) {
            message.success(doneEvent.message || t('settings:tts.downloadSuccess'))
          } else {
            message.error(doneEvent.message || t('settings:tts.downloadFail'))
          }
          setTtsDownloadingKey(null)
          setTtsDownloadProgress(0)
          setTtsDownloadDetail('')
          setTtsDownloadMessage('')
          ttsDownloadCleanupRef.current = null
          loadTtsModels()
        },
        () => {
          message.error(t('settings:tts.downloadConnectionError'))
          setTtsDownloadingKey(null)
          setTtsDownloadProgress(0)
          setTtsDownloadDetail('')
          setTtsDownloadMessage('')
          ttsDownloadCleanupRef.current = null
        },
      )
    } catch (err) {
      console.error('启动 TTS 模型下载失败 / Start TTS download failed:', err)
      message.error(t('settings:tts.downloadFail'))
      setTtsDownloadingKey(null)
    }
  }

  return (
    <div style={{ maxWidth: 800, margin: '0 auto' }}>
      <Title level={4} style={{ marginBottom: 16 }}>
        {t('settings:tabs.tts')}
      </Title>
      <Card>
        <Spin spinning={loading}>
          <Form layout="vertical">
            {/* 引擎选择 / Engine selection */}
            <Form.Item label={t('settings:tts.engine')}>
              <Select
                value={ttsEngine}
                onChange={handleTtsEngineChange}
                options={(ttsEngines.length > 0
                  ? ttsEngines.map((e) => ({
                      value: e.name,
                      label: (
                        <Space>
                          {e.is_local ? <DesktopOutlined /> : <CloudOutlined />}
                          {e.display_name}
                          {e.is_available ? (
                            <Tag color="green" style={{ fontSize: 10 }}>{t('settings:tts.engineAvailable')}</Tag>
                          ) : (
                            <Tag color="red" style={{ fontSize: 10 }}>{t('settings:tts.engineUnavailable')}</Tag>
                          )}
                          {e.is_local && <Tag color="blue" style={{ fontSize: 10 }}>{t('settings:tts.engineLocal')}</Tag>}
                        </Space>
                      ),
                    }))
                  : [
                      { value: 'edge_tts', label: <Space>{t('settings:tts.engineFree')} Edge-TTS</Space> },
                      { value: 'cosyvoice', label: <Space>{t('settings:tts.engineLocal')} CosyVoice</Space> },
                      { value: 'sherpa_onnx', label: <Space>{t('settings:tts.engineLocal')} Sherpa-ONNX</Space> },
                      { value: 'azure', label: <Space>{t('settings:tts.engineCloud')} Azure TTS</Space> },
                      { value: 'openai_tts', label: <Space>{t('settings:tts.engineCloud')} OpenAI TTS</Space> },
                    ]
                )}
              />
            </Form.Item>

            {/* 引擎信息 / Engine info */}
            {ttsEngines.find((e) => e.name === ttsEngine) && (
              <div style={{ marginBottom: 16, padding: 12, background: token.colorFillQuaternary, borderRadius: 8 }}>
                <Space direction="vertical" size={2}>
                  <Text strong>
                    {ttsEngines.find((e) => e.name === ttsEngine)?.display_name}
                  </Text>
                  <Text type="secondary" style={{ fontSize: 12 }}>
                    {ttsEngines.find((e) => e.name === ttsEngine)?.description}
                  </Text>
                  <Space>
                    {ttsEngines.find((e) => e.name === ttsEngine)?.is_available ? (
                      <Tag color="green">{t('settings:tts.engineAvailable')}</Tag>
                    ) : (
                      <Tag color="red">{t('settings:tts.engineUnavailable')}</Tag>
                    )}
                    {ttsEngines.find((e) => e.name === ttsEngine)?.needs_config && (
                      <Tag color="orange">{t('settings:tts.needsConfig')}</Tag>
                    )}
                    <Button
                      size="small"
                      icon={<SoundOutlined />}
                      onClick={handleTestTts}
                      loading={ttsTesting}
                    >
                      {t('settings:tts.testEngine')}
                    </Button>
                  </Space>
                </Space>
              </div>
            )}

            {/* 语音选择 / Voice selection */}
            <Form.Item label={t('settings:tts.voiceZh')}>
              {voicesLoading ? (
                <Text type="secondary">{t('settings:tts.loadingVoices')}</Text>
              ) : ttsVoices.filter((v) => v.lang.startsWith('zh')).length > 0 ? (
                <Select
                  value={voiceZh}
                  onChange={setVoiceZh}
                  showSearch
                  options={ttsVoices.filter((v) => v.lang.startsWith('zh')).map((v) => ({
                    value: v.name,
                    label: `${v.display_name} (${v.gender})`,
                  }))}
                />
              ) : (
                <Input value={voiceZh} onChange={(e) => setVoiceZh(e.target.value)} />
              )}
            </Form.Item>
            <Form.Item label={t('settings:tts.voiceEn')}>
              {voicesLoading ? (
                <Text type="secondary">{t('settings:tts.loadingVoices')}</Text>
              ) : ttsVoices.filter((v) => v.lang.startsWith('en')).length > 0 ? (
                <Select
                  value={voiceEn}
                  onChange={setVoiceEn}
                  showSearch
                  options={ttsVoices.filter((v) => v.lang.startsWith('en')).map((v) => ({
                    value: v.name,
                    label: `${v.display_name} (${v.gender})`,
                  }))}
                />
              ) : (
                <Input value={voiceEn} onChange={(e) => setVoiceEn(e.target.value)} />
              )}
            </Form.Item>

            {/* 语速/音量控制 / Rate/Volume control */}
            <Form.Item label={`${t('settings:tts.rate')} (${ttsRate >= 0 ? '+' : ''}${ttsRate}%)`}>
              <Slider
                min={-50}
                max={100}
                value={ttsRate}
                onChange={setTtsRate}
                marks={{ '-50': '-50%', 0: '0%', 50: '+50%', 100: '+100%' }}
              />
            </Form.Item>
            <Form.Item label={`${t('settings:tts.volume')} (${ttsVolume >= 0 ? '+' : ''}${ttsVolume}%)`}>
              <Slider
                min={-50}
                max={50}
                value={ttsVolume}
                onChange={setTtsVolume}
                marks={{ '-50': '-50%', 0: '0%', 50: '+50%' }}
              />
            </Form.Item>

            {/* SSML 开关 / SSML toggle */}
            <Form.Item label={t('settings:tts.ssml')}>
              <Switch checked={ttsSSML} onChange={setTtsSSML} />
            </Form.Item>

            {/* 旁白来源 / Narration source */}
            <Form.Item label={t('settings:tts.narrationSource')}>
              <Select
                value={ttsNarrationSource}
                onChange={(v) => setTtsNarrationSource(v)}
                options={[
                  { value: 'editable', label: t('settings:tts.narrationEditable') },
                  { value: 'llm', label: t('settings:tts.narrationLLM') },
                  { value: 'user_upload', label: t('settings:tts.narrationUpload') },
                ]}
              />
            </Form.Item>

            {/* 云端 TTS 配置 / Cloud TTS config */}
            {['azure', 'polly', 'elevenlabs', 'openai_tts', 'google_tts', 'watson', 'playht'].includes(ttsEngine) && (
              <div style={{ marginBottom: 16 }}>
                <Divider>{t('settings:tts.cloudConfig')}</Divider>
                <Form.Item label={t('settings:tts.cloudProvider')}>
                  <Input value={cloudProvider || ttsEngine} onChange={(e) => setCloudProvider(e.target.value)} />
                </Form.Item>
                <Form.Item label={t('settings:tts.cloudApiKey')}>
                  <Input.Password value={cloudApiKey} onChange={(e) => setCloudApiKey(e.target.value)} />
                </Form.Item>
                {ttsEngine === 'azure' && (
                  <Form.Item label={t('settings:tts.cloudRegion')}>
                    <Input value={cloudRegion} onChange={(e) => setCloudRegion(e.target.value)} placeholder="eastus" />
                  </Form.Item>
                )}
              </div>
            )}

            {/* CosyVoice 配置 / CosyVoice config */}
            {ttsEngine === 'cosyvoice' && (
              <div style={{ marginBottom: 16 }}>
                <Divider>{t('settings:tts.cosyvoiceConfig')}</Divider>
                <Form.Item label={t('settings:tts.modelPath')}>
                  <Input value={cosyvoiceModelPath} onChange={(e) => setCosyvoiceModelPath(e.target.value)} />
                </Form.Item>
                <Form.Item label={t('settings:tts.device')}>
                  <Select
                    value={cosyvoiceDevice}
                    onChange={setCosyvoiceDevice}
                    options={[
                      { value: 'auto', label: t('settings:tts.auto') },
                      { value: 'cuda', label: t('settings:tts.gpu') },
                      { value: 'cpu', label: t('settings:tts.cpu') },
                    ]}
                  />
                </Form.Item>
              </div>
            )}

            {/* TTS 预览 / TTS preview */}
            <Divider>{t('settings:tts.preview')}</Divider>
            <Form.Item>
              <Input.TextArea
                value={previewText}
                onChange={(e) => setPreviewText(e.target.value)}
                placeholder={t('settings:tts.previewPlaceholder')}
                rows={2}
              />
            </Form.Item>
            <Space style={{ marginBottom: 16 }}>
              <Button
                type="primary"
                icon={<SoundOutlined />}
                onClick={handlePreview}
                loading={previewLoading}
              >
                {t('settings:tts.generatePreview')}
              </Button>
              {previewAudio && (
                <Button
                  icon={<PlayCircleOutlined />}
                  onClick={playPreview}
                  loading={previewPlaying}
                >
                  {previewPlaying ? t('settings:tts.playing') : t('settings:tts.preview')}
                </Button>
              )}
            </Space>

            {/* 模型下载管理 / Model download management */}
            <Divider>{t('settings:tts.modelDownload')}</Divider>
            <Card size="small" style={{ marginBottom: 16 }}>
              <Space direction="vertical" size="small" style={{ width: '100%', marginBottom: 8 }}>
                <Space style={{ width: '100%', justifyContent: 'space-between' }}>
                  <Text strong>{t('settings:tts.modelDownloadTitle')}</Text>
                  <Button
                    size="small"
                    icon={<ReloadOutlined />}
                    onClick={loadTtsModels}
                    loading={ttsModelsLoading}
                  >
                    {t('settings:tts.refresh')}
                  </Button>
                </Space>
                <Text type="secondary" style={{ fontSize: 11, wordBreak: 'break-all' }}>
                  {t('settings:tts.modelsDir')}: {ttsModelsDir || '-'}
                </Text>
              </Space>

              {/* 下载进度条 / Download progress bar */}
              {ttsDownloadingKey && (
                <div style={{ marginBottom: 12 }}>
                  <Progress percent={Math.round(ttsDownloadProgress * 100)} size="small" status="active" />
                  {ttsDownloadDetail && (
                    <Text type="secondary" style={{ fontSize: 11 }}>
                      {ttsDownloadDetail}
                    </Text>
                  )}
                  {ttsDownloadMessage && (
                    <div>
                      <Text style={{ fontSize: 11 }}>{ttsDownloadMessage}</Text>
                    </div>
                  )}
                </div>
              )}

              {/* 模型列表 / Model list */}
              <Spin spinning={ttsModelsLoading}>
                {ttsModels.length > 0 ? (
                  ttsModels.map((model) => {
                    const modelKey = `${model.engine}/${model.voice_id || 'all'}`
                    const isDownloading = ttsDownloadingKey === modelKey
                    return (
                      <div
                        key={modelKey}
                        style={{
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'space-between',
                          padding: '6px 0',
                          borderBottom: `1px solid ${token.colorBorderSecondary}`,
                        }}
                      >
                        <Space direction="vertical" size={0}>
                          <Space>
                            <Tag color={model.engine === 'cosyvoice' ? 'purple' : 'cyan'} style={{ fontSize: 10 }}>
                              {model.engine}
                            </Tag>
                            <Text style={{ fontSize: 12 }}>
                              {model.voice_id || t('settings:tts.allVoices')}
                            </Text>
                            {model.downloaded ? (
                              <Tag color="green" style={{ fontSize: 10 }} icon={<CheckCircleOutlined />}>
                                {t('settings:tts.downloaded')}
                              </Tag>
                            ) : (
                              <Tag color="default" style={{ fontSize: 10 }}>
                                {t('settings:tts.notDownloaded')}
                              </Tag>
                            )}
                          </Space>
                          {model.size_mb > 0 && (
                            <Text type="secondary" style={{ fontSize: 10 }}>
                              {t('settings:tts.size')}: {model.size_mb.toFixed(1)} MB
                            </Text>
                          )}
                        </Space>
                        <Button
                          size="small"
                          type={model.downloaded ? 'default' : 'primary'}
                          icon={<DownloadOutlined />}
                          loading={isDownloading}
                          disabled={ttsDownloadingKey !== null && !isDownloading}
                          onClick={() => handleDownloadTtsModel(model)}
                        >
                          {model.downloaded
                            ? t('settings:tts.redownload')
                            : t('settings:tts.download')}
                        </Button>
                      </div>
                    )
                  })
                ) : (
                  <Text type="secondary">{t('settings:tts.noModels')}</Text>
                )}
              </Spin>
            </Card>

            <Divider />
            <Button type="primary" onClick={handleSaveTts} loading={saving}>
              {t('common:button.save')}
            </Button>
          </Form>
        </Spin>
      </Card>

      {/* 语音克隆面板 / Voice cloning panel */}
      <div style={{ marginTop: 16 }}>
        <VoiceClonePanel />
      </div>
    </div>
  )
}

export default Voice
