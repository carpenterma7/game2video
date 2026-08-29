/**
 * BgmLibrary.tsx - BGM 背景音乐库管理页面 / BGM Library Management Page
 *
 * 中文：管理内置和自定义 BGM 背景音乐文件。支持浏览/搜索/播放预览/导入/上传/删除。
 *      内置 BGM 不可删除，自定义 BGM 可导入和删除。
 * English: Manages built-in and custom BGM files. Supports browse/search/preview/import/upload/delete.
 *          Built-in BGM cannot be deleted; custom BGM can be imported and deleted.
 */

import React, { useEffect, useState, useRef } from 'react'
import {
  Card,
  Button,
  Space,
  Tag,
  Table,
  Input,
  Select,
  Statistic,
  Row,
  Col,
  Popconfirm,
  Modal,
  Form,
  Upload,
  Typography,
  Empty,
  message,
  theme,
} from 'antd'
import {
  ImportOutlined,
  UploadOutlined,
  DeleteOutlined,
  ReloadOutlined,
  PlayCircleOutlined,
  PauseCircleOutlined,
  CustomerServiceOutlined,
  SoundOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import {
  listBgm,
  getBgmCategories,
  importCustomBgm,
  uploadBgmFile,
  deleteBgm,
  getBgmFileUrl,
} from '../services/api'
import type { BgmTrack } from '../services/types'

const { Text, Title } = Typography

/**
 * BgmLibrary - BGM 背景音乐库管理页面 / BGM Library management page
 *
 * 中文：提供 BGM 的完整管理界面，包括统计、搜索、播放预览、导入、上传、删除。
 * English: Provides complete BGM management interface: stats, search, preview, import, upload, delete.
 */
const BgmLibrary: React.FC = () => {
  const { t } = useTranslation(['bgm', 'common'])
  const { token } = theme.useToken()

  // BGM 列表状态 / BGM list state
  const [bgmList, setBgmList] = useState<BgmTrack[]>([])
  const [categories, setCategories] = useState<string[]>([])
  const [loading, setLoading] = useState(false)

  // 筛选状态 / Filter state
  const [sourceFilter, setSourceFilter] = useState<string>('all')
  const [categoryFilter, setCategoryFilter] = useState<string | undefined>(undefined)
  const [searchQuery, setSearchQuery] = useState('')

  // 导入弹窗 / Import modal
  const [importModalOpen, setImportModalOpen] = useState(false)
  const [importForm] = Form.useForm()
  const [importing, setImporting] = useState(false)

  // 上传弹窗 / Upload modal
  const [uploadModalOpen, setUploadModalOpen] = useState(false)
  const [uploadForm] = Form.useForm()
  const [uploading, setUploading] = useState(false)
  const [selectedFile, setSelectedFile] = useState<File | null>(null)

  // 音频播放 / Audio playback
  const audioRef = useRef<HTMLAudioElement | null>(null)
  const [playingId, setPlayingId] = useState<string | null>(null)

  // 页面加载时获取数据 / Fetch data on mount
  useEffect(() => {
    fetchBgmList()
    fetchCats()
    // 组件卸载时停止播放 / Stop audio on unmount
    return () => {
      if (audioRef.current) {
        audioRef.current.pause()
        audioRef.current = null
      }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  /** 获取 BGM 列表 / Fetch BGM list */
  const fetchBgmList = async () => {
    setLoading(true)
    try {
      const resp = await listBgm()
      setBgmList(resp.items)
    } catch (err) {
      console.error('[BgmLibrary] 加载 BGM 列表失败 / Failed to load BGM list:', err)
      message.error(t('bgm:messages.loadFailed'))
    } finally {
      setLoading(false)
    }
  }

  /** 获取分类 / Fetch categories */
  const fetchCats = async () => {
    try {
      const resp = await getBgmCategories()
      setCategories(resp.categories)
    } catch (err) {
      console.error('[BgmLibrary] 加载分类失败 / Failed to load categories:', err)
    }
  }

  /** 播放/暂停 BGM / Play/pause BGM */
  const handlePlay = (bgm: BgmTrack) => {
    // 若正在播放同一首，则暂停 / If playing same track, pause
    if (playingId === bgm.id && audioRef.current) {
      audioRef.current.pause()
      setPlayingId(null)
      return
    }
    // 停止当前播放 / Stop current playback
    if (audioRef.current) {
      audioRef.current.pause()
    }
    // 创建新音频播放 / Create new audio playback
    const audio = new Audio(getBgmFileUrl(bgm.id))
    audio.volume = 1.0
    audio.play()
    audio.onended = () => setPlayingId(null)
    audioRef.current = audio
    setPlayingId(bgm.id)
  }

  /** 处理导入 / Handle import */
  const handleImport = async () => {
    try {
      const values = await importForm.validateFields()
      setImporting(true)
      const resp = await importCustomBgm({
        source_path: values.filePath,
        name: values.name || undefined,
        category: values.category || 'general',
        description: values.description || '',
      })
      message.success(t('bgm:messages.importSuccess', { name: resp.bgm.name }))
      setImportModalOpen(false)
      importForm.resetFields()
      fetchBgmList()
      fetchCats()
    } catch (err) {
      if (err && typeof err === 'object' && 'errorFields' in err) return  // 表单校验错误 / Form validation error
      console.error('[BgmLibrary] 导入失败 / Import failed:', err)
      message.error(t('bgm:messages.importFailed'))
    } finally {
      setImporting(false)
    }
  }

  /** 处理上传 / Handle upload */
  const handleUpload = async () => {
    if (!selectedFile) {
      message.warning(t('bgm:upload.selectFile'))
      return
    }
    try {
      const values = await uploadForm.validateFields()
      setUploading(true)
      const resp = await uploadBgmFile(
        selectedFile,
        values.name || undefined,
        values.category || 'general',
        values.description || '',
      )
      message.success(t('bgm:messages.uploadSuccess', { name: resp.bgm.name }))
      setUploadModalOpen(false)
      uploadForm.resetFields()
      setSelectedFile(null)
      fetchBgmList()
      fetchCats()
    } catch (err) {
      if (err && typeof err === 'object' && 'errorFields' in err) return
      console.error('[BgmLibrary] 上传失败 / Upload failed:', err)
      message.error(t('bgm:messages.uploadFailed'))
    } finally {
      setUploading(false)
    }
  }

  /** 处理删除 / Handle delete */
  const handleDelete = async (bgm: BgmTrack) => {
    try {
      await deleteBgm(bgm.id)
      message.success(t('bgm:messages.deleteSuccess', { name: bgm.name }))
      // 若正在播放该 BGM，停止 / Stop playback if deleting current track
      if (playingId === bgm.id && audioRef.current) {
        audioRef.current.pause()
        setPlayingId(null)
      }
      fetchBgmList()
      fetchCats()
    } catch (err) {
      console.error('[BgmLibrary] 删除失败 / Delete failed:', err)
      message.error(t('bgm:messages.deleteFailed'))
    }
  }

  // 筛选后的列表 / Filtered list
  const filteredList = bgmList.filter((bgm) => {
    if (sourceFilter !== 'all' && bgm.source !== sourceFilter) return false
    if (categoryFilter && bgm.category !== categoryFilter) return false
    if (searchQuery) {
      const q = searchQuery.toLowerCase()
      return (
        bgm.name.toLowerCase().includes(q) ||
        (bgm.description || '').toLowerCase().includes(q)
      )
    }
    return true
  })

  // 统计 / Stats
  const builtinCount = bgmList.filter((b) => b.source === 'builtin').length
  const customCount = bgmList.filter((b) => b.source === 'custom').length

  // 分类选项 / Category options
  const categoryOptions = [
    { value: undefined, label: t('bgm:filter.allCategories') },
    ...categories.map((c) => ({ value: c, label: t(`bgm:category.${c}`, { defaultValue: c }) })),
  ]

  // 表格列定义 / Table column definitions
  const columns = [
    {
      title: t('bgm:table.name'),
      dataIndex: 'name',
      key: 'name',
      render: (text: string, record: BgmTrack) => (
        <Space>
          {/* 正在播放时显示动态图标 / Show animated icon when playing */}
          {playingId === record.id && (
            <SoundOutlined style={{ color: token.colorPrimary, animation: 'pulse 1.5s infinite' }} />
          )}
          <Text strong>{text}</Text>
        </Space>
      ),
    },
    {
      title: t('bgm:table.source'),
      dataIndex: 'source',
      key: 'source',
      width: 100,
      render: (source: string) => (
        <Tag color={source === 'builtin' ? 'blue' : 'green'}>
          {t(`bgm:source.${source}`, { defaultValue: source })}
        </Tag>
      ),
    },
    {
      title: t('bgm:table.category'),
      dataIndex: 'category',
      key: 'category',
      width: 100,
      render: (cat: string) => (
        <Tag>{t(`bgm:category.${cat}`, { defaultValue: cat })}</Tag>
      ),
    },
    {
      title: t('bgm:table.format'),
      dataIndex: 'format',
      key: 'format',
      width: 80,
      render: (fmt: string) => <Tag>{fmt.toUpperCase()}</Tag>,
    },
    {
      title: t('bgm:table.description'),
      dataIndex: 'description',
      key: 'description',
      ellipsis: true,
    },
    {
      title: t('bgm:table.actions'),
      key: 'actions',
      width: 140,
      render: (_: unknown, record: BgmTrack) => (
        <Space size="small">
          {/* 试听播放/暂停按钮 / Play/pause preview button */}
          <Button
            type="text"
            size="small"
            icon={
              playingId === record.id ? <PauseCircleOutlined /> : <PlayCircleOutlined />
            }
            onClick={() => handlePlay(record)}
            style={{ color: token.colorPrimary }}
            title={playingId === record.id ? t('bgm:actions.pause') : t('bgm:actions.play')}
          />
          {/* 删除按钮（仅自定义 BGM）/ Delete button (custom BGM only) */}
          {record.source === 'custom' && (
            <Popconfirm
              title={t('bgm:deleteConfirm.title')}
              description={t('bgm:deleteConfirm.message', { name: record.name })}
              onConfirm={() => handleDelete(record)}
              okText={t('common:button.confirm')}
              cancelText={t('common:button.cancel')}
              okButtonProps={{ danger: true }}
            >
              <Button type="text" danger size="small" icon={<DeleteOutlined />} />
            </Popconfirm>
          )}
        </Space>
      ),
    },
  ]

  return (
    <div style={{ padding: 24 }}>
      {/* 标题 / Title */}
      <div style={{ marginBottom: 16 }}>
        <Title level={3} style={{ marginBottom: 4 }}>
          <CustomerServiceOutlined style={{ marginRight: 8, color: token.colorPrimary }} />
          {t('bgm:title')}
        </Title>
        <Text type="secondary">{t('bgm:subtitle')}</Text>
      </div>

      {/* 统计卡片 / Stats cards */}
      <Row gutter={16} style={{ marginBottom: 16 }}>
        <Col span={8}>
          <Card size="small">
            <Statistic title={t('bgm:stats.total')} value={bgmList.length} prefix={<CustomerServiceOutlined />} />
          </Card>
        </Col>
        <Col span={8}>
          <Card size="small">
            <Statistic title={t('bgm:stats.builtin')} value={builtinCount} valueStyle={{ color: '#1677ff' }} />
          </Card>
        </Col>
        <Col span={8}>
          <Card size="small">
            <Statistic title={t('bgm:stats.custom')} value={customCount} valueStyle={{ color: '#52c41a' }} />
          </Card>
        </Col>
      </Row>

      {/* 工具栏 / Toolbar */}
      <Card size="small" style={{ marginBottom: 16 }}>
        <Row gutter={[12, 12]} align="middle">
          <Col flex="auto">
            <Space wrap>
              <Select
                value={sourceFilter}
                onChange={(v) => setSourceFilter(v)}
                style={{ width: 120 }}
                options={[
                  { value: 'all', label: t('bgm:filter.all') },
                  { value: 'builtin', label: t('bgm:filter.builtin') },
                  { value: 'custom', label: t('bgm:filter.custom') },
                ]}
              />
              <Select
                value={categoryFilter}
                onChange={(v) => setCategoryFilter(v)}
                style={{ width: 140 }}
                options={categoryOptions}
              />
              <Input.Search
                placeholder={t('bgm:filter.search')}
                value={searchQuery}
                onChange={(e) => setSearchQuery(e.target.value)}
                style={{ width: 240 }}
                allowClear
              />
            </Space>
          </Col>
          <Col flex="none">
            <Space>
              <Button icon={<ReloadOutlined />} onClick={() => { fetchBgmList(); fetchCats() }}>
                {t('bgm:actions.refresh')}
              </Button>
              <Button icon={<ImportOutlined />} onClick={() => setImportModalOpen(true)}>
                {t('bgm:actions.import')}
              </Button>
              <Button type="primary" icon={<UploadOutlined />} onClick={() => setUploadModalOpen(true)}>
                {t('bgm:actions.upload')}
              </Button>
            </Space>
          </Col>
        </Row>
      </Card>

      {/* BGM 表格 / BGM table */}
      <Card size="small">
        <Table
          columns={columns}
          dataSource={filteredList}
          rowKey="id"
          loading={loading}
          size="small"
          pagination={{ pageSize: 20, showSizeChanger: false }}
          locale={{
            emptyText: (
              <Empty
                image={Empty.PRESENTED_IMAGE_SIMPLE}
                description={t('bgm:empty.description')}
              />
            ),
          }}
        />
      </Card>

      {/* 导入弹窗 / Import modal */}
      <Modal
        title={t('bgm:import.title')}
        open={importModalOpen}
        onOk={handleImport}
        onCancel={() => { setImportModalOpen(false); importForm.resetFields() }}
        confirmLoading={importing}
        okText={t('bgm:import.submit')}
        cancelText={t('bgm:import.cancel')}
      >
        <Form form={importForm} layout="vertical" preserve={false}>
          <Form.Item
            name="filePath"
            label={t('bgm:import.filePath')}
            rules={[{ required: true, message: t('bgm:import.filePath') }]}
          >
            <Input placeholder={t('bgm:import.filePathPlaceholder')} />
          </Form.Item>
          <Form.Item name="name" label={t('bgm:import.name')}>
            <Input placeholder={t('bgm:import.namePlaceholder')} />
          </Form.Item>
          <Form.Item name="category" label={t('bgm:import.category')} initialValue="general">
            <Select
              options={[
                { value: 'general', label: t('bgm:category.general') },
                { value: 'calm', label: t('bgm:category.calm') },
                { value: 'upbeat', label: t('bgm:category.upbeat') },
                { value: 'inspiring', label: t('bgm:category.inspiring') },
                { value: 'emotional', label: t('bgm:category.emotional') },
                { value: 'technology', label: t('bgm:category.technology') },
              ]}
            />
          </Form.Item>
          <Form.Item name="description" label={t('bgm:import.description')}>
            <Input.TextArea placeholder={t('bgm:import.descriptionPlaceholder')} rows={2} />
          </Form.Item>
        </Form>
      </Modal>

      {/* 上传弹窗 / Upload modal */}
      <Modal
        title={t('bgm:upload.title')}
        open={uploadModalOpen}
        onOk={handleUpload}
        onCancel={() => { setUploadModalOpen(false); uploadForm.resetFields(); setSelectedFile(null) }}
        confirmLoading={uploading}
        okText={t('bgm:upload.submit')}
        cancelText={t('bgm:upload.cancel')}
      >
        <Form form={uploadForm} layout="vertical" preserve={false}>
          <Form.Item label={t('bgm:upload.selectFile')} required>
            <Upload
              beforeUpload={(file) => {
                setSelectedFile(file)
                return false  // 阻止自动上传 / Prevent auto upload
              }}
              maxCount={1}
              accept=".mp3,.wav,.ogg,.m4a,.aac,.flac,.opus"
            >
              <Button icon={<UploadOutlined />}>{t('bgm:upload.selectFile')}</Button>
            </Upload>
            {selectedFile && (
              <Text type="secondary" style={{ display: 'block', marginTop: 4 }}>
                {t('bgm:upload.fileSelected', { filename: selectedFile.name })}
              </Text>
            )}
          </Form.Item>
          <Form.Item name="name" label={t('bgm:upload.name')}>
            <Input placeholder={t('bgm:upload.namePlaceholder')} />
          </Form.Item>
          <Form.Item name="category" label={t('bgm:upload.category')} initialValue="general">
            <Select
              options={[
                { value: 'general', label: t('bgm:category.general') },
                { value: 'calm', label: t('bgm:category.calm') },
                { value: 'upbeat', label: t('bgm:category.upbeat') },
                { value: 'inspiring', label: t('bgm:category.inspiring') },
                { value: 'emotional', label: t('bgm:category.emotional') },
                { value: 'technology', label: t('bgm:category.technology') },
              ]}
            />
          </Form.Item>
        </Form>
      </Modal>
    </div>
  )
}

export default BgmLibrary
