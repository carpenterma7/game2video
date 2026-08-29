/**
 * NarrationEditor.tsx - 旁白编辑器页面 / Narration Editor Page
 *
 * 中文：左侧场景列表，右侧旁白文本编辑器。支持：
 *   - 按场景编辑旁白文本
 *   - 试听单场景 TTS（调用 /tts/preview）
 *   - 重新生成场景旁白（调用 /narration/regenerate，LLM 生成）
 *   - 上传自定义脚本（.txt/.srt）并应用到场景
 *   - 按场景选择语音
 *   - 全部保存后继续渲染
 * English: Left panel: scene list; right panel: narration text editor. Supports:
 *   - Per-scene narration editing
 *   - Single-scene TTS preview (via /tts/preview)
 *   - Regenerate scene narration via LLM (via /narration/regenerate)
 *   - Upload custom script (.txt/.srt) and apply to scenes
 *   - Per-scene voice selection
 *   - Save all then continue rendering
 */

import React, { useEffect, useState, useCallback, useMemo } from 'react'
import { useParams, useNavigate } from 'react-router-dom'
import {
  Layout,
  Card,
  Input,
  Button,
  Space,
  Typography,
  Tag,
  List,
  Spin,
  Empty,
  message,
  Tooltip,
  Select,
  Upload,
  Modal,
  Divider,
  theme,
} from 'antd'
import {
  ArrowLeftOutlined,
  SaveOutlined,
  UploadOutlined,
  ReloadOutlined,
  PlayCircleOutlined,
  SoundOutlined,
  CheckCircleOutlined,
  MinusCircleOutlined,
  EditOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useNarrationStore, useSelectedScene, useIsDirty } from '../store/useNarrationStore'
import { useAppStore } from '../store/useAppStore'
import {
  getTTSVoices,
  ttsPreview,
  uploadNarrationScript,
  regenerateNarration,
} from '../services/api'
import type { VoiceInfo } from '../services/types'

const { Sider, Content } = Layout
const { Text, Title } = Typography
const { TextArea } = Input

/**
 * 估算语速（前端简化版）/ Estimate speech rate (frontend simplified)
 *
 * 中文：中文约 4 字/秒正常；英文约 2.5 词/秒。返回 rate 字符串。
 * English: Chinese ~4 chars/s normal; English ~2.5 words/s. Returns rate string.
 */
function estimateRate(text: string, duration: number, lang: string): string {
  if (duration <= 0) return '+0%'
  if (lang === 'en') {
    const words = text.split(/\s+/).filter(Boolean).length
    const r = words / duration
    if (r > 3.5) return '+15%'
    if (r < 1.5) return '-5%'
  } else {
    const chars = text.length
    const r = chars / duration
    if (r > 5) return '+15%'
    if (r < 2) return '+0%'
  }
  return '+0%'
}

/**
 * NarrationEditor - 旁白编辑器 / Narration editor
 *
 * 中文：加载项目内容图谱，提供场景级旁白编辑与 TTS 试听。
 * English: Loads project content graph, provides scene-level narration editing & TTS preview.
 */
const NarrationEditor: React.FC = () => {
  const { projectId } = useParams<{ projectId: string }>()
  const navigate = useNavigate()
  const { t } = useTranslation(['narration', 'common'])
  const { settings } = useAppStore()
  // 主题 token / Theme token（适配亮暗模式）
  const { token } = theme.useToken()

  // ===== Store 状态 / Store state =====
  const {
    project,
    graph,
    selectedSceneId,
    editedNarrations,
    sceneVoices,
    loading,
    saving,
    loadProject,
    selectScene,
    setNarration,
    setSceneVoice,
    saveScene,
    saveAll,
    applySegments,
    clear,
  } = useNarrationStore()
  const selectedScene = useSelectedScene()
  const isDirty = useIsDirty()

  // ===== 本地状态 / Local state =====
  const [voices, setVoices] = useState<VoiceInfo[]>([])
  const [voicesLoading, setVoicesLoading] = useState(false)
  const [previewLoading, setPreviewLoading] = useState(false)
  const [previewPlaying, setPreviewPlaying] = useState(false)
  const [regenerating, setRegenerating] = useState(false)
  const [uploadApplyMode, setUploadApplyMode] = useState(true)

  // ===== 加载项目 / Load project =====
  useEffect(() => {
    if (projectId) {
      loadProject(projectId)
    }
    return () => {
      // 离开页面时清空 store / Clear store on unmount
      clear()
    }
  }, [projectId, loadProject, clear])

  // 当前配置的引擎 / Currently configured engine
  const currentEngine = settings?.tts.engine || 'edge_tts'

  // 加载语音列表 / Load voice list
  const loadVoices = useCallback(async (engine: string) => {
    setVoicesLoading(true)
    try {
      const res = await getTTSVoices(engine)
      setVoices(res.voices)
    } catch {
      setVoices([])
    } finally {
      setVoicesLoading(false)
    }
  }, [])

  useEffect(() => {
    loadVoices(currentEngine)
  }, [currentEngine, loadVoices])

  // ===== 当前选中场景的旁白文本 / Current scene's edited narration =====
  const currentText = selectedSceneId ? (editedNarrations[selectedSceneId] ?? '') : ''
  const originalText = selectedScene?.narration ?? ''
  const sceneEdited = currentText !== originalText

  // ===== 语速估算 / Rate estimation =====
  const estRate = useMemo(() => {
    if (!selectedScene) return '+0%'
    const lang = (settings?.i18n.language || '').startsWith('zh') ? 'zh' : 'en'
    return estimateRate(currentText, selectedScene.duration, lang)
  }, [currentText, selectedScene, settings?.i18n.language])

  // ===== 试听 / Preview =====
  const handlePreview = async () => {
    if (!currentText.trim()) {
      message.warning(t('narration:placeholder'))
      return
    }
    setPreviewLoading(true)
    try {
      const voice = selectedSceneId ? sceneVoices[selectedSceneId] : undefined
      const result = await ttsPreview(currentText, currentEngine, voice)
      // 播放 base64 音频 / Play base64 audio
      const audio = new Audio(`data:audio/mp3;base64,${result.audio_base64}`)
      setPreviewPlaying(true)
      audio.onended = () => setPreviewPlaying(false)
      audio.onerror = () => {
        setPreviewPlaying(false)
        message.error(t('narration:previewFail'))
      }
      await audio.play()
      message.success(t('narration:previewSuccess'))
    } catch (err) {
      console.error('试听失败 / Preview failed:', err)
      message.error(t('narration:previewFail'))
    } finally {
      setPreviewLoading(false)
    }
  }

  // ===== 重新生成 / Regenerate =====
  const handleRegenerate = async () => {
    if (!projectId || !selectedSceneId) return
    setRegenerating(true)
    try {
      const result = await regenerateNarration(projectId, selectedSceneId)
      if (result.success) {
        // 填入编辑器（不自动保存）/ Fill into editor (no auto-save)
        setNarration(selectedSceneId, result.narration)
        message.success(t('narration:regenSuccess'))
      } else {
        message.error(result.message || t('narration:regenFail'))
      }
    } catch (err) {
      console.error('重新生成失败 / Regenerate failed:', err)
      message.error(t('narration:regenFail'))
    } finally {
      setRegenerating(false)
    }
  }

  // ===== 上传脚本 / Upload script =====
  const handleUpload = async (file: File) => {
    if (!projectId || !graph) return false
    try {
      const result = await uploadNarrationScript(projectId, file, {
        apply: uploadApplyMode,
        numScenes: graph.scenes.length,
      })
      if (result.success) {
        if (uploadApplyMode) {
          // apply 模式：后端已写入，这里把分段填入编辑缓冲
          // Apply mode: backend already wrote; fill segments into edit buffer
          applySegments(result.segments)
          message.success(t('narration:applySuccess', { count: result.count }))
        } else {
          applySegments(result.segments)
          message.success(t('narration:uploadSuccess', { count: result.count }))
        }
      } else {
        message.error(result.message || t('narration:uploadFail'))
      }
    } catch (err) {
      console.error('上传失败 / Upload failed:', err)
      message.error(t('narration:uploadFail'))
    }
    return false // 阻止 antd 自动上传 / Prevent antd auto-upload
  }

  // ===== 保存全部 / Save all =====
  const handleSaveAll = async () => {
    const ok = await saveAll()
    if (ok) {
      message.success(t('narration:saved'))
    } else {
      message.error(t('narration:saveFail'))
    }
  }

  // ===== 保存当前场景 / Save current scene =====
  const handleSaveScene = async () => {
    if (!selectedSceneId) return
    const ok = await saveScene(selectedSceneId)
    if (ok) {
      message.success(t('narration:saved'))
    } else {
      message.error(t('narration:saveFail'))
    }
  }

  // ===== 返回（带 dirty 确认）/ Back (with dirty confirm) =====
  const handleBack = () => {
    if (isDirty) {
      Modal.confirm({
        title: t('narration:confirmLeave'),
        okText: t('common:button.confirm'),
        cancelText: t('common:button.cancel'),
        onOk: () => navigate('/projects'),
      })
    } else {
      navigate('/projects')
    }
  }

  // ===== 渲染场景列表项 / Render scene list item =====
  const renderSceneItem = (scene: { id: string; name: string; duration: number; narration: string | null }, index: number) => {
    const edited = (editedNarrations[scene.id] ?? '') !== (scene.narration ?? '')
    const hasText = !!(editedNarrations[scene.id] ?? scene.narration)
    const isSelected = scene.id === selectedSceneId
    return (
      <List.Item
        onClick={() => selectScene(scene.id)}
        style={{
          cursor: 'pointer',
          padding: '10px 12px',
          background: isSelected ? token.colorPrimaryBg : undefined,
          borderLeft: isSelected ? `3px solid ${token.colorPrimary}` : '3px solid transparent',
        }}
      >
        <List.Item.Meta
          title={
            <Space size={4}>
              <Text strong style={{ fontSize: 13 }}>
                {index + 1}. {scene.name}
              </Text>
              {edited ? (
                <Tag color="orange" style={{ fontSize: 11, margin: 0 }}>
                  <EditOutlined /> {t('narration:edited')}
                </Tag>
              ) : hasText ? (
                <Tag color="green" style={{ fontSize: 11, margin: 0 }}>
                  <CheckCircleOutlined /> {t('narration:hasNarration')}
                </Tag>
              ) : (
                <Tag style={{ fontSize: 11, margin: 0 }}>
                  <MinusCircleOutlined /> {t('narration:noNarration')}
                </Tag>
              )}
            </Space>
          }
          description={
            <Text type="secondary" style={{ fontSize: 12 }}>
              {t('narration:duration')}: {scene.duration.toFixed(1)}s
            </Text>
          }
        />
      </List.Item>
    )
  }

  // ===== 加载中 / Loading =====
  if (loading) {
    return (
      <div style={{ display: 'flex', justifyContent: 'center', alignItems: 'center', height: '60vh' }}>
        <Spin size="large" />
      </div>
    )
  }

  // ===== 无内容图谱 / No content graph =====
  if (!graph) {
    return (
      <div style={{ maxWidth: 800, margin: '0 auto' }}>
        <Card>
          <Empty description={t('narration:noGraph')}>
            <Button type="primary" onClick={() => navigate('/projects')}>
              {t('narration:back')}
            </Button>
          </Empty>
        </Card>
      </div>
    )
  }

  return (
    <div style={{ maxWidth: 1200, margin: '0 auto' }}>
      {/* 顶部工具栏 / Top toolbar */}
      <Card style={{ marginBottom: 12 }}>
        <Space style={{ width: '100%', justifyContent: 'space-between', flexWrap: 'wrap' }} size="middle">
          <Space>
            <Button icon={<ArrowLeftOutlined />} onClick={handleBack}>
              {t('narration:back')}
            </Button>
            <div>
              <Title level={4} style={{ margin: 0 }}>
                {t('narration:title')}
              </Title>
              <Text type="secondary" style={{ fontSize: 12 }}>
                {project?.name} · {graph.title}
              </Text>
            </div>
          </Space>
          <Space wrap>
            {/* 上传脚本 / Upload script */}
            <Upload
              accept=".txt,.srt"
              showUploadList={false}
              beforeUpload={handleUpload}
            >
              <Button icon={<UploadOutlined />}>{t('narration:uploadScript')}</Button>
            </Upload>
            {/* 上传模式切换 / Upload mode switch */}
            <Select
              size="small"
              value={uploadApplyMode ? 'apply' : 'preview'}
              onChange={(v) => setUploadApplyMode(v === 'apply')}
              style={{ width: 140 }}
              options={[
                { value: 'apply', label: t('narration:applyScript') },
                { value: 'preview', label: t('narration:applyOnly') },
              ]}
            />
            {/* 全部保存 / Save all */}
            <Button
              type="primary"
              icon={<SaveOutlined />}
              onClick={handleSaveAll}
              loading={saving}
              disabled={!isDirty}
            >
              {t('narration:saveAll')}
            </Button>
          </Space>
        </Space>
        {isDirty && (
          <div style={{ marginTop: 8 }}>
            <Text type="warning" style={{ fontSize: 12 }}>
              * {t('narration:edited')}
            </Text>
          </div>
        )}
      </Card>

      {/* 主体布局 / Main layout */}
      <Layout style={{ background: 'transparent' }}>
        {/* 左侧场景列表 / Left scene list */}
        <Sider width={320} style={{ background: token.colorBgContainer, borderRadius: 8, overflow: 'auto', maxHeight: '70vh' }}>
          <div style={{ padding: '12px 12px 0' }}>
            <Text strong>{t('narration:scenes')}</Text>
            <Text type="secondary" style={{ fontSize: 12, marginLeft: 8 }}>
              ({graph.scenes.length})
            </Text>
          </div>
          <List
            dataSource={graph.scenes}
            renderItem={(scene, index) => renderSceneItem(scene, index)}
            split={false}
          />
        </Sider>

        {/* 右侧编辑器 / Right editor */}
        <Content style={{ paddingLeft: 12 }}>
          {!selectedScene ? (
            <Card>
              <Empty description={t('narration:selectScene')} />
            </Card>
          ) : (
            <Card>
              {/* 场景信息 / Scene info */}
              <div style={{ marginBottom: 12 }}>
                <Title level={5} style={{ margin: 0 }}>
                  {selectedScene.name}
                </Title>
                <Space size="large" style={{ marginTop: 4 }}>
                  <Text type="secondary">
                    {t('narration:duration')}: {selectedScene.duration.toFixed(1)}s
                  </Text>
                  {selectedScene.characters && selectedScene.characters.length > 0 && (
                    <Space size={4}>
                      <Text type="secondary">{t('narration:characters')}:</Text>
                      {selectedScene.characters.map((c, i) => (
                        <Tag key={i}>{c.name || c.id || '?'}</Tag>
                      ))}
                    </Space>
                  )}
                </Space>
              </div>

              <Divider style={{ margin: '8px 0' }} />

              {/* 旁白编辑器 / Narration editor */}
              <div style={{ marginBottom: 8 }}>
                <Space style={{ width: '100%', justifyContent: 'space-between' }}>
                  <Text strong>{t('narration:narration')}</Text>
                  <Text type="secondary" style={{ fontSize: 12 }}>
                    {t('narration:charCount', { count: currentText.length })} ·{' '}
                    {t('narration:estRate', { rate: estRate })}
                  </Text>
                </Space>
              </div>
              <TextArea
                value={currentText}
                onChange={(e) => selectedSceneId && setNarration(selectedSceneId, e.target.value)}
                placeholder={t('narration:placeholder')}
                autoSize={{ minRows: 6, maxRows: 14 }}
                style={{ marginBottom: 12 }}
              />

              {/* 操作行 / Action row */}
              <Space wrap>
                <Tooltip title={t('narration:saveScene')}>
                  <Button
                    icon={<SaveOutlined />}
                    onClick={handleSaveScene}
                    loading={saving}
                    disabled={!sceneEdited}
                  >
                    {t('common:button.save')}
                  </Button>
                </Tooltip>
                <Tooltip title={t('narration:regenerate')}>
                  <Button
                    icon={<ReloadOutlined />}
                    onClick={handleRegenerate}
                    loading={regenerating}
                  >
                    {regenerating ? t('narration:regenerating') : t('narration:regenerate')}
                  </Button>
                </Tooltip>
                <Tooltip title={t('narration:preview')}>
                  <Button
                    icon={<PlayCircleOutlined />}
                    onClick={handlePreview}
                    loading={previewLoading}
                  >
                    {previewPlaying ? t('narration:previewing') : t('narration:preview')}
                  </Button>
                </Tooltip>
              </Space>

              <Divider style={{ margin: '12px 0' }} />

              {/* 场景语音选择 / Scene voice selection */}
              <div>
                <Space direction="vertical" style={{ width: '100%' }}>
                  <Space>
                    <SoundOutlined />
                    <Text strong>{t('narration:voice')}</Text>
                    <Text type="secondary" style={{ fontSize: 12 }}>
                      ({currentEngine})
                    </Text>
                  </Space>
                  <Select
                    style={{ width: '100%' }}
                    placeholder={t('narration:voice')}
                    value={selectedSceneId ? sceneVoices[selectedSceneId] : undefined}
                    onChange={(v) => selectedSceneId && setSceneVoice(selectedSceneId, v)}
                    loading={voicesLoading}
                    showSearch
                    optionFilterProp="label"
                    options={voices.map((v) => ({
                      value: v.name,
                      label: `${v.display_name} (${v.lang})`,
                    }))}
                    allowClear
                  />
                </Space>
              </div>
            </Card>
          )}
        </Content>
      </Layout>
    </div>
  )
}

export default NarrationEditor
