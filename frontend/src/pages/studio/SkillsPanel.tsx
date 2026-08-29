/**
 * SkillsPanel.tsx - Studio 技能面板 / Studio Skills Panel
 *
 * 中文：展示全部 Skill（内置 + 自定义，按分类分组）+ 创建自定义 Skill + 删除自定义 Skill
 *      + 项目级启用/禁用（每个 Skill 一个 Switch，opt-out 模式：默认全启用，关闭加入 disabled）。
 *      技能列表为全局共享（本地 state）；启用/禁用配置为项目级（useStudioStore.skillConfigDraft）。
 * English: Lists all Skills (builtin + custom, grouped by category) + create custom Skill
 *          + delete custom Skill + project-level enable/disable (one Switch per skill,
 *          opt-out model: all enabled by default, toggling off adds to disabled).
 *          Skill list is global (local state); enable/disable config is project-scoped
 *          (useStudioStore.skillConfigDraft).
 */

import React, { useEffect, useState, useCallback, useMemo } from 'react'
import {
  Card,
  Button,
  Collapse,
  Tag,
  Space,
  Typography,
  Modal,
  Form,
  Input,
  AutoComplete,
  Empty,
  Spin,
  Switch,
  Tooltip,
  Alert,
  Drawer,
  Descriptions,
  message,
  theme,
} from 'antd'
import {
  PlusOutlined,
  ReloadOutlined,
  DeleteOutlined,
  ThunderboltOutlined,
  SaveOutlined,
  EyeOutlined,
  CopyOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { listSkills, createSkill, deleteSkill } from '../../services/api'
import { useStudioStore } from '../../store/useStudioStore'
import type { Skill, SkillListResponse, CreateSkillRequest } from '../../services/types'

const { Text } = Typography
const { TextArea } = Input

/**
 * SkillsPanel - Studio 技能面板 / Studio skills panel
 *
 * 中文：技能列表按分类折叠展示，支持创建/删除自定义技能，以及项目级启用/禁用。
 * English: Skill list grouped by category via Collapse, supports creating/deleting custom
 *          skills and project-level enable/disable.
 */
const SkillsPanel: React.FC = () => {
  const { t } = useTranslation(['studio', 'common'])
  // 主题 token / Theme token（适配亮暗模式）
  const { token } = theme.useToken()
  // 全局技能列表（本地 state）/ Global skill list (local state)
  const [data, setData] = useState<SkillListResponse | null>(null)
  const [loading, setLoading] = useState(false)
  const [modalOpen, setModalOpen] = useState(false)
  const [submitting, setSubmitting] = useState(false)
  const [saving, setSaving] = useState(false)
  const [form] = Form.useForm()
  // 详情 Drawer：当前查看的技能 / Detail Drawer: skill being viewed
  const [detailSkill, setDetailSkill] = useState<Skill | null>(null)

  // 项目级技能配置（store）/ Project-level skill config (store)
  const { currentProject, skillConfigDraft, setSkillConfigDraft, saveDrafts } = useStudioStore()

  /** 拉取技能列表 / Fetch skill list */
  const reload = useCallback(async () => {
    setLoading(true)
    try {
      const res = await listSkills()
      setData(res)
    } catch (err) {
      console.error('拉取技能列表失败 / Fetch skills failed:', err)
    } finally {
      setLoading(false)
    }
  }, [])

  // 初始加载 / Load on mount
  useEffect(() => {
    reload()
  }, [reload])

  /** 现有分类列表（用于 AutoComplete 建议）/ Existing categories (for AutoComplete) */
  const categoryOptions = data
    ? Object.keys(data.by_category).map((c) => ({ value: c }))
    : []

  /** 当前禁用名单 / Current disabled list */
  const disabledList = skillConfigDraft.disabled || []

  /** 判断技能是否启用 / Whether a skill is enabled */
  const isSkillEnabled = (name: string) => !disabledList.includes(name)

  /** 切换单个技能启用/禁用 / Toggle a single skill */
  const toggleSkill = (name: string, checked: boolean) => {
    const disabled = new Set(disabledList)
    if (checked) disabled.delete(name)
    else disabled.add(name)
    setSkillConfigDraft({ ...skillConfigDraft, disabled: [...disabled] })
  }

  /** 全部启用 / Enable all */
  const handleEnableAll = () => {
    setSkillConfigDraft({ ...skillConfigDraft, disabled: [] })
  }

  /** 全部禁用 / Disable all */
  const handleDisableAll = () => {
    const allNames = data ? data.skills.map((s) => s.name) : []
    setSkillConfigDraft({ ...skillConfigDraft, disabled: allNames })
  }

  /** 已保存的禁用名单（用于 dirty 判定）/ Saved disabled list (for dirty detection) */
  const savedDisabled = useMemo(() => {
    if (!currentProject?.skill_config) return [] as string[]
    try {
      const parsed = JSON.parse(currentProject.skill_config)
      return (parsed.disabled || []) as string[]
    } catch {
      return [] as string[]
    }
  }, [currentProject?.skill_config])

  /** 配置是否有未保存改动 / Whether config has unsaved changes */
  const isDirty = useMemo(() => {
    const cur = JSON.stringify([...disabledList].sort())
    const sav = JSON.stringify([...savedDisabled].sort())
    return cur !== sav
  }, [disabledList, savedDisabled])

  /** 保存技能配置到项目 / Save skill config to project */
  const handleSaveConfig = async () => {
    setSaving(true)
    try {
      await saveDrafts()
      message.success(t('studio:skills.configSaved'))
    } catch (err) {
      console.error('保存技能配置失败 / Save skill config failed:', err)
    } finally {
      setSaving(false)
    }
  }

  /** 提交创建自定义技能 / Submit create custom skill */
  const handleCreate = async () => {
    try {
      const values = await form.validateFields()
      setSubmitting(true)

      // 解析 parameters JSON（空则省略）/ Parse parameters JSON (omit if empty)
      let parameters: Record<string, unknown> | undefined
      const rawParams = (values.parameters || '').trim()
      if (rawParams) {
        try {
          parameters = JSON.parse(rawParams)
        } catch {
          message.error(t('studio:skills.parametersInvalid'))
          setSubmitting(false)
          return
        }
      }

      // 构造请求 / Build request
      const req: CreateSkillRequest = {
        name: values.name.trim(),
        description: values.description.trim(),
        category: values.category?.trim() || undefined,
        parameters,
        gdscript_example: values.gdscript_example?.trim() || undefined,
      }

      await createSkill(req)
      message.success(t('studio:skills.created'))
      setModalOpen(false)
      form.resetFields()
      await reload()
    } catch (err) {
      // validateFields 失败会抛出，忽略表单校验错误 / Ignore form validation errors
      if (err && typeof err === 'object' && 'errorFields' in err) return
      console.error('创建技能失败 / Create skill failed:', err)
      message.error(t('studio:skills.created'))
    } finally {
      setSubmitting(false)
    }
  }

  /** 删除自定义技能 / Delete custom skill */
  const handleDelete = (skill: Skill) => {
    Modal.confirm({
      title: t('studio:skills.deleteConfirm'),
      content: skill.name,
      okType: 'danger',
      onOk: async () => {
        try {
          await deleteSkill(skill.name)
          message.success(t('studio:skills.deleted'))
          await reload()
        } catch (err) {
          console.error('删除技能失败 / Delete skill failed:', err)
          message.error(t('studio:skills.deleted'))
        }
      },
    })
  }

  /** 基于现有技能创建自定义技能 / Create custom skill based on existing one */
  const handleCreateFromExisting = (skill: Skill) => {
    // 关闭 Drawer / Close Drawer
    setDetailSkill(null)
    // 预填表单 / Pre-fill form with existing skill's data
    form.setFieldsValue({
      name: `${skill.name}_copy`,
      description: skill.description,
      category: skill.category,
      parameters: skill.parameters ? JSON.stringify(skill.parameters, null, 2) : '',
      gdscript_example: skill.gdscript_example || '',
    })
    setModalOpen(true)
  }

  /** 渲染单个技能行（含项目级启用开关）/ Render a single skill row (with project-level switch) */
  const renderSkillRow = (skill: Skill) => {
    const enabled = isSkillEnabled(skill.name)
    return (
      <div
        key={skill.name}
        style={{
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'space-between',
          padding: '8px 4px',
          borderBottom: `1px solid ${token.colorBorderSecondary}`,
          opacity: currentProject ? (enabled ? 1 : 0.55) : 1,
        }}
      >
        <div style={{ flex: 1, minWidth: 0 }}>
          <Space size={8} wrap>
            {/* 项目级启用开关（无选中项目时禁用）/ Project-level switch (disabled when no project) */}
            {currentProject && (
              <Tooltip title={enabled ? t('studio:skills.enabled') : t('studio:skills.disabled')}>
                <Switch
                  size="small"
                  checked={enabled}
                  onChange={(checked) => toggleSkill(skill.name, checked)}
                />
              </Tooltip>
            )}
            <Text strong>{skill.name}</Text>
            <Tag color={skill.is_custom ? 'blue' : 'default'}>
              {skill.is_custom ? t('studio:skills.custom') : t('studio:skills.builtin')}
            </Tag>
          </Space>
          {skill.description && (
            <div>
              <Text type="secondary" style={{ fontSize: 12 }}>
                {skill.description}
              </Text>
            </div>
          )}
        </div>
        <Space size={4}>
          {/* 查看详情按钮 / View detail button */}
          <Button
            size="small"
            type="text"
            icon={<EyeOutlined />}
            onClick={() => setDetailSkill(skill)}
          >
            {t('studio:skills.viewDetail')}
          </Button>
          {/* 删除按钮（仅自定义技能）/ Delete button (custom skills only) */}
          {skill.is_custom && (
            <Button
              size="small"
              danger
              type="text"
              icon={<DeleteOutlined />}
              onClick={() => handleDelete(skill)}
            />
          )}
        </Space>
      </div>
    )
  }

  /** Collapse 面板项 / Collapse panel items */
  const collapseItems = data
    ? Object.entries(data.by_category).map(([category, skills]) => ({
        key: category,
        label: (
          <Space size={8}>
            <ThunderboltOutlined />
            <Text strong>{category || t('studio:skills.category')}</Text>
            <Tag>{skills.length}</Tag>
          </Space>
        ),
        children: <div>{skills.map(renderSkillRow)}</div>,
      }))
    : []

  return (
    <div>
      {/* 操作栏 / Action bar */}
      <Space style={{ marginBottom: 12 }} wrap>
        <Button type="primary" icon={<PlusOutlined />} onClick={() => setModalOpen(true)}>
          {t('studio:skills.createCustom')}
        </Button>
        <Button icon={<ReloadOutlined />} onClick={reload} loading={loading}>
          {t('common:button.refresh')}
        </Button>
      </Space>

      {/* 项目级启用/禁用配置栏 / Project-level enable/disable config bar */}
      {currentProject ? (
        <Card size="small" style={{ marginBottom: 12, borderRadius: 8 }} styles={{ body: { padding: 12 } }}>
          <Space style={{ marginBottom: 4 }} wrap>
            <Text strong>{t('studio:skills.enableDisable')}</Text>
            {isDirty && <Tag color="orange">{t('studio:skills.configDirty')}</Tag>}
          </Space>
          <div style={{ marginBottom: 8 }}>
            <Text type="secondary" style={{ fontSize: 12 }}>
              {t('studio:skills.enableDisableHint')}
            </Text>
          </div>
          <Space wrap>
            <Button size="small" onClick={handleEnableAll}>
              {t('studio:skills.enableAll')}
            </Button>
            <Button size="small" onClick={handleDisableAll}>
              {t('studio:skills.disableAll')}
            </Button>
            <Button
              size="small"
              type="primary"
              icon={<SaveOutlined />}
              onClick={handleSaveConfig}
              loading={saving}
              disabled={!isDirty}
            >
              {t('studio:skills.saveConfig')}
            </Button>
          </Space>
        </Card>
      ) : (
        <Alert
          type="info"
          showIcon
          message={t('studio:skills.selectProjectFirst')}
          style={{ marginBottom: 12, borderRadius: 8 }}
        />
      )}

      {/* 技能列表（按分类折叠）/ Skill list (grouped by category) */}
      <Card size="small" style={{ borderRadius: 8 }}>
        <Spin spinning={loading}>
          {data && data.total > 0 ? (
            <Collapse items={collapseItems} ghost size="small" />
          ) : (
            <Empty description={t('studio:skills.empty')} />
          )}
        </Spin>
      </Card>

      {/* 创建自定义技能 Modal / Create custom skill modal */}
      <Modal
        title={t('studio:skills.createModalTitle')}
        open={modalOpen}
        onOk={handleCreate}
        onCancel={() => {
          setModalOpen(false)
          form.resetFields()
        }}
        confirmLoading={submitting}
        okText={t('studio:skills.create')}
        cancelText={t('common:button.cancel')}
      >
        <Form form={form} layout="vertical">
          <Form.Item
            name="name"
            label={t('studio:skills.name')}
            rules={[{ required: true, message: t('studio:skills.nameRequired') }]}
          >
            <Input placeholder={t('studio:skills.name')} />
          </Form.Item>
          <Form.Item
            name="description"
            label={t('studio:skills.description')}
            rules={[{ required: true, message: t('studio:skills.descRequired') }]}
          >
            <TextArea rows={3} placeholder={t('studio:skills.description')} />
          </Form.Item>
          <Form.Item name="category" label={t('studio:skills.category')}>
            <AutoComplete
              options={categoryOptions}
              filterOption={(input, option) =>
                (option?.value ?? '').toLowerCase().includes(input.toLowerCase())
              }
            >
              <Input placeholder={t('studio:skills.category')} />
            </AutoComplete>
          </Form.Item>
          <Form.Item name="parameters" label={t('studio:skills.parameters')}>
            <TextArea
              rows={3}
              placeholder={t('studio:skills.parametersPlaceholder')}
            />
          </Form.Item>
          <Form.Item name="gdscript_example" label={t('studio:skills.gdscriptExample')}>
            <TextArea rows={3} placeholder={t('studio:skills.gdscriptPlaceholder')} />
          </Form.Item>
        </Form>
      </Modal>

      {/* 技能详情 Drawer / Skill detail Drawer */}
      <Drawer
        title={
          <Space>
            <ThunderboltOutlined />
            {detailSkill?.name}
          </Space>
        }
        open={!!detailSkill}
        onClose={() => setDetailSkill(null)}
        width={560}
        extra={
          <Button
            type="primary"
            icon={<CopyOutlined />}
            onClick={() => detailSkill && handleCreateFromExisting(detailSkill)}
          >
            {t('studio:skills.createFromExisting')}
          </Button>
        }
      >
        {detailSkill && (
          <Descriptions column={1} bordered size="small">
            <Descriptions.Item label={t('studio:skills.name')}>
              <Text strong>{detailSkill.name}</Text>
            </Descriptions.Item>
            <Descriptions.Item label={t('studio:skills.category')}>
              <Tag>{detailSkill.category}</Tag>
              <Tag color={detailSkill.is_custom ? 'blue' : 'default'}>
                {detailSkill.is_custom ? t('studio:skills.custom') : t('studio:skills.builtin')}
              </Tag>
            </Descriptions.Item>
            <Descriptions.Item label={t('studio:skills.description')}>
              {detailSkill.description}
            </Descriptions.Item>
            <Descriptions.Item label={t('studio:skills.parameters')}>
              <pre style={{ margin: 0, fontSize: 12, whiteSpace: 'pre-wrap' }}>
                {detailSkill.parameters
                  ? JSON.stringify(detailSkill.parameters, null, 2)
                  : '-'}
              </pre>
            </Descriptions.Item>
            <Descriptions.Item label={t('studio:skills.gdscriptExample')}>
              {detailSkill.gdscript_example ? (
                <pre
                  style={{
                    margin: 0,
                    fontSize: 12,
                    whiteSpace: 'pre-wrap',
                    background: '#1e1e1e',
                    color: '#e0e0e0',
                    padding: 8,
                    borderRadius: 4,
                  }}
                >
                  {detailSkill.gdscript_example}
                </pre>
              ) : (
                <Text type="secondary">-</Text>
              )}
            </Descriptions.Item>
          </Descriptions>
        )}
      </Drawer>
    </div>
  )
}

export default SkillsPanel
