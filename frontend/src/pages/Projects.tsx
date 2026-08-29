/**
 * Projects.tsx - 项目管理页面 / Project Management Page
 *
 * 中文：展示项目列表（分页、搜索），支持查看详情（含渲染任务）、重新生成、删除。
 * English: Shows project list (paginated, searchable); supports view detail (with renders), regenerate, delete.
 */

import React, { useEffect, useState, useCallback } from 'react'
import {
  Card,
  Table,
  Input,
  Button,
  Space,
  Typography,
  Modal,
  Tag,
  Empty,
  message,
  Tooltip,
  List,
  Descriptions,
} from 'antd'
import {
  SearchOutlined,
  DeleteOutlined,
  EyeOutlined,
  ReloadOutlined,
  PlayCircleOutlined,
  SoundOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useNavigate } from 'react-router-dom'
import { api } from '../services/api'
import type {
  Project,
  Render,
  PaginatedResponse,
  ProjectStatus,
} from '../services/types'

const { Text, Title } = Typography

/** 项目状态 → 标签颜色 / Project status → tag color */
const STATUS_COLORS: Record<ProjectStatus, string> = {
  draft: 'default',
  active: 'processing',
  generated: 'success',
  archived: 'warning',
}

/**
 * Projects - 项目管理页面 / Project management page
 *
 * 中文：分页加载项目列表，提供搜索、查看详情、重新生成、删除操作。
 * English: Paginated project list with search, view detail, regenerate, delete actions.
 */
const Projects: React.FC = () => {
  const { t } = useTranslation(['projects', 'common'])
  const navigate = useNavigate()

  // ===== 列表状态 / List state =====
  const [projects, setProjects] = useState<Project[]>([])
  const [total, setTotal] = useState(0)
  const [page, setPage] = useState(1)
  const [pageSize, setPageSize] = useState(10)
  const [loading, setLoading] = useState(false)
  const [searchText, setSearchText] = useState('')

  // ===== 详情弹窗 / Detail modal =====
  const [detailOpen, setDetailOpen] = useState(false)
  const [detailProject, setDetailProject] = useState<Project | null>(null)
  const [detailRenders, setDetailRenders] = useState<Render[]>([])
  const [detailLoading, setDetailLoading] = useState(false)

  // ===== 加载项目列表 / Load project list =====
  const loadProjects = useCallback(async () => {
    setLoading(true)
    try {
      const res = await api.get<PaginatedResponse<Project>>('/projects', {
        page,
        page_size: pageSize,
      })
      // 前端搜索过滤（后端无搜索接口）/ Frontend search filter (no backend search)
      let items = res.items
      if (searchText) {
        const q = searchText.toLowerCase()
        items = items.filter((p) => p.name.toLowerCase().includes(q))
      }
      setProjects(items)
      setTotal(searchText ? items.length : res.total)
    } catch (err) {
      console.error('加载项目失败 / Load projects failed:', err)
      message.error(t('projects:empty'))
    } finally {
      setLoading(false)
    }
  }, [page, pageSize, searchText, t])

  useEffect(() => {
    loadProjects()
  }, [loadProjects])

  /** 删除项目 / Delete project */
  const handleDelete = (project: Project) => {
    Modal.confirm({
      title: t('common:button.delete'),
      content: t('projects:deleteConfirm', { name: project.name }),
      okText: t('common:button.confirm'),
      cancelText: t('common:button.cancel'),
      okButtonProps: { danger: true },
      onOk: async () => {
        try {
          await api.delete(`/projects/${project.id}`)
          message.success(t('projects:deleteSuccess'))
          // 重新加载 / Reload
          loadProjects()
        } catch (err) {
          console.error('删除失败 / Delete failed:', err)
          message.error(t('common:button.delete'))
        }
      },
    })
  }

  /** 重新生成（跳转 Home 带预填）/ Regenerate (navigate to Home with prefill) */
  const handleRegenerate = (project: Project) => {
    const params = new URLSearchParams()
    if (project.prompt) params.set('prompt', project.prompt)
    if (project.template_id) params.set('template', project.template_id)
    navigate(`/?${params.toString()}`)
  }

  /** 查看详情 / View detail */
  const handleViewDetail = async (project: Project) => {
    setDetailProject(project)
    setDetailOpen(true)
    setDetailRenders([])
    setDetailLoading(true)
    try {
      const res = await api.get<PaginatedResponse<Render>>(
        `/projects/${project.id}/renders`,
        { page: 1, page_size: 50 },
      )
      setDetailRenders(res.items)
    } catch (err) {
      console.error('加载渲染任务失败 / Load renders failed:', err)
    } finally {
      setDetailLoading(false)
    }
  }

  /** 格式化时间 / Format datetime */
  const formatTime = (iso: string) => {
    try {
      return new Date(iso).toLocaleString()
    } catch {
      return iso
    }
  }

  /** 表格列定义 / Table columns */
  const columns = [
    {
      title: t('projects:name'),
      dataIndex: 'name',
      key: 'name',
      ellipsis: true,
    },
    {
      title: t('projects:template'),
      dataIndex: 'template_id',
      key: 'template_id',
      width: 180,
      render: (v: string | null) => v || <Text type="secondary">-</Text>,
    },
    {
      title: t('projects:status'),
      dataIndex: 'status',
      key: 'status',
      width: 100,
      render: (status: ProjectStatus) => (
        <Tag color={STATUS_COLORS[status]}>
          {t(`projects:statusMap.${status}`)}
        </Tag>
      ),
    },
    {
      title: t('projects:createdAt'),
      dataIndex: 'created_at',
      key: 'created_at',
      width: 180,
      render: (v: string) => formatTime(v),
    },
    {
      title: t('projects:actions'),
      key: 'actions',
      width: 200,
      render: (_: unknown, record: Project) => (
        <Space>
          <Tooltip title={t('projects:viewDetail')}>
            <Button size="small" icon={<EyeOutlined />} onClick={() => handleViewDetail(record)} />
          </Tooltip>
          <Tooltip title={t('projects:recreate')}>
            <Button size="small" icon={<ReloadOutlined />} onClick={() => handleRegenerate(record)} />
          </Tooltip>
          <Tooltip title={t('projects:delete')}>
            <Button
              size="small"
              danger
              icon={<DeleteOutlined />}
              onClick={() => handleDelete(record)}
            />
          </Tooltip>
        </Space>
      ),
    },
  ]

  return (
    <div style={{ maxWidth: 1100, margin: '0 auto' }}>
      {/* 标题与搜索 / Title & search */}
      <Card style={{ marginBottom: 16 }}>
        <Space style={{ width: '100%', justifyContent: 'space-between' }}>
          <Title level={4} style={{ margin: 0 }}>
            {t('projects:title')}
          </Title>
          <Input
            placeholder={t('projects:search')}
            prefix={<SearchOutlined />}
            value={searchText}
            onChange={(e) => {
              setSearchText(e.target.value)
              setPage(1)
            }}
            allowClear
            style={{ width: 240 }}
          />
        </Space>
      </Card>

      {/* 项目表格 / Project table */}
      <Card>
        <Table
          columns={columns}
          dataSource={projects}
          rowKey="id"
          loading={loading}
          locale={{ emptyText: <Empty description={t('projects:empty')} /> }}
          pagination={{
            current: page,
            pageSize,
            total,
            showSizeChanger: true,
            showTotal: (tot) => t('projects:total', { total: tot }),
            onChange: (p, ps) => {
              setPage(p)
              setPageSize(ps)
            },
          }}
        />
      </Card>

      {/* 详情弹窗 / Detail modal */}
      <Modal
        title={t('projects:viewDetail')}
        open={detailOpen}
        onCancel={() => setDetailOpen(false)}
        footer={null}
        width={700}
      >
        {detailProject && (
          <>
            <Descriptions column={1} bordered size="small" style={{ marginBottom: 16 }}>
              <Descriptions.Item label={t('projects:name')}>
                {detailProject.name}
              </Descriptions.Item>
              <Descriptions.Item label={t('projects:template')}>
                {detailProject.template_id || '-'}
              </Descriptions.Item>
              <Descriptions.Item label={t('projects:status')}>
                <Tag color={STATUS_COLORS[detailProject.status]}>
                  {t(`projects:statusMap.${detailProject.status}`)}
                </Tag>
              </Descriptions.Item>
              <Descriptions.Item label={t('projects:createdAt')}>
                {formatTime(detailProject.created_at)}
              </Descriptions.Item>
              <Descriptions.Item label={t('projects:prompt')}>
                {detailProject.prompt}
              </Descriptions.Item>
            </Descriptions>

            {/* 旁白编辑入口 / Narration editor entry */}
            {detailProject.content_graph && (
              <div style={{ marginBottom: 16 }}>
                <Button
                  type="default"
                  icon={<SoundOutlined />}
                  onClick={() => {
                    setDetailOpen(false)
                    navigate(`/projects/${detailProject.id}/narration`)
                  }}
                >
                  {t('projects:editNarration')}
                </Button>
              </div>
            )}

            {/* 渲染任务列表 / Render list */}
            <Title level={5}>{t('projects:rendersTitle')}</Title>
            <List
              loading={detailLoading}
              dataSource={detailRenders}
              locale={{ emptyText: <Empty description={t('projects:noRenders')} /> }}
              renderItem={(render) => (
                <List.Item
                  actions={[
                    <Tag key="status" color={render.status === 'done' ? 'green' : render.status === 'failed' ? 'red' : 'blue'}>
                      {render.status}
                    </Tag>,
                    render.play_url && (
                      <Button
                        key="play"
                        size="small"
                        icon={<PlayCircleOutlined />}
                        onClick={() => window.open(render.play_url!, '_blank')}
                      >
                        {t('common:button.play')}
                      </Button>
                    ),
                  ].filter(Boolean)}
                >
                  <List.Item.Meta
                    title={`${t('common:status.queued')}: ${render.id.slice(0, 8)}...`}
                    description={
                      <Space size="small">
                        <Text type="secondary">{formatTime(render.created_at)}</Text>
                        {render.cost_cny > 0 && (
                          <Text type="secondary">
                            {t('home:cost')}: ¥{render.cost_cny.toFixed(2)}
                          </Text>
                        )}
                      </Space>
                    }
                  />
                </List.Item>
              )}
            />
          </>
        )}
      </Modal>
    </div>
  )
}

export default Projects
