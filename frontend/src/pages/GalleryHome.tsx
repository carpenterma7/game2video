/**
 * GalleryHome.tsx - 作品 Gallery 首页 / Gallery Home Page
 *
 * 中文：无选中项目时显示的首页。包含三个区块：
 *      1. Hero 区：品牌 slogan + 快速开始按钮
 *      2. 灵感模板区：8 个模板卡片，点击进入创作
 *      3. 最近作品区：用户已完成的项目瀑布流
 * English: Home page shown when no project selected. Three sections:
 *          1. Hero: brand slogan + quick-start buttons
 *          2. Inspiration templates: 8 template cards, click to create
 *          3. Recent works: user's finished projects as masonry grid
 */

import React from 'react'
import {
  Card,
  Button,
  Row,
  Col,
  Typography,
  Space,
  Tag,
  Empty,
  Tooltip,
  Statistic,
  Divider,
  theme,
} from 'antd'
import {
  ThunderboltOutlined,
  RocketOutlined,
  PlusOutlined,
  PlayCircleOutlined,
  VideoCameraOutlined,
  ApiOutlined,
  AppstoreOutlined,
  SoundOutlined,
  ControlOutlined,
  CustomerServiceOutlined,
  ClockCircleOutlined,
  CopyOutlined,
} from '@ant-design/icons'
import { useAppStore } from '../store/useAppStore'
import { useStudioStore } from '../store/useStudioStore'
import { useNavigate } from 'react-router-dom'

const { Title, Text, Paragraph } = Typography

/** 模板类目对应的颜色 / Category to color mapping */
const CATEGORY_COLORS: Record<string, string> = {
  education: 'blue',
  dataviz: 'green',
  marketing: 'orange',
  story: 'purple',
  nature: 'cyan',
  city: 'geekblue',
  festival: 'magenta',
  process: 'gold',
}

/** 格式化时间 / Format relative time */
function formatRelative(iso: string, lang: string): string {
  try {
    const d = new Date(iso)
    const now = Date.now()
    const diff = now - d.getTime()
    const minutes = Math.floor(diff / 60000)
    const hours = Math.floor(diff / 3600000)
    const days = Math.floor(diff / 86400000)
    if (lang.startsWith('zh')) {
      if (minutes < 1) return '刚刚'
      if (minutes < 60) return `${minutes} 分钟前`
      if (hours < 24) return `${hours} 小时前`
      if (days < 30) return `${days} 天前`
      return `${Math.floor(days / 30)} 个月前`
    } else {
      if (minutes < 1) return 'just now'
      if (minutes < 60) return `${minutes}m ago`
      if (hours < 24) return `${hours}h ago`
      if (days < 30) return `${days}d ago`
      return `${Math.floor(days / 30)}mo ago`
    }
  } catch {
    return iso
  }
}

/** 根据模板 ID 返回 emoji 占位 / Emoji placeholder by template id */
function templateEmoji(id: string): string {
  const map: Record<string, string> = {
    education: '🎓',
    dataviz: '📊',
    marketing: '📈',
    story: '📖',
    nature: '🌿',
    city: '🏙️',
    festival: '🎉',
    process: '⚙️',
  }
  for (const [k, v] of Object.entries(map)) {
    if (id.toLowerCase().includes(k)) return v
  }
  return '🎬'
}

interface GalleryHomeProps {
  /** 中文：新建项目回调 / New project callback */
  onNewProject: () => void
}

/**
 * GalleryHome - 作品 Gallery 首页 / Gallery home page
 *
 * 中文：用户未选中项目时看到的首页，提供"快速开始"与"灵感来源"。
 * English: Home page when no project is selected; offers quick start and inspiration.
 */
const GalleryHome: React.FC<GalleryHomeProps> = ({ onNewProject }) => {
  const { lang, themeMode } = useAppStore()
  const { token } = theme.useToken()
  const navigate = useNavigate()
  const { templates, projects } = useStudioStore()

  return (
    <div style={{ maxWidth: 1200, margin: '0 auto' }}>
      {/* ===== Hero 区 / Hero section ===== */}
      <Card
        style={{
          marginBottom: 24,
          background: `linear-gradient(135deg, ${token.colorPrimary} 0%, ${
            themeMode === 'dark' ? '#1a1a2e' : '#f0e6ff'
          } 100%)`,
          border: 'none',
        }}
        styles={{ body: { padding: '40px 32px' } }}
      >
        <div style={{ textAlign: 'center' }}>
          <div style={{ fontSize: 48, marginBottom: 16 }}>🎬🎮</div>
          <Title level={2} style={{ color: '#fff', marginBottom: 8, textShadow: '0 2px 8px rgba(0,0,0,0.3)' }}>
            {lang.startsWith('zh') ? '一句话生成视频 + 游戏' : 'One Sentence → Video + Game'}
          </Title>
          <Paragraph
            style={{
              color: 'rgba(255, 255, 255, 0.9)',
              fontSize: 16,
              maxWidth: 600,
              margin: '0 auto 24px',
            }}
          >
            {lang.startsWith('zh')
              ? '用 LLM 生成 Godot 代码驱动游戏引擎，同一份代码零边际成本同时输出视频和可交互游戏。'
              : 'LLM-generated Godot code drives the engine — one codebase outputs both video AND interactive game at zero marginal cost.'}
          </Paragraph>
          <Space size="large" wrap>
            <Button
              type="primary"
              size="large"
              icon={<ThunderboltOutlined />}
              onClick={onNewProject}
              style={{
                height: 48,
                fontSize: 16,
                background: '#fff',
                color: token.colorPrimary,
                border: 'none',
                boxShadow: '0 4px 16px rgba(0,0,0,0.2)',
              }}
            >
              {lang.startsWith('zh') ? '立即开始创作' : 'Start Creating'}
            </Button>
            <Button
              size="large"
              ghost
              icon={<PlayCircleOutlined />}
              onClick={() => window.open('https://github.com/game2video/game2video#readme', '_blank')}
              style={{
                height: 48,
                fontSize: 16,
                color: '#fff',
                borderColor: 'rgba(255,255,255,0.6)',
              }}
            >
              {lang.startsWith('zh') ? '查看演示' : 'Watch Demo'}
            </Button>
          </Space>
        </div>

        {/* 统计指标 / Stats */}
        <Row gutter={16} style={{ marginTop: 32 }}>
          <Col span={6}>
            <Statistic
              title={<span style={{ color: 'rgba(255,255,255,0.7)' }}>{lang.startsWith('zh') ? '模板' : 'Templates'}</span>}
              value={templates.length || 8}
              valueStyle={{ color: '#fff' }}
            />
          </Col>
          <Col span={6}>
            <Statistic
              title={<span style={{ color: 'rgba(255,255,255,0.7)' }}>{lang.startsWith('zh') ? '我的项目' : 'My Projects'}</span>}
              value={projects.length}
              valueStyle={{ color: '#fff' }}
            />
          </Col>
          <Col span={6}>
            <Statistic
              title={<span style={{ color: 'rgba(255,255,255,0.7)' }}>{lang.startsWith('zh') ? '输出模式' : 'Output Modes'}</span>}
              value={2}
              valueStyle={{ color: '#fff' }}
              suffix={lang.startsWith('zh') ? '（视频+游戏）' : '(V+G)'}
            />
          </Col>
          <Col span={6}>
            <Statistic
              title={<span style={{ color: 'rgba(255,255,255,0.7)' }}>{lang.startsWith('zh') ? '成本优势' : 'Cost Saving'}</span>}
              value={95}
              valueStyle={{ color: '#fff' }}
              suffix="% vs Sora"
            />
          </Col>
        </Row>
      </Card>

      {/* ===== 灵感模板区 / Template inspiration ===== */}
      <div style={{ marginBottom: 16, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <Title level={4} style={{ margin: 0 }}>
          <Space>
            <AppstoreOutlined style={{ color: token.colorPrimary }} />
            {lang.startsWith('zh') ? '🎨 从模板开始' : '🎨 Start from Template'}
          </Space>
        </Title>
        <Text type="secondary">
          {lang.startsWith('zh') ? '点击任意模板快速创建项目' : 'Click any template to create a project'}
        </Text>
      </div>

      <Row gutter={[16, 16]} style={{ marginBottom: 32 }}>
        {templates.slice(0, 8).map((tp) => (
          <Col key={tp.id} xs={12} sm={8} md={6}>
            <Card
              hoverable
              onClick={onNewProject}
              style={{
                height: '100%',
                transition: 'all 0.3s',
                cursor: 'pointer',
              }}
              styles={{ body: { padding: 20, textAlign: 'center' } }}
            >
              <div style={{ fontSize: 40, marginBottom: 8 }}>{templateEmoji(tp.id)}</div>
              <Title level={5} style={{ marginBottom: 4 }}>
                {tp.name}
              </Title>
              <Text type="secondary" style={{ fontSize: 12 }}>
                {tp.description}
              </Text>
              <div style={{ marginTop: 8 }}>
                <Tag color={CATEGORY_COLORS[tp.category] || 'default'}>{tp.category}</Tag>
                <Tag>{tp.default_duration || 30}s</Tag>
              </div>
            </Card>
          </Col>
        ))}
        {templates.length === 0 && (
          <Col span={24}>
            <Card>
              <Empty description={lang.startsWith('zh') ? '加载模板中...' : 'Loading templates...'} />
            </Card>
          </Col>
        )}
      </Row>

      {/* ===== 最近作品区 / Recent works ===== */}
      <div style={{ marginBottom: 16, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <Title level={4} style={{ margin: 0 }}>
          <Space>
            <VideoCameraOutlined style={{ color: token.colorSuccess }} />
            {lang.startsWith('zh') ? '📂 最近作品' : '📂 Recent Works'}
          </Space>
        </Title>
      </div>

      {projects.length === 0 ? (
        <Card>
          <Empty
            description={
              <Space direction="vertical">
                <Text type="secondary">
                  {lang.startsWith('zh') ? '还没有作品，立即创建第一个吧！' : 'No works yet. Create your first one!'}
                </Text>
                <Button type="primary" icon={<PlusOutlined />} onClick={onNewProject}>
                  {lang.startsWith('zh') ? '新建项目' : 'New Project'}
                </Button>
              </Space>
            }
          />
        </Card>
      ) : (
        <Row gutter={[16, 16]}>
          {projects.slice(0, 12).map((p) => (
            <Col key={p.id} xs={24} sm={12} md={8} lg={6}>
              <Card
                hoverable
                size="small"
                onClick={() => navigate(`/studio/${p.id}`)}
                actions={[
                  <Tooltip
                    key="open"
                    title={lang.startsWith('zh') ? '打开项目' : 'Open'}
                  >
                    <PlayCircleOutlined onClick={() => navigate(`/studio/${p.id}`)} />
                  </Tooltip>,
                  <Tooltip
                    key="copy"
                    title={lang.startsWith('zh') ? '复制 prompt' : 'Copy prompt'}
                  >
                    <CopyOutlined
                      onClick={(e) => {
                        e.stopPropagation()
                        navigator.clipboard?.writeText(p.prompt || '')
                      }}
                    />
                  </Tooltip>,
                ]}
              >
                {/* 缩略图占位（根据 prompt 首 char）/ Thumbnail placeholder */}
                <div
                  style={{
                    height: 120,
                    background: `linear-gradient(135deg, ${token.colorPrimaryBg} 0%, ${token.colorPrimaryBorder} 100%)`,
                    display: 'flex',
                    alignItems: 'center',
                    justifyContent: 'center',
                    fontSize: 32,
                    margin: -12,
                    marginBottom: 0,
                    borderRadius: '8px 8px 0 0',
                  }}
                >
                  {templateEmoji(p.template_id || '')}
                </div>
                <div style={{ padding: '8px 0 0' }}>
                  <Text strong ellipsis style={{ display: 'block' }}>
                    {p.name}
                  </Text>
                  <Text type="secondary" ellipsis style={{ fontSize: 12, display: 'block' }}>
                    {p.prompt?.slice(0, 50)}{(p.prompt?.length || 0) > 50 ? '...' : ''}
                  </Text>
                  <div style={{ marginTop: 4, display: 'flex', gap: 4, flexWrap: 'wrap' }}>
                    {p.template_id && <Tag style={{ fontSize: 10 }}>{p.template_id.split('/')[0]}</Tag>}
                    <Tag style={{ fontSize: 10 }}>
                      <ClockCircleOutlined /> {formatRelative(p.created_at, lang)}
                    </Tag>
                  </div>
                </div>
              </Card>
            </Col>
          ))}
        </Row>
      )}

      {/* ===== 快速入口 / Quick links ===== */}
      <Divider style={{ margin: '32px 0 16px' }} />
      <Title level={5}>
        <Space>
          <RocketOutlined />
          {lang.startsWith('zh') ? '🚀 快速入口' : '🚀 Quick Links'}
        </Space>
      </Title>
      <Row gutter={[12, 12]}>
        <Col xs={12} sm={8} md={4}>
          <Button block icon={<ApiOutlined />} onClick={() => navigate('/ai-model')}>
            {lang.startsWith('zh') ? 'AI 模型' : 'AI Model'}
          </Button>
        </Col>
        <Col xs={12} sm={8} md={4}>
          <Button block icon={<SoundOutlined />} onClick={() => navigate('/voice')}>
            {lang.startsWith('zh') ? '语音合成' : 'Voice'}
          </Button>
        </Col>
        <Col xs={12} sm={8} md={4}>
          <Button block icon={<ControlOutlined />} onClick={() => navigate('/runtime')}>
            {lang.startsWith('zh') ? '运行时' : 'Runtime'}
          </Button>
        </Col>
        <Col xs={12} sm={8} md={4}>
          <Button block icon={<AppstoreOutlined />} onClick={() => navigate('/materials')}>
            {lang.startsWith('zh') ? '素材库' : 'Materials'}
          </Button>
        </Col>
        <Col xs={12} sm={8} md={4}>
          <Button block icon={<CustomerServiceOutlined />} onClick={() => navigate('/bgm-library')}>
            {lang.startsWith('zh') ? 'BGM 库' : 'BGM Library'}
          </Button>
        </Col>
        <Col xs={12} sm={8} md={4}>
          <Button block icon={<PlusOutlined />} type="dashed" onClick={onNewProject}>
            {lang.startsWith('zh') ? '新建项目' : 'New'}
          </Button>
        </Col>
      </Row>
    </div>
  )
}

export default GalleryHome
