/**
 * StudioProjectList.tsx - Studio 项目列表面板 / Studio Project List Panel
 *
 * 中文：展示项目列表（搜索 + 新建），每项一行显示项目名 + 维度 Tag + 创建时间。
 *      选中项蓝色左边框 + 浅蓝背景。新建项目 Modal 含名称/需求/故事线/维度。
 *      原 Sider 包裹已移除——本组件现作为面板嵌入 AppLayout 侧边栏上部。
 * English: Shows project list (search + new), each row: name + dimension tag + created time.
 *          Selected item: blue left border + light blue bg. New project modal: name/prompt/story/dimension.
 *          Former Sider wrapper removed—this component is now a panel embedded in AppLayout's sidebar top.
 */

import React, { useState, useMemo } from 'react'
import {
  Input,
  Button,
  List,
  Tag,
  Modal,
  Form,
  Radio,
  Typography,
  Empty,
  Spin,
  Tooltip,
  Space,
  message,
  theme,
} from 'antd'
import {
  PlusOutlined,
  SearchOutlined,
  DeleteOutlined,
  CopyOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useNavigate } from 'react-router-dom'
import { useStudioStore } from '../../store/useStudioStore'
import type { Project, Dimension, CreateProjectRequest } from '../../services/types'

const { Text } = Typography

/** 格式化时间 / Format datetime */
function formatTime(iso: string): string {
  try {
    const d = new Date(iso)
    // 紧凑显示 MM-DD HH:mm / Compact MM-DD HH:mm
    const mm = String(d.getMonth() + 1).padStart(2, '0')
    const dd = String(d.getDate()).padStart(2, '0')
    const hh = String(d.getHours()).padStart(2, '0')
    const mi = String(d.getMinutes()).padStart(2, '0')
    return `${mm}-${dd} ${hh}:${mi}`
  } catch {
    return iso
  }
}

/**
 * StudioProjectList - 项目列表面板 / Project list panel
 *
 * 中文：嵌入 AppLayout 侧边栏上部。直接从 useStudioStore 读取数据，
 *      选中项目时导航到 /studio/:projectId。
 * English: Embedded in AppLayout's sidebar top. Reads data directly from useStudioStore,
 *          navigates to /studio/:projectId on selection.
 */
const StudioProjectList: React.FC = () => {
  const { t } = useTranslation(['studio', 'common'])
  const navigate = useNavigate()
  const { token } = theme.useToken()
  const {
    projects,
    projectsLoading,
    currentProject,
    createProject,
    copyProject,
    deleteProject,
    selectProject,
  } = useStudioStore()

  // 搜索 / Search
  const [searchText, setSearchText] = useState('')
  // 新建项目 Modal / New project modal
  const [modalOpen, setModalOpen] = useState(false)
  const [submitting, setSubmitting] = useState(false)
  const [form] = Form.useForm()
  // 监听维度选择值，动态显示 3D/2D 说明 / Watch dimension value to show dynamic hint
  const dimensionValue = Form.useWatch('dimension', form)

  // 前端过滤 / Frontend filter
  const filteredProjects = useMemo(() => {
    if (!searchText) return projects
    const q = searchText.toLowerCase()
    return projects.filter((p) => p.name.toLowerCase().includes(q))
  }, [projects, searchText])

  /** 提交新建项目 / Submit new project */
  const handleSubmit = async () => {
    try {
      const values = await form.validateFields()
      setSubmitting(true)
      const req: CreateProjectRequest = {
        name: values.name,
        // prompt 后端要求非空，用户留空时用项目名兜底 / Backend requires non-empty; fallback to name
        prompt: values.prompt?.trim() || values.name,
        dimension: values.dimension as Dimension,
      }
      await createProject(req)
      message.success(t('studio:newProjectModal.create'))
      setModalOpen(false)
      form.resetFields()
    } catch (err) {
      // validateFields 失败不提示 / Skip on validation error
      if (err && typeof err === 'object' && 'errorFields' in err) return
      console.error('创建项目失败 / Create project failed:', err)
      message.error(t('studio:newProjectModal.create'))
    } finally {
      setSubmitting(false)
    }
  }

  /** 删除项目 / Delete project */
  const handleDelete = (e: React.MouseEvent, project: Project) => {
    e.stopPropagation() // 阻止冒泡触发选中 / Stop propagation to avoid selection
    Modal.confirm({
      title: t('common:button.delete'),
      content: t('studio:projectList.deleteConfirm'),
      okText: t('common:button.confirm'),
      cancelText: t('common:button.cancel'),
      okButtonProps: { danger: true },
      onOk: async () => {
        try {
          await deleteProject(project.id)
          message.success(t('common:button.delete'))
        } catch (err) {
          console.error('删除项目失败 / Delete project failed:', err)
          message.error(t('common:button.delete'))
        }
      },
    })
  }

  /** 复制项目 / Copy project */
  const handleCopy = async (e: React.MouseEvent, project: Project) => {
    e.stopPropagation() // 阻止冒泡触发选中 / Stop propagation to avoid selection
    try {
      const newId = await copyProject(project.id)
      message.success(t('studio:projectList.copySuccess'))
      // 导航到新项目 / Navigate to new project
      navigate(`/studio/${newId}`)
    } catch (err) {
      console.error('复制项目失败 / Copy project failed:', err)
      message.error(t('studio:projectList.copySuccess'))
    }
  }

  /** 选中项目 / Select project */
  const handleSelect = (id: string) => {
    selectProject(id)
    // 中文：导航到 /studio/:projectId，让 URL 与选中状态同步
    // English: Navigate to /studio/:projectId to sync URL with selection
    navigate(`/studio/${id}`)
  }

  return (
    // 中文：flex 纵向布局，搜索+新建固定在顶部，列表可滚动
    // English: flex column layout, search+new fixed at top, list scrollable
    <div style={{ display: 'flex', flexDirection: 'column', height: '100%', minWidth: 0 }}>
      {/* 顶部搜索 + 新建 / Top search + new */}
      <div
        style={{
          padding: '8px 12px',
          flex: 'none',
          background: token.colorBgContainer,
        }}
      >
        <Space direction="vertical" style={{ width: '100%' }} size={6}>
          <Input
            placeholder={t('studio:projectList.search')}
            prefix={<SearchOutlined style={{ color: token.colorTextTertiary }} />}
            value={searchText}
            onChange={(e) => setSearchText(e.target.value)}
            allowClear
            size="small"
          />
          <Button
            type="primary"
            block
            icon={<PlusOutlined />}
            size="small"
            onClick={() => setModalOpen(true)}
          >
            {t('studio:projectList.newProject')}
          </Button>
        </Space>
      </div>

      {/* 项目列表 / Project list */}
      <Spin spinning={projectsLoading} style={{ flex: 1, overflow: 'auto' }}>
        {filteredProjects.length === 0 && !projectsLoading ? (
          <div style={{ padding: 24 }}>
            <Empty
              image={Empty.PRESENTED_IMAGE_SIMPLE}
              description={t('studio:projectList.empty')}
            />
          </div>
        ) : (
          <List
            dataSource={filteredProjects}
            locale={{ emptyText: <Empty description={t('studio:projectList.empty')} /> }}
            renderItem={(project) => {
              const isSelected = project.id === currentProject?.id
              return (
                <List.Item
                  key={project.id}
                  onClick={() => handleSelect(project.id)}
                  style={{
                    padding: '8px 12px',
                    cursor: 'pointer',
                    borderLeft: isSelected
                      ? `3px solid ${token.colorPrimary}`
                      : '3px solid transparent',
                    background: isSelected ? token.colorPrimaryBg : undefined,
                    transition: 'background 0.2s',
                  }}
                >
                  <div style={{ width: '100%', minWidth: 0 }}>
                    {/* 第一行：项目名 + 维度 + 删除 / Row 1: name + dimension + delete */}
                    <div style={{ display: 'flex', alignItems: 'center', gap: 6 }}>
                      <Text
                        strong={isSelected}
                        ellipsis
                        style={{ flex: 1, minWidth: 0, fontSize: 13 }}
                      >
                        {project.name}
                      </Text>
                      {project.dimension && (
                        <Tag
                          color={project.dimension === '3d' ? 'blue' : 'green'}
                          style={{ fontSize: 10, margin: 0, lineHeight: '16px', padding: '0 4px' }}
                        >
                          {project.dimension === '3d'
                            ? t('studio:projectList.dimension3d')
                            : t('studio:projectList.dimension2d')}
                        </Tag>
                      )}
                      <Tooltip title={t('studio:projectList.copy')}>
                        <Space
                          size={2}
                          style={{ cursor: 'pointer', color: token.colorTextTertiary, fontSize: 12 }}
                          onClick={(e) => handleCopy(e, project)}
                        >
                          <CopyOutlined />
                          <span>{t('studio:projectList.copy')}</span>
                        </Space>
                      </Tooltip>
                      <Tooltip title={t('common:button.delete')}>
                        <DeleteOutlined
                          style={{ color: token.colorTextTertiary, fontSize: 12 }}
                          onClick={(e) => handleDelete(e, project)}
                        />
                      </Tooltip>
                    </div>
                    {/* 第二行：创建时间 / Row 2: created time */}
                    <Text type="secondary" style={{ fontSize: 11 }}>
                      {formatTime(project.created_at)}
                    </Text>
                  </div>
                </List.Item>
              )
            }}
          />
        )}
      </Spin>

      {/* 新建项目 Modal / New project modal */}
      <Modal
        title={t('studio:newProjectModal.title')}
        open={modalOpen}
        onCancel={() => setModalOpen(false)}
        onOk={handleSubmit}
        confirmLoading={submitting}
        okText={t('studio:newProjectModal.create')}
        cancelText={t('common:button.cancel')}
        width={560}
      >
        <Form form={form} layout="vertical" initialValues={{ dimension: '3d' as Dimension }}>
          <Form.Item
            name="name"
            label={t('studio:newProjectModal.name')}
            rules={[{ required: true, message: t('studio:newProjectModal.name') }]}
          >
            <Input placeholder={t('studio:newProjectModal.namePlaceholder')} maxLength={200} />
          </Form.Item>
          <Form.Item
            name="prompt"
            label={
              <span>
                {t('studio:newProjectModal.prompt')}
                <Text type="secondary" style={{ fontSize: 12, marginLeft: 4 }}>
                  {t('studio:newProjectModal.promptOptional')}
                </Text>
              </span>
            }
          >
            <Input.TextArea
              placeholder={t('studio:newProjectModal.promptPlaceholder')}
              autoSize={{ minRows: 2, maxRows: 4 }}
            />
          </Form.Item>
          <Form.Item name="dimension" label={t('studio:newProjectModal.dimension')}>
            <Radio.Group>
              <Radio value="3d">{t('studio:projectList.dimension3d')}</Radio>
              <Radio value="2d">{t('studio:projectList.dimension2d')}</Radio>
            </Radio.Group>
            {/* 维度说明文字（动态切换）/ Dimension hint (dynamic) */}
            <div style={{ marginTop: 8 }}>
              <Text type="secondary" style={{ fontSize: 12 }}>
                {dimensionValue === '3d'
                  ? t('studio:newProjectModal.dimensionHint3d')
                  : t('studio:newProjectModal.dimensionHint2d')}
              </Text>
            </div>
          </Form.Item>
        </Form>
      </Modal>
    </div>
  )
}

export default StudioProjectList
