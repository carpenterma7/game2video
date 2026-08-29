/**
 * DistributionPanel.tsx - 分发中心（剪映导出 + 平台发布）/ Distribution Center
 *
 * 中文：渲染完成后展示此面板，提供：
 *      1. 导出剪映/CapCut 草稿（让用户在剪映中精修）
 *      2. 一键发布到短视频平台（抖音/B站/YouTube/TikTok/视频号/小红书）
 *      3. 平台合规性检查（时长/大小/分辨率）
 *
 * English: Shown after render completion, provides:
 *          1. Export to JianYing/CapCut draft for further editing
 *          2. Publish to short-video platforms (Douyin/Bilibili/YouTube/TikTok/WeChat/Xiaohongshu)
 *          3. Platform compliance check (duration/size/resolution)
 */

import React, { useEffect, useState } from 'react'
import {
  Card,
  Space,
  Typography,
  Tag,
  Row,
  Col,
  Modal,
  Input,
  Alert,
  Divider,
  Spin,
  message,
  theme,
} from 'antd'
import {
  ScissorOutlined,
  ShareAltOutlined,
  CheckCircleOutlined,
  CloseCircleOutlined,
} from '@ant-design/icons'
import { useAppStore } from '../store/useAppStore'
import { api } from '../services/api'

const { Text, Title, Paragraph } = Typography
const { TextArea } = Input

/** 平台信息 / Platform info */
interface PlatformInfo {
  id: string
  name: string
  name_en: string
  emoji: string
  recommended_resolution: [number, number]
  max_duration_sec: number
  max_file_size_mb: number
  recommended_format: string
  supports_api_upload: boolean
}

/** 合规检查结果 / Compliance check result */
interface ComplianceResult {
  platform: string
  compliant: boolean
  issues: string[]
  warnings: string[]
  spec: PlatformInfo | null
}

interface DistributionPanelProps {
  /** 渲染任务 ID / Render task ID */
  renderId: string
}

/**
 * DistributionPanel - 分发中心 / Distribution Center
 */
const DistributionPanel: React.FC<DistributionPanelProps> = ({ renderId }) => {
  const { lang } = useAppStore()
  const { token } = theme.useToken()
  const [platforms, setPlatforms] = useState<PlatformInfo[]>([])
  const [exporting, setExporting] = useState(false)
  const [publishModalOpen, setPublishModalOpen] = useState(false)
  const [publishPlatform, setPublishPlatform] = useState<PlatformInfo | null>(null)
  const [publishTitle, setPublishTitle] = useState('')
  const [publishDesc, setPublishDesc] = useState('')
  const [publishTags, setPublishTags] = useState('')
  const [compliance, setCompliance] = useState<ComplianceResult | null>(null)
  const [checking, setChecking] = useState(false)

  // 加载平台列表 / Load platforms
  useEffect(() => {
    api.get<{ platforms: PlatformInfo[] }>('/distribution/platforms').then((res: { platforms: PlatformInfo[] }) => {
      setPlatforms(res.platforms)
    }).catch(() => {
      // 静默失败 / Silent fail
    })
  }, [])

  /** 导出剪映草稿 / Export JianYing draft */
  const handleExportJianying = async () => {
    setExporting(true)
    try {
      const result = await api.post<{ draft_dir: string }>('/distribution/jianying/export', {
        render_id: renderId,
        include_audio: true,
        include_subtitle: true,
      })
      message.success(
        lang.startsWith('zh')
          ? `剪映草稿已导出到：${result.draft_dir}`
          : `JianYing draft exported to: ${result.draft_dir}`
      )
    } catch (err) {
      console.error(err)
      message.error(lang.startsWith('zh') ? '导出失败' : 'Export failed')
    } finally {
      setExporting(false)
    }
  }

  /** 打开发布弹窗 / Open publish modal */
  const handleOpenPublish = (platform: PlatformInfo) => {
    setPublishPlatform(platform)
    setPublishTitle('')
    setPublishDesc('')
    setPublishTags('')
    setCompliance(null)
    setPublishModalOpen(true)
    // 自动检查合规性 / Auto check compliance
    checkCompliance(platform.id)
  }

  /** 检查合规性 / Check compliance */
  const checkCompliance = async (platformId: string) => {
    setChecking(true)
    try {
      const result = await api.post<ComplianceResult>('/distribution/check-compliance', {
        platform: platformId,
        render_id: renderId,
      })
      setCompliance(result)
    } catch (err) {
      console.error(err)
    } finally {
      setChecking(false)
    }
  }

  /** 构建发布 URL / Build publish URL */
  const handlePublish = async () => {
    if (!publishPlatform) return
    try {
      const tags = publishTags.split(/[,，\s]+/).filter(Boolean)
      const result = await api.post<{ url: string; prefilled: boolean; instructions: { zh: string; en: string } }>(
        '/distribution/publish',
        {
          platform: publishPlatform.id,
          render_id: renderId,
          title: publishTitle || undefined,
          description: publishDesc || undefined,
          tags: tags.length > 0 ? tags : undefined,
        },
      )
      // 打开发布页 / Open publish page
      window.open(result.url, '_blank')
      // 复制标题描述到剪贴板（抖音/TikTok 不支持预填）/ Copy to clipboard
      if (!result.prefilled) {
        const text = `${publishTitle}\n\n${publishDesc}\n\n${tags.map(t => `#${t}`).join(' ')}`
        navigator.clipboard?.writeText(text)
        message.info(
          lang.startsWith('zh')
            ? '标题/描述已复制到剪贴板，请在发布页粘贴'
            : 'Title/desc copied to clipboard; paste in publish page'
        )
      } else {
        message.success(lang.startsWith('zh') ? '已打开发布页（信息已预填）' : 'Publish page opened with prefill')
      }
      setPublishModalOpen(false)
    } catch (err) {
      console.error(err)
      message.error(lang.startsWith('zh') ? '发布失败' : 'Publish failed')
    }
  }

  return (
    <Card
      title={
        <Space>
          <ShareAltOutlined style={{ color: token.colorPrimary }} />
          <span>{lang.startsWith('zh') ? '🚀 分发中心' : '🚀 Distribution'}</span>
        </Space>
      }
      size="small"
    >
      <Paragraph type="secondary" style={{ fontSize: 12, marginBottom: 16 }}>
        {lang.startsWith('zh')
          ? '将视频分发到剪映精修或直接发布到短视频平台。'
          : 'Export to JianYing for editing or publish directly to short-video platforms.'}
      </Paragraph>

      <Row gutter={[12, 12]}>
        {/* 剪映导出 / JianYing export */}
        <Col xs={24} sm={12}>
          <Card
            size="small"
            hoverable
            onClick={handleExportJianying}
            style={{
              borderColor: '#00b96b',
              cursor: 'pointer',
              opacity: exporting ? 0.6 : 1,
            }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: 12 }}>
              <ScissorOutlined style={{ fontSize: 28, color: '#00b96b' }} />
              <div style={{ flex: 1 }}>
                <Title level={5} style={{ margin: 0 }}>✂️ {lang.startsWith('zh') ? '剪映/CapCut' : 'JianYing/CapCut'}</Title>
                <Text type="secondary" style={{ fontSize: 12 }}>
                  {lang.startsWith('zh') ? '导出草稿，在剪映中精修' : 'Export draft for further editing'}
                </Text>
              </div>
              {exporting && <Spin size="small" />}
            </div>
          </Card>
        </Col>

        {/* 平台发布按钮 / Platform publish buttons */}
        {platforms.map((p) => (
          <Col key={p.id} xs={12} sm={8} md={6}>
            <Card
              size="small"
              hoverable
              onClick={() => handleOpenPublish(p)}
              style={{ textAlign: 'center', cursor: 'pointer' }}
            >
              <div style={{ fontSize: 28, marginBottom: 4 }}>{p.emoji}</div>
              <Text strong style={{ fontSize: 12 }}>
                {lang.startsWith('zh') ? p.name : p.name_en}
              </Text>
              <div>
                <Tag
                  style={{ fontSize: 10, margin: 0 }}
                  color={p.supports_api_upload ? 'green' : 'default'}
                >
                  {p.supports_api_upload ? 'API' : (lang.startsWith('zh') ? '引导' : 'Guide')}
                </Tag>
              </div>
            </Card>
          </Col>
        ))}
      </Row>

      {/* 发布弹窗 / Publish modal */}
      <Modal
        title={
          publishPlatform && (
            <Space>
              <span style={{ fontSize: 20 }}>{publishPlatform.emoji}</span>
              <span>
                {lang.startsWith('zh') ? `发布到 ${publishPlatform.name}` : `Publish to ${publishPlatform.name_en}`}
              </span>
            </Space>
          )
        }
        open={publishModalOpen}
        onCancel={() => setPublishModalOpen(false)}
        onOk={handlePublish}
        okText={lang.startsWith('zh') ? '打开发布页' : 'Open Publish Page'}
        width={560}
      >
        {publishPlatform && (
          <>
            {/* 合规检查结果 / Compliance check result */}
            {checking ? (
              <div style={{ textAlign: 'center', padding: 20 }}>
                <Spin tip={lang.startsWith('zh') ? '检查合规性...' : 'Checking compliance...'} />
              </div>
            ) : compliance ? (
              <Alert
                type={compliance.compliant ? 'success' : 'error'}
                showIcon
                icon={
                  compliance.compliant ? <CheckCircleOutlined /> : <CloseCircleOutlined />
                }
                message={
                  compliance.compliant
                    ? (lang.startsWith('zh') ? '✓ 视频符合平台规格' : '✓ Compliant with platform spec')
                    : (lang.startsWith('zh') ? '✗ 不符合平台规格' : '✗ Not compliant')
                }
                description={
                  <div style={{ fontSize: 12 }}>
                    {compliance.issues.map((issue, i) => (
                      <div key={i} style={{ color: token.colorError }}>⚠️ {issue}</div>
                    ))}
                    {compliance.warnings.map((w, i) => (
                      <div key={`w${i}`} style={{ color: token.colorWarning }}>💡 {w}</div>
                    ))}
                    {compliance.spec && (
                      <div style={{ marginTop: 8, opacity: 0.7 }}>
                        {lang.startsWith('zh') ? '推荐' : 'Recommended'}: {compliance.spec.recommended_resolution[0]}×{compliance.spec.recommended_resolution[1]}, {' '}
                        ≤{compliance.spec.max_duration_sec}s, ≤{compliance.spec.max_file_size_mb}MB
                      </div>
                    )}
                  </div>
                }
                style={{ marginBottom: 16 }}
              />
            ) : null}

            {/* 平台规格提示 / Platform spec hint */}
            <Alert
              type="info"
              showIcon
              message={`${publishPlatform.emoji} ${publishPlatform.recommended_resolution[0]}×${publishPlatform.recommended_resolution[1]} · ≤${publishPlatform.max_duration_sec}s · ≤${publishPlatform.max_file_size_mb}MB`}
              style={{ marginBottom: 16 }}
            />

            {/* 标题 / Title */}
            <div style={{ marginBottom: 12 }}>
              <Text strong>{lang.startsWith('zh') ? '标题' : 'Title'}</Text>
              <Input
                value={publishTitle}
                onChange={(e) => setPublishTitle(e.target.value)}
                placeholder={lang.startsWith('zh') ? '输入视频标题...' : 'Enter video title...'}
                maxLength={100}
                showCount
              />
            </div>

            {/* 描述 / Description */}
            <div style={{ marginBottom: 12 }}>
              <Text strong>{lang.startsWith('zh') ? '描述' : 'Description'}</Text>
              <TextArea
                value={publishDesc}
                onChange={(e) => setPublishDesc(e.target.value)}
                placeholder={lang.startsWith('zh') ? '输入视频描述...' : 'Enter video description...'}
                rows={3}
                maxLength={500}
                showCount
              />
            </div>

            {/* 标签 / Tags */}
            <div style={{ marginBottom: 12 }}>
              <Text strong>{lang.startsWith('zh') ? '标签（逗号分隔）' : 'Tags (comma-separated)'}</Text>
              <Input
                value={publishTags}
                onChange={(e) => setPublishTags(e.target.value)}
                placeholder={lang.startsWith('zh') ? 'AI视频, Godot, 游戏' : 'AI video, Godot, game'}
              />
            </div>

            <Divider style={{ margin: '12px 0' }} />

            <Text type="secondary" style={{ fontSize: 11 }}>
              {publishPlatform.supports_api_upload
                ? (lang.startsWith('zh')
                    ? '💡 此平台支持 API 上传（需配置授权）'
                    : '💡 This platform supports API upload (requires auth)')
                : (lang.startsWith('zh')
                    ? '💡 此平台无公开 API，将打开发布页并复制标题/描述到剪贴板'
                    : '💡 No public API; will open publish page and copy title/desc to clipboard')}
            </Text>
          </>
        )}
      </Modal>
    </Card>
  )
}

export default DistributionPanel
