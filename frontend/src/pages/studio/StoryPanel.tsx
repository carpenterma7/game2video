/**
 * StoryPanel.tsx - Studio 故事线面板 / Studio Story Panel
 *
 * 中文：步骤 3 面板，双模式（2 选 1）：
 *   模式 A 自定义故事线：TextArea 编辑 + 导入文件 + 资产需求预览（Pass 1）。支持 @Name 引用素材。
 *   模式 B LLM 生成故事线：输入故事描述，由 LLM 生成故事线，含 LLM 信息与日志终端。
 *   防抖 800ms 自动保存。
 * English: Step 3 panel, dual-mode (choose one):
 *   Mode A Custom storyline: TextArea editing + import file + asset requirement preview (Pass 1). Supports @Name.
 *   Mode B LLM generated storyline: input description, LLM generates storyline, with LLM info and log shell.
 *   Debounced 800ms autosave.
 */

import React, { useEffect, useRef, useState, useCallback } from 'react'
import {
  Input,
  Button,
  Space,
  Typography,
  Alert,
  Modal,
  Table,
  Tag,
  Descriptions,
  Spin,
  Radio,
  Card,
  InputNumber,
  Row,
  Col,
  Form,
  message,
  theme,
} from 'antd'
import { ImportOutlined, EyeOutlined, RobotOutlined, ThunderboltOutlined, CheckOutlined, ReloadOutlined, SettingOutlined } from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useStudioStore } from '../../store/useStudioStore'
import { previewRequirements, createLlmTask } from '../../services/api'
import { subscribeLlmTask } from '../../services/sse'
import LlmLogShell from '../../components/LlmLogShell'
import type { PreviewRequirementsResponse, LlmLogEvent } from '../../services/types'

const { TextArea } = Input
const { Text, Paragraph } = Typography

/** 获取当前语言映射到后端 lang 参数 / Map frontend lang to backend lang */
function getBackendLang(): string {
  const saved = localStorage.getItem('g2v-lang')
  if (saved === 'en-US') return 'en'
  return 'zh' // 默认中文 / Default Chinese
}

/**
 * StoryPanel - Studio 故事线面板 / Studio story panel
 */
const StoryPanel: React.FC = () => {
  const { t } = useTranslation(['studio', 'common'])
  const { token } = theme.useToken()
  const {
    currentProject,
    storyDraft,
    setStoryDraft,
    templateIdDraft,
    dimensionDraft,
    saveDrafts,
    llmRolesDraft,
    globalMapping,
    availableProviders,
    storyOptionsDraft,
    setStoryOptionsDraft,
  } = useStudioStore()

  // 模式切换：custom=自定义，llm=LLM 生成 / Mode switch
  const [mode, setMode] = useState<'custom' | 'llm'>('custom')

  // 预览状态 / Preview state
  const [previewOpen, setPreviewOpen] = useState(false)
  const [previewLoading, setPreviewLoading] = useState(false)
  const [previewData, setPreviewData] = useState<PreviewRequirementsResponse | null>(null)
  const fileInputRef = useRef<HTMLInputElement>(null)

  // LLM 生成状态 / LLM generation state
  const [llmDescription, setLlmDescription] = useState('')
  const [logs, setLogs] = useState<LlmLogEvent[]>([])
  const [running, setRunning] = useState(false)
  const [done, setDone] = useState(false)
  const [success, setSuccess] = useState(false)
  // LLM 生成的故事线（待用户确认）/ LLM generated story (awaiting user confirmation)
  const [generatedStory, setGeneratedStory] = useState('')
  const [saving, setSaving] = useState(false)
  const cleanupRef = useRef<(() => void) | null>(null)

  /** 防抖自动保存（仅 custom 模式）/ Debounced autosave (custom mode only) */
  useEffect(() => {
    if (storyDraft === undefined || mode !== 'custom') return
    const timer = setTimeout(async () => {
      try {
        await saveDrafts()
        message.success(t('studio:story.saved'), 1.5)
      } catch (err) {
        console.error('故事线自动保存失败 / Story autosave failed:', err)
      }
    }, 800)
    return () => clearTimeout(timer)
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [storyDraft, mode])

  /** 导入文件 / Import file */
  const handleImportClick = () => {
    fileInputRef.current?.click()
  }

  /** 读取文件内容 / Read file content */
  const handleFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0]
    if (!file) return
    const reader = new FileReader()
    reader.onload = (ev) => {
      const text = String(ev.target?.result || '')
      setStoryDraft(text)
      message.success(t('studio:story.saved'))
    }
    reader.onerror = () => {
      message.error(t('studio:story.importFile'))
    }
    reader.readAsText(file)
    // 重置 input 以便重复选同一文件 / Reset input to allow re-selecting same file
    e.target.value = ''
  }

  /** 预览资产需求 / Preview asset requirements */
  const handlePreview = useCallback(async () => {
    if (!storyDraft.trim()) {
      message.warning(t('studio:story.placeholder'))
      return
    }
    setPreviewOpen(true)
    setPreviewLoading(true)
    try {
      const res = await previewRequirements(storyDraft, templateIdDraft || undefined, dimensionDraft)
      setPreviewData(res)
    } catch (err) {
      console.error('预览资产需求失败 / Preview requirements failed:', err)
      setPreviewData({ requirements: [], asset_refs: {}, scenes_breakdown: [], error: String(err) })
    } finally {
      setPreviewLoading(false)
    }
  }, [storyDraft, templateIdDraft, dimensionDraft, t])

  /** 解析 story_prompt 角色的 LLM 信息 / Resolve LLM info for story_prompt role */
  const storyProvider = llmRolesDraft['story_prompt'] || globalMapping['story_prompt'] || ''
  const providerInfo = availableProviders.find((p) => p.name === storyProvider)

  /** LLM 生成故事线 / LLM generate storyline */
  const handleLlmGenerate = async () => {
    if (!currentProject) return
    if (!llmDescription.trim()) {
      message.warning(t('studio:story.llmGenDesc'))
      return
    }

    // 重置状态 / Reset state
    setLogs([])
    setRunning(true)
    setDone(false)
    setSuccess(false)
    setGeneratedStory('')

    try {
      // 创建 LLM 任务（传递故事生成选项）/ Create LLM task (passing story options)
      const resp = await createLlmTask({
        project_id: currentProject.id,
        task_type: 'story_gen',
        lang: getBackendLang(),
        description: llmDescription,
        story_options: storyOptionsDraft,
      })

      // 订阅 SSE 日志 / Subscribe to SSE logs
      cleanupRef.current = subscribeLlmTask(
        resp.task_id,
        // onLog / Log event
        (event) => {
          setLogs((prev) => [...prev, event])
        },
        // onResult / Result event
        (event) => {
          setLogs((prev) => [...prev, event])
          // 将生成的故事线填入 generatedStory（供用户编辑）/ Fill generated story into generatedStory (for editing)
          if (event.data?.story) {
            const story = event.data.story as string
            setGeneratedStory(story)
            // 后端已自动保存，同步更新 storyDraft 和 currentProject.story
            // Backend auto-saved, sync storyDraft and currentProject.story in-place (不调用 selectProject 避免页面跳转)
            setStoryDraft(story)
            useStudioStore.setState((state) => ({
              currentProject: state.currentProject
                ? { ...state.currentProject, story }
                : null,
            }))
          }
        },
        // onDone / Done event
        (event) => {
          setLogs((prev) => [...prev, event])
          setRunning(false)
          setDone(true)
          setSuccess(event.success ?? false)
          if (event.success) {
            message.success(t('studio:story.llmGenBtn') + ' ✓')
            // currentProject.story 已在 onResult 中同步，无需 selectProject（避免页面跳转和 Tab 重置）
          }
        },
        // onError / Error event
        (error) => {
          console.error('[Story SSE] 错误 / Error:', error)
        },
      )
    } catch (err) {
      console.error('LLM 生成故事线失败 / LLM story gen failed:', err)
      setRunning(false)
      setDone(true)
      setSuccess(false)
      message.error(t('studio:story.llmGenBtn'))
    }
  }

  /** 再次保存用户编辑后的故事线 / Re-save user-edited story */
  const handleConfirmSave = async () => {
    if (!generatedStory.trim()) return
    setSaving(true)
    try {
      // 将编辑后的故事线写入草稿并保存 / Write edited story to draft and save
      setStoryDraft(generatedStory)
      await useStudioStore.getState().saveDrafts()
      // 同步 currentProject.story（saveDrafts 已更新 currentProject，但确保 story 字段同步）
      // Sync currentProject.story in-place
      useStudioStore.setState((state) => ({
        currentProject: state.currentProject
          ? { ...state.currentProject, story: generatedStory }
          : null,
      }))
      message.success(t('studio:story.saved'))
      // 清空生成区 / Clear generated area
      setGeneratedStory('')
    } catch (err) {
      console.error('保存故事线失败 / Save story failed:', err)
      message.error(t('studio:story.saved'))
    } finally {
      setSaving(false)
    }
  }

  /** 清空日志 / Clear logs */
  const handleClear = () => {
    setLogs([])
  }

  // 组件卸载时清理 SSE / Cleanup SSE on unmount
  useEffect(() => {
    return () => {
      cleanupRef.current?.()
    }
  }, [])

  /** 资产需求表格列 / Asset requirement table columns */
  const reqColumns = [
    {
      title: t('studio:previewRequirements.kind'),
      dataIndex: 'kind',
      key: 'kind',
      width: 80,
      render: (v: string) => <Tag color="blue">{v}</Tag>,
    },
    {
      title: t('studio:previewRequirements.name'),
      dataIndex: 'name',
      key: 'name',
      width: 140,
    },
    {
      title: t('studio:previewRequirements.desc'),
      dataIndex: 'desc',
      key: 'desc',
      ellipsis: true,
    },
    {
      title: t('studio:previewRequirements.prompt'),
      dataIndex: 'prompt',
      key: 'prompt',
      ellipsis: true,
      render: (v: string) => (
        <Text type="secondary" style={{ fontSize: 12 }}>
          {v}
        </Text>
      ),
    },
  ]

  return (
    <div>
      {/* 模式切换 / Mode switch */}
      <Radio.Group
        value={mode}
        onChange={(e) => setMode(e.target.value)}
        style={{ marginBottom: 12 }}
        optionType="button"
        buttonStyle="solid"
      >
        <Radio.Button value="custom">
          <ImportOutlined /> {t('studio:story.modeCustom')}
        </Radio.Button>
        <Radio.Button value="llm">
          <RobotOutlined /> {t('studio:story.modeLlm')}
        </Radio.Button>
      </Radio.Group>

      {/* ===== 模式 A：自定义故事线 / Mode A: Custom storyline ===== */}
      {mode === 'custom' && (
        <>
          {/* 操作栏 / Action bar */}
          <Space style={{ marginBottom: 12 }}>
            <Button icon={<ImportOutlined />} onClick={handleImportClick}>
              {t('studio:story.importFile')}
            </Button>
            <Button type="primary" icon={<EyeOutlined />} onClick={handlePreview}>
              {t('studio:story.previewRequirements')}
            </Button>
          </Space>
          {/* 隐藏文件输入 / Hidden file input */}
          <input
            ref={fileInputRef}
            type="file"
            accept=".txt,.md,.markdown"
            onChange={handleFileChange}
            style={{ display: 'none' }}
          />

          {/* @Name 提示 / @Name hint */}
          <Alert
            type="info"
            showIcon
            style={{ marginBottom: 12 }}
            message={t('studio:story.atNameHint')}
          />

          {/* 故事线编辑 / Story editor */}
          <TextArea
            value={storyDraft}
            onChange={(e) => setStoryDraft(e.target.value)}
            placeholder={t('studio:story.placeholder')}
            autoSize={{ minRows: 10, maxRows: 24 }}
            style={{ fontFamily: 'inherit' }}
          />
        </>
      )}

      {/* ===== 模式 B：LLM 生成故事线 / Mode B: LLM generated storyline ===== */}
      {mode === 'llm' && (
        <Card size="small" style={{ borderRadius: 8 }}>
          <Space direction="vertical" style={{ width: '100%' }} size={12}>
            {/* LLM 信息 / LLM info */}
            <Descriptions size="small" column={2} bordered>
              <Descriptions.Item label={t('studio:llmLog.provider')}>
                {providerInfo?.name || storyProvider || '-'}
              </Descriptions.Item>
              <Descriptions.Item label={t('studio:llmLog.model')}>
                {providerInfo?.model || '-'}
              </Descriptions.Item>
            </Descriptions>

            {/* 故事描述输入 / Story description input */}
            <div>
              <Text strong style={{ display: 'block', marginBottom: 4 }}>
                {t('studio:story.llmGenDesc')}
              </Text>
              <TextArea
                value={llmDescription}
                onChange={(e) => setLlmDescription(e.target.value)}
                placeholder={t('studio:story.llmGenDescPlaceholder')}
                autoSize={{ minRows: 4, maxRows: 8 }}
              />
            </div>

            {/* 故事生成选项 / Story generation options */}
            <Card
              size="small"
              style={{ borderRadius: 6, borderColor: token.colorBorderSecondary }}
              title={
                <Space size={4}>
                  <SettingOutlined style={{ color: token.colorPrimary }} />
                  <Text strong style={{ fontSize: 13 }}>{t('studio:story.options')}</Text>
                </Space>
              }
            >
              <Text type="secondary" style={{ fontSize: 12, display: 'block', marginBottom: 8 }}>
                {t('studio:story.optionsHint')}
              </Text>
              <Form layout="vertical" size="small">
                <Row gutter={12}>
                  <Col span={6}>
                    <Form.Item label={t('studio:story.sceneCount')} style={{ marginBottom: 8 }}>
                      <InputNumber
                        min={1}
                        max={100}
                        value={storyOptionsDraft.scene_count}
                        onChange={(v) =>
                          setStoryOptionsDraft({ ...storyOptionsDraft, scene_count: v ?? 10 })
                        }
                        style={{ width: '100%' }}
                      />
                    </Form.Item>
                  </Col>
                  <Col span={6}>
                    <Form.Item label={t('studio:story.totalDuration')} style={{ marginBottom: 8 }}>
                      <InputNumber
                        min={1}
                        max={3600}
                        value={storyOptionsDraft.total_duration}
                        onChange={(v) =>
                          setStoryOptionsDraft({ ...storyOptionsDraft, total_duration: v ?? 60 })
                        }
                        style={{ width: '100%' }}
                      />
                    </Form.Item>
                  </Col>
                  <Col span={6}>
                    <Form.Item label={t('studio:story.style')} style={{ marginBottom: 8 }}>
                      <Input
                        value={storyOptionsDraft.style}
                        onChange={(e) =>
                          setStoryOptionsDraft({ ...storyOptionsDraft, style: e.target.value })
                        }
                        placeholder={t('studio:story.stylePlaceholder')}
                      />
                    </Form.Item>
                  </Col>
                  <Col span={6}>
                    <Form.Item label={t('studio:story.tone')} style={{ marginBottom: 8 }}>
                      <Input
                        value={storyOptionsDraft.tone}
                        onChange={(e) =>
                          setStoryOptionsDraft({ ...storyOptionsDraft, tone: e.target.value })
                        }
                        placeholder={t('studio:story.tonePlaceholder')}
                      />
                    </Form.Item>
                  </Col>
                </Row>
                <Form.Item label={t('studio:story.perspective')} style={{ marginBottom: 0 }}>
                  <Input
                    value={storyOptionsDraft.perspective}
                    onChange={(e) =>
                      setStoryOptionsDraft({ ...storyOptionsDraft, perspective: e.target.value })
                    }
                    placeholder={t('studio:story.perspectivePlaceholder')}
                  />
                </Form.Item>
              </Form>
            </Card>

            {/* 生成按钮 / Generate button */}
            <Button
              type="primary"
              icon={<ThunderboltOutlined />}
              onClick={handleLlmGenerate}
              loading={running}
              disabled={running || !llmDescription.trim()}
              size="large"
            >
              {t('studio:story.llmGenBtn')}
            </Button>

            {/* LLM 日志终端 / LLM log shell */}
            {(logs.length > 0 || running || done) && (
              <LlmLogShell
                events={logs}
                running={running}
                done={done}
                success={success}
                providerName={providerInfo?.name}
                modelName={providerInfo?.model}
                onClear={handleClear}
                height={250}
              />
            )}

            {/* 生成结果展示（已自动保存，可编辑后再次保存）/ Generated result (auto-saved, edit and re-save) */}
            {generatedStory && mode === 'llm' && (
              <Card size="small" style={{ borderRadius: 6, borderColor: token.colorPrimary }}>
                <Space direction="vertical" style={{ width: '100%' }} size={8}>
                  <Space>
                    <Text strong>{t('studio:story.generatedResult')}</Text>
                    <Tag color="green">{t('studio:story.autoSaved')}</Tag>
                  </Space>
                  <TextArea
                    value={generatedStory}
                    onChange={(e) => setGeneratedStory(e.target.value)}
                    autoSize={{ minRows: 8, maxRows: 24 }}
                    style={{ fontFamily: 'inherit' }}
                  />
                  <Space>
                    <Button
                      type="primary"
                      icon={<CheckOutlined />}
                      onClick={handleConfirmSave}
                      loading={saving}
                    >
                      {t('studio:story.reSave')}
                    </Button>
                    <Button
                      icon={<ReloadOutlined />}
                      onClick={handleLlmGenerate}
                      disabled={running}
                    >
                      {t('studio:story.regenerate')}
                    </Button>
                  </Space>
                </Space>
              </Card>
            )}
          </Space>
        </Card>
      )}

      {/* 资产需求预览 Modal / Requirement preview modal */}
      <Modal
        title={t('studio:previewRequirements.title')}
        open={previewOpen}
        onCancel={() => setPreviewOpen(false)}
        footer={null}
        width={760}
      >
        <Spin spinning={previewLoading}>
          {previewData?.error && (
            <Alert
              type="warning"
              showIcon
              style={{ marginBottom: 12 }}
              message={previewData.error}
            />
          )}

          {/* 资产需求表 / Requirements table */}
          <Text strong>{t('studio:previewRequirements.requirements')}</Text>
          <Table
            size="small"
            columns={reqColumns}
            dataSource={previewData?.requirements || []}
            rowKey={(_, idx) => String(idx)}
            pagination={false}
            style={{ marginTop: 8, marginBottom: 16 }}
            locale={{ emptyText: t('studio:previewRequirements.noRequirements') }}
          />

          {/* 资产引用解析 / Asset refs */}
          {previewData && Object.keys(previewData.asset_refs || {}).length > 0 && (
            <>
              <Text strong>{t('studio:previewRequirements.assetRefs')}</Text>
              <Descriptions size="small" bordered column={1} style={{ marginTop: 8, marginBottom: 16 }}>
                {Object.entries(previewData.asset_refs).map(([name, resolved]) => (
                  <Descriptions.Item key={name} label={name}>
                    {resolved ? (
                      <>
                        <Tag color="green">{t('studio:previewRequirements.resolved')}</Tag>
                        <Text style={{ fontSize: 12 }}>{resolved}</Text>
                      </>
                    ) : (
                      <Tag color="orange">{t('studio:previewRequirements.unresolved')}</Tag>
                    )}
                  </Descriptions.Item>
                ))}
              </Descriptions>
            </>
          )}

          {/* 场景分解 / Scenes breakdown */}
          {previewData && previewData.scenes_breakdown.length > 0 && (
            <>
              <Text strong>{t('studio:previewRequirements.scenes')}</Text>
              <Paragraph type="secondary" style={{ fontSize: 12, marginTop: 8 }}>
                <pre style={{ whiteSpace: 'pre-wrap', margin: 0 }}>
                  {JSON.stringify(previewData.scenes_breakdown, null, 2)}
                </pre>
              </Paragraph>
            </>
          )}
        </Spin>
      </Modal>
    </div>
  )
}

export default StoryPanel
