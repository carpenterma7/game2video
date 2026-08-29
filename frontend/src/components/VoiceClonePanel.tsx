/**
 * VoiceClonePanel.tsx - 语音克隆面板 / Voice Cloning Panel
 *
 * 中文：零样本语音克隆面板，允许用户：
 *      1. 上传参考音频（5-30s）创建克隆音色
 *      2. 查看/管理已克隆的音色
 *      3. 检测克隆后端（CosyVoice 2）状态
 *
 * English: Zero-shot voice cloning panel, allows users to:
 *          1. Upload reference audio (5-30s) to create cloned voice
 *          2. View/manage cloned voices
 *          3. Detect cloning backend (CosyVoice 2) status
 */

import React, { useEffect, useState } from 'react'
import {
  Card,
  Button,
  Space,
  Typography,
  Tag,
  List,
  Upload,
  Modal,
  Input,
  Alert,
  Empty,
  Spin,
  message,
  Popconfirm,
  Tooltip,
  theme,
} from 'antd'
import {
  DeleteOutlined,
  UploadOutlined,
  SoundOutlined,
  CheckCircleOutlined,
  WarningOutlined,
  PlusOutlined,
  ReloadOutlined,
} from '@ant-design/icons'
import type { UploadFile } from 'antd'
import { useAppStore } from '../store/useAppStore'
import { api } from '../services/api'

const { Text } = Typography

/** 克隆音色信息 / Cloned voice info */
interface ClonedVoice {
  voice_id: string
  voice_name: string
  description: string
  ref_audio_path: string
  duration_sec: number
  size_mb: number
  created_at: string
}

/** 后端状态 / Backend status */
interface CloneBackendStatus {
  available: boolean
  backend: string
  model_path: string
  device: string
  details: string
  voices_count?: number
}

interface VoiceClonePanelProps {
  /** 可选：紧凑模式（嵌入其他页面）/ Optional: compact mode */
  compact?: boolean
}

/**
 * VoiceClonePanel - 语音克隆面板 / Voice Cloning Panel
 */
const VoiceClonePanel: React.FC<VoiceClonePanelProps> = ({ compact = false }) => {
  const { lang } = useAppStore()
  const { token } = theme.useToken()
  const [voices, setVoices] = useState<ClonedVoice[]>([])
  const [status, setStatus] = useState<CloneBackendStatus | null>(null)
  const [loading, setLoading] = useState(false)
  const [uploadModalOpen, setUploadModalOpen] = useState(false)
  const [uploadFile, setUploadFile] = useState<File | null>(null)
  const [voiceName, setVoiceName] = useState('')
  const [voiceDesc, setVoiceDesc] = useState('')
  const [uploading, setUploading] = useState(false)

  /** 加载数据 / Load data */
  const loadData = async () => {
    setLoading(true)
    try {
      const [voicesRes, statusRes] = await Promise.all([
        api.get<{ voices: ClonedVoice[]; total: number }>('/voice-clone/voices'),
        api.get<CloneBackendStatus>('/voice-clone/status'),
      ])
      setVoices(voicesRes.voices)
      setStatus(statusRes)
    } catch (err) {
      console.error(err)
    } finally {
      setLoading(false)
    }
  }

  useEffect(() => {
    loadData()
  }, [])

  /** 处理文件选择 / Handle file selection */
  const handleFileSelect = (file: File) => {
    const validTypes = ['.wav', '.mp3', '.flac', '.ogg', '.m4a']
    const ext = '.' + file.name.split('.').pop()?.toLowerCase()
    if (!validTypes.includes(ext)) {
      message.error(
        lang.startsWith('zh')
          ? `不支持的格式：${ext}（支持 ${validTypes.join(', ')}）`
          : `Unsupported: ${ext} (supported: ${validTypes.join(', ')})`
      )
      return false
    }
    // 大小校验（20MB）/ Size check
    if (file.size > 20 * 1024 * 1024) {
      message.error(lang.startsWith('zh') ? '文件过大（限 20MB）' : 'File too large (limit 20MB)')
      return false
    }
    setUploadFile(file)
    // 自动填充名称 / Auto-fill name
    if (!voiceName) {
      const baseName = file.name.replace(/\.[^.]+$/, '')
      setVoiceName(baseName)
    }
    return false  // 阻止 antd 自动上传 / Prevent auto-upload
  }

  /** 上传创建克隆音色 / Upload to create cloned voice */
  const handleUpload = async () => {
    if (!uploadFile) {
      message.warning(lang.startsWith('zh') ? '请先选择参考音频' : 'Please select reference audio')
      return
    }
    if (!voiceName.trim()) {
      message.warning(lang.startsWith('zh') ? '请输入音色名称' : 'Please enter voice name')
      return
    }

    setUploading(true)
    try {
      const formData = new FormData()
      formData.append('file', uploadFile)
      formData.append('voice_name', voiceName.trim())
      formData.append('description', voiceDesc.trim())

      // 中文：api.post 不支持 FormData，用原生 fetch 直接调用
      // English: api.post doesn't support FormData; use native fetch
      const API_BASE = (import.meta as any).env?.VITE_API_BASE || '/api'
      const response = await fetch(`${API_BASE}/voice-clone/voices`, {
        method: 'POST',
        body: formData,
      })
      if (!response.ok) {
        const errData = await response.json().catch(() => ({ detail: 'Upload failed' }))
        throw new Error(typeof errData.detail === 'string' ? errData.detail : 'Upload failed')
      }

      message.success(
        lang.startsWith('zh') ? '✓ 克隆音色创建成功' : '✓ Cloned voice created'
      )
      setUploadModalOpen(false)
      setUploadFile(null)
      setVoiceName('')
      setVoiceDesc('')
      loadData()
    } catch (err: any) {
      const msg = err?.message || (lang.startsWith('zh') ? '上传失败' : 'Upload failed')
      message.error(msg)
    } finally {
      setUploading(false)
    }
  }

  /** 删除克隆音色 / Delete cloned voice */
  const handleDelete = async (voiceId: string) => {
    try {
      await api.delete(`/voice-clone/voices/${voiceId}`)
      message.success(lang.startsWith('zh') ? '已删除' : 'Deleted')
      loadData()
    } catch (err) {
      console.error(err)
    }
  }

  /** 格式化时间 / Format time */
  const formatTime = (iso: string) => {
    try {
      const d = new Date(iso)
      return `${d.getMonth() + 1}-${d.getDate()} ${d.getHours()}:${String(d.getMinutes()).padStart(2, '0')}`
    } catch {
      return iso
    }
  }

  return (
    <Card
      title={
        <Space>
          <SoundOutlined style={{ color: token.colorPrimary }} />
          <span>{lang.startsWith('zh') ? '🎤 语音克隆' : '🎤 Voice Cloning'}</span>
        </Space>
      }
      size={compact ? 'small' : 'default'}
      extra={
        <Space>
          <Tooltip title={lang.startsWith('zh') ? '刷新' : 'Refresh'}>
            <Button size="small" type="text" icon={<ReloadOutlined />} onClick={loadData} loading={loading} />
          </Tooltip>
          <Button
            size="small"
            type="primary"
            icon={<PlusOutlined />}
            onClick={() => setUploadModalOpen(true)}
          >
            {lang.startsWith('zh') ? '上传参考音频' : 'Upload Reference'}
          </Button>
        </Space>
      }
    >
      {/* 后端状态 / Backend status */}
      {status && (
        <Alert
          type={status.available ? 'success' : 'warning'}
          showIcon
          icon={status.available ? <CheckCircleOutlined /> : <WarningOutlined />}
          message={
            status.available
              ? `${status.backend.toUpperCase()} ${lang.startsWith('zh') ? '已就绪' : 'ready'} (${status.device})`
              : (lang.startsWith('zh') ? '克隆后端未安装' : 'Cloning backend not installed')
          }
          description={
            <Text type="secondary" style={{ fontSize: 12 }}>
              {status.details}
            </Text>
          }
          style={{ marginBottom: 16 }}
        />
      )}

      {/* 已克隆音色列表 / Cloned voices list */}
      <Spin spinning={loading}>
        {voices.length === 0 ? (
          <Empty
            description={
              <Text type="secondary">
                {lang.startsWith('zh')
                  ? '还没有克隆音色，上传一段 5-30 秒的参考音频开始'
                  : 'No cloned voices yet. Upload a 5-30s reference audio to start'}
              </Text>
            }
          >
            <Button type="primary" icon={<PlusOutlined />} onClick={() => setUploadModalOpen(true)}>
              {lang.startsWith('zh') ? '创建第一个音色' : 'Create First Voice'}
            </Button>
          </Empty>
        ) : (
          <List
            dataSource={voices}
            renderItem={(voice) => (
              <List.Item
                actions={[
                  <Popconfirm
                    key="delete"
                    title={lang.startsWith('zh') ? '确认删除？' : 'Confirm delete?'}
                    onConfirm={() => handleDelete(voice.voice_id)}
                  >
                    <Button size="small" danger icon={<DeleteOutlined />}>
                      {lang.startsWith('zh') ? '删除' : 'Delete'}
                    </Button>
                  </Popconfirm>,
                ]}
              >
                <List.Item.Meta
                  avatar={
                    <div
                      style={{
                        width: 40,
                        height: 40,
                        borderRadius: '50%',
                        background: `linear-gradient(135deg, ${token.colorPrimary}, ${token.colorSuccess})`,
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        fontSize: 18,
                        color: '#fff',
                      }}
                    >
                      🎤
                    </div>
                  }
                  title={
                    <Space>
                      <Text strong>{voice.voice_name}</Text>
                      <Tag color="purple" style={{ fontSize: 10 }}>
                        {voice.duration_sec.toFixed(1)}s
                      </Tag>
                      <Tag style={{ fontSize: 10 }}>{voice.size_mb}MB</Tag>
                    </Space>
                  }
                  description={
                    <div>
                      {voice.description && (
                        <Text type="secondary" style={{ fontSize: 12 }}>
                          {voice.description}
                        </Text>
                      )}
                      <div>
                        <Text type="secondary" style={{ fontSize: 11 }}>
                          {formatTime(voice.created_at)} · {voice.voice_id}
                        </Text>
                      </div>
                    </div>
                  }
                />
              </List.Item>
            )}
          />
        )}
      </Spin>

      {/* 上传弹窗 / Upload modal */}
      <Modal
        title={lang.startsWith('zh') ? '🎤 创建克隆音色' : '🎤 Create Cloned Voice'}
        open={uploadModalOpen}
        onCancel={() => {
          setUploadModalOpen(false)
          setUploadFile(null)
          setVoiceName('')
          setVoiceDesc('')
        }}
        onOk={handleUpload}
        confirmLoading={uploading}
        okText={lang.startsWith('zh') ? '创建' : 'Create'}
        width={520}
      >
        <Alert
          type="info"
          showIcon
          message={lang.startsWith('zh') ? '参考音频要求' : 'Reference Audio Requirements'}
          description={
            <ul style={{ margin: 0, paddingLeft: 20, fontSize: 12 }}>
              <li>{lang.startsWith('zh') ? '时长：5-30 秒（建议 10-20 秒）' : 'Duration: 5-30s (10-20s recommended)'}</li>
              <li>{lang.startsWith('zh') ? '单一说话人，清晰无背景噪声' : 'Single speaker, clear, no background noise'}</li>
              <li>{lang.startsWith('zh') ? '格式：WAV / MP3 / FLAC / OGG / M4A' : 'Format: WAV / MP3 / FLAC / OGG / M4A'}</li>
              <li>{lang.startsWith('zh') ? '大小：≤ 20MB' : 'Size: ≤ 20MB'}</li>
            </ul>
          }
          style={{ marginBottom: 16 }}
        />

        {/* 文件选择 / File picker */}
        <div style={{ marginBottom: 12 }}>
          <Text strong>{lang.startsWith('zh') ? '参考音频' : 'Reference Audio'} *</Text>
          <Upload.Dragger
            accept=".wav,.mp3,.flac,.ogg,.m4a"
            maxCount={1}
            beforeUpload={handleFileSelect}
            fileList={uploadFile ? [{
              uid: '-1',
              name: uploadFile.name,
              size: uploadFile.size,
              type: uploadFile.type,
            } as UploadFile] : []}
            onRemove={() => setUploadFile(null)}
          >
            <p style={{ fontSize: 32, margin: '8px 0' }}>
              <UploadOutlined />
            </p>
            <p style={{ margin: '4px 0' }}>
              {lang.startsWith('zh') ? '点击或拖拽音频文件到此处' : 'Click or drag audio file here'}
            </p>
            <p style={{ fontSize: 11, color: token.colorTextTertiary, margin: 0 }}>
              WAV / MP3 / FLAC / OGG / M4A
            </p>
          </Upload.Dragger>
        </div>

        {/* 音色名称 / Voice name */}
        <div style={{ marginBottom: 12 }}>
          <Text strong>{lang.startsWith('zh') ? '音色名称' : 'Voice Name'} *</Text>
          <Input
            value={voiceName}
            onChange={(e) => setVoiceName(e.target.value)}
            placeholder={lang.startsWith('zh') ? '例如：我的声音、旁白君' : 'e.g., My Voice, Narrator'}
            maxLength={30}
          />
        </div>

        {/* 描述 / Description */}
        <div style={{ marginBottom: 12 }}>
          <Text strong>{lang.startsWith('zh') ? '描述（可选）' : 'Description (optional)'}</Text>
          <Input
            value={voiceDesc}
            onChange={(e) => setVoiceDesc(e.target.value)}
            placeholder={lang.startsWith('zh') ? '例如：男声、低沉、适合解说' : 'e.g., Male, deep, suitable for narration'}
            maxLength={100}
          />
        </div>
      </Modal>
    </Card>
  )
}

export default VoiceClonePanel
