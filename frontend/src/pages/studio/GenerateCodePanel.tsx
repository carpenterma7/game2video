/**
 * GenerateCodePanel.tsx - 生成驱动代码面板 / Generate Driver Code Panel
 *
 * 中文：步骤 5 面板，分两个区域：
 *   1. 展示区：显示故事线摘要、技能列表、项目特有素材清单 + 内置素材数量
 *   2. 生成区：LLM 信息 + "生成驱动代码"按钮 + LlmLogShell 日志终端 + 代码展示
 *   点击生成后调用 code_gen LLM 任务，SSE 日志实时展示，完成后展示生成的代码文件。
 * English: Step 5 panel, two areas:
 *   1. Display area: storyline summary, skill list, project-specific assets + builtin count
 *   2. Generation area: LLM info + "Generate" button + LlmLogShell + code display
 *   Clicking generate calls code_gen LLM task, SSE logs stream in real-time, code shown on completion.
 */

import React, { useEffect, useState, useRef, useCallback } from 'react'
import {
  Card,
  Button,
  Typography,
  Space,
  Alert,
  Collapse,
  Tag,
  Empty,
  Spin,
  Descriptions,
  Input,
  message,
  theme,
} from 'antd'
import {
  CodeOutlined,
  ThunderboltOutlined,
  AppstoreOutlined,
  ReadOutlined,
  RobotOutlined,
  CheckOutlined,
  ReloadOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useStudioStore } from '../../store/useStudioStore'
import { useResourcesStore } from '../../store/useResourcesStore'
import { listSkills, createLlmTask } from '../../services/api'
import { subscribeLlmTask } from '../../services/sse'
import LlmLogShell from '../../components/LlmLogShell'
import type { Skill, LlmLogEvent, GeneratedCode } from '../../services/types'

const { Text, Paragraph } = Typography
const { TextArea } = Input

/** 获取当前语言映射到后端 lang 参数 / Map frontend lang to backend lang */
function getBackendLang(): string {
  const saved = localStorage.getItem('g2v-lang')
  if (saved === 'en-US') return 'en'
  return 'zh' // 默认中文 / Default Chinese
}

/**
 * GenerateCodePanel - 生成驱动代码面板 / Generate driver code panel
 */
const GenerateCodePanel: React.FC = () => {
  const { t } = useTranslation(['studio', 'common'])
  const { token } = theme.useToken()
  const {
    currentProject,
    storyDraft,
    llmRolesDraft,
    globalMapping,
    availableProviders,
    skillConfigDraft,
    saveGeneratedCode,
  } = useStudioStore()
  const resStore = useResourcesStore()

  // 技能列表 / Skills list
  const [skills, setSkills] = useState<Skill[]>([])
  const [skillsLoading, setSkillsLoading] = useState(false)

  // LLM 任务状态 / LLM task state
  const [logs, setLogs] = useState<LlmLogEvent[]>([])
  const [running, setRunning] = useState(false)
  const [done, setDone] = useState(false)
  const [success, setSuccess] = useState(false)
  const [generatedCode, setGeneratedCode] = useState<GeneratedCode | null>(null)
  // 可编辑的代码文件（待用户确认）/ Editable code files (awaiting user confirmation)
  const [editableFiles, setEditableFiles] = useState<Record<string, string>>({})
  const [editableGraph, setEditableGraph] = useState<Record<string, unknown> | null>(null)
  const [saving, setSaving] = useState(false)
  // 用户是否已手动清除可编辑区（防止 useEffect 重新填充）/ User cleared editable area (prevent re-populate)
  const [userCleared, setUserCleared] = useState(false)
  const cleanupRef = useRef<(() => void) | null>(null)

  // 拉取技能列表 / Fetch skills list
  const fetchSkills = useCallback(async () => {
    setSkillsLoading(true)
    try {
      const resp = await listSkills()
      // 根据项目 skill_config 过滤禁用的技能 / Filter disabled skills
      const disabledSet = new Set(skillConfigDraft.disabled || [])
      const enabled = resp.skills.filter((s) => !disabledSet.has(s.name))
      setSkills(enabled)
    } catch (err) {
      console.error('拉取技能列表失败 / Fetch skills failed:', err)
    } finally {
      setSkillsLoading(false)
    }
  }, [skillConfigDraft])

  useEffect(() => {
    fetchSkills()
    // 拉取项目特有素材 / Fetch project-specific assets
    resStore.fetchAssets('all')
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [fetchSkills])

  /** 解析 engine_code 角色的 LLM 信息 / Resolve LLM info for engine_code role */
  const engineCodeProvider = llmRolesDraft['engine_code'] || globalMapping['engine_code'] || ''
  const providerInfo = availableProviders.find((p) => p.name === engineCodeProvider)

  /** 项目特有素材 / Project-specific assets (custom + generated) */
  const projectAssets = resStore.assets.filter(
    (a) => a.source === 'custom' || a.source === 'generated',
  )
  const builtinCount = resStore.categories?.builtin_count || 0

  /** 生成驱动代码 / Generate driver code */
  const handleGenerate = async () => {
    if (!currentProject) return
    if (!storyDraft.trim()) {
      message.warning(t('studio:codegen.noStory'))
      return
    }

    // 重置状态 / Reset state
    setLogs([])
    setRunning(true)
    setDone(false)
    setSuccess(false)
    setGeneratedCode(null)
    setEditableFiles({})
    setEditableGraph(null)
    setUserCleared(false)

    try {
      // 创建 LLM 任务 / Create LLM task
      const resp = await createLlmTask({
        project_id: currentProject.id,
        task_type: 'code_gen',
        lang: getBackendLang(),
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
          // 解析结果，填入可编辑区 / Parse result, fill into editable area
          if (event.data) {
            const cg = event.data.content_graph as Record<string, unknown>
            const files = event.data.files as Record<string, string>
            if (cg && files) {
              setGeneratedCode({ content_graph: cg, files })
              setEditableFiles({ ...files })
              setEditableGraph(cg)
              // 后端已自动保存，同步 currentProject.generated_code（不调用 selectProject 避免页面跳转）
              // Backend auto-saved, sync currentProject.generated_code in-place
              const codeJson = JSON.stringify({ content_graph: cg, files }, null, 2)
              useStudioStore.setState((state) => ({
                currentProject: state.currentProject
                  ? { ...state.currentProject, generated_code: codeJson }
                  : null,
              }))
            }
          }
        },
        // onDone / Done event
        (event) => {
          setLogs((prev) => [...prev, event])
          setRunning(false)
          setDone(true)
          setSuccess(event.success ?? false)
          if (event.success) {
            message.success(t('studio:codegen.generated'))
            // currentProject.generated_code 已在 onResult 中同步，无需 selectProject（避免页面跳转和 Tab 重置）
          }
        },
        // onError / Error event
        (error) => {
          console.error('[Codegen SSE] 错误 / Error:', error)
        },
      )
    } catch (err) {
      console.error('生成驱动代码失败 / Generate code failed:', err)
      setRunning(false)
      setDone(true)
      setSuccess(false)
      message.error(t('studio:codegen.generateBtn'))
    }
  }

  /** 确认保存生成的驱动代码 / Confirm save generated driver code */
  const handleConfirmSaveCode = async () => {
    if (!editableFiles || Object.keys(editableFiles).length === 0) return
    setSaving(true)
    try {
      // 序列化可编辑的代码 / Serialize editable code
      const codeJson = JSON.stringify({
        content_graph: editableGraph || {},
        files: editableFiles,
      }, null, 2)
      await saveGeneratedCode(codeJson)
      message.success(t('studio:codegen.saved'))
      // 清空可编辑区，标记用户已清除 / Clear editable area, mark user cleared
      setEditableFiles({})
      setEditableGraph(null)
      setGeneratedCode(null)
      setUserCleared(true)
    } catch (err) {
      console.error('保存驱动代码失败 / Save code failed:', err)
      message.error(t('studio:codegen.saved'))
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

  // 后端自动保存后，若 editableFiles 为空但项目有 generated_code，自动填充 / Auto-populate editableFiles from saved code
  useEffect(() => {
    if (done && !userCleared && Object.keys(editableFiles).length === 0 && currentProject?.generated_code) {
      try {
        const parsed = JSON.parse(currentProject.generated_code) as GeneratedCode
        if (parsed.files && Object.keys(parsed.files).length > 0) {
          setEditableFiles({ ...parsed.files })
          setEditableGraph(parsed.content_graph || {})
        }
      } catch {
        // JSON 解析失败，忽略 / JSON parse failed, ignore
      }
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [done, userCleared, currentProject])

  if (!currentProject) return null

  // 已有预生成代码时展示 / Show existing generated code
  const existingCode: GeneratedCode | null = generatedCode || (() => {
    if (currentProject.generated_code) {
      try {
        return JSON.parse(currentProject.generated_code) as GeneratedCode
      } catch {
        return null
      }
    }
    return null
  })()

  return (
    <div>
      {/* ===== 区域 1：成果展示区 / Display Area ===== */}
      <Card
        size="small"
        title={
          <Space>
            <CodeOutlined />
            {t('studio:codegen.displayArea')}
          </Space>
        }
        style={{ marginBottom: 16, borderRadius: 8 }}
      >
        <Space direction="vertical" style={{ width: '100%' }} size={12}>
          {/* 故事线摘要 / Storyline summary */}
          <div>
            <Space>
              <ReadOutlined style={{ color: token.colorPrimary }} />
              <Text strong>{t('studio:codegen.storySummary')}</Text>
            </Space>
            {storyDraft.trim() ? (
              <Paragraph
                style={{ marginTop: 4, marginBottom: 0, paddingLeft: 20 }}
                ellipsis={{ rows: 3, expandable: true, symbol: t('common:button.expand') }}
              >
                {storyDraft}
              </Paragraph>
            ) : (
              <Text type="secondary" style={{ paddingLeft: 20 }}>
                {t('studio:codegen.noStory')}
              </Text>
            )}
          </div>

          {/* 技能列表 / Skills list */}
          <div>
            <Space>
              <ThunderboltOutlined style={{ color: token.colorPrimary }} />
              <Text strong>{t('studio:codegen.skillsList')}</Text>
            </Space>
            <div style={{ marginTop: 4, paddingLeft: 20 }}>
              {skillsLoading ? (
                <Spin size="small" />
              ) : skills.length === 0 ? (
                <Text type="secondary">{t('studio:skills.empty')}</Text>
              ) : (
                <Space wrap>
                  {skills.map((s) => (
                    <Tag key={s.name} color="blue" style={{ marginBottom: 4 }}>
                      {s.name}
                    </Tag>
                  ))}
                </Space>
              )}
            </div>
          </div>

          {/* 素材清单 / Assets list */}
          <div>
            <Space>
              <AppstoreOutlined style={{ color: token.colorPrimary }} />
              <Text strong>{t('studio:codegen.assetsList')}</Text>
            </Space>
            <div style={{ marginTop: 4, paddingLeft: 20 }}>
              {projectAssets.length === 0 ? (
                <Text type="secondary">{t('studio:assets.empty')}</Text>
              ) : (
                <Space wrap>
                  {projectAssets.map((a) => (
                    <Tag key={a.id} color={a.source === 'generated' ? 'green' : 'orange'} style={{ marginBottom: 4 }}>
                      {a.name || a.id} ({a.type})
                    </Tag>
                  ))}
                </Space>
              )}
              <div style={{ marginTop: 4 }}>
                <Text type="secondary" style={{ fontSize: 12 }}>
                  {t('studio:codegen.builtinCount', { count: builtinCount })}
                </Text>
              </div>
            </div>
          </div>
        </Space>
      </Card>

      {/* ===== 区域 2：生成区域 / Generation Area ===== */}
      <Card
        size="small"
        title={
          <Space>
            <RobotOutlined />
            {t('studio:codegen.generateBtn')}
          </Space>
        }
        style={{ borderRadius: 8 }}
      >
        <Space direction="vertical" style={{ width: '100%' }} size={12}>
          {/* LLM 信息 / LLM info */}
          <Descriptions size="small" column={2} bordered>
            <Descriptions.Item label={t('studio:llmLog.provider')}>
              {providerInfo?.name || engineCodeProvider || '-'}
            </Descriptions.Item>
            <Descriptions.Item label={t('studio:llmLog.model')}>
              {providerInfo?.model || '-'}
            </Descriptions.Item>
          </Descriptions>

          {/* 生成按钮 / Generate button */}
          <Button
            type="primary"
            icon={<CodeOutlined />}
            onClick={handleGenerate}
            loading={running}
            disabled={running || !storyDraft.trim()}
            size="large"
          >
            {t('studio:codegen.generateBtn')}
          </Button>

          {!storyDraft.trim() && (
            <Alert
              type="warning"
              message={t('studio:codegen.noStory')}
              showIcon
            />
          )}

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

          {/* 可编辑的生成代码（已自动保存，可编辑后再次保存）/ Editable generated code (auto-saved, edit and re-save) */}
          {Object.keys(editableFiles).length > 0 && (
            <Card size="small" style={{ borderRadius: 6, borderColor: token.colorPrimary }}>
              <Space direction="vertical" style={{ width: '100%' }} size={8}>
                <Space>
                  <Text strong>{t('studio:codegen.generatedResult')}</Text>
                  <Tag color="green">{t('studio:codegen.autoSaved')}</Tag>
                </Space>
                <Collapse
                  items={Object.entries(editableFiles).map(([filename, code]) => ({
                    key: filename,
                    label: <Text code style={{ fontSize: 12 }}>{filename}</Text>,
                    children: (
                      <TextArea
                        value={code}
                        onChange={(e) => setEditableFiles((prev) => ({ ...prev, [filename]: e.target.value }))}
                        autoSize={{ minRows: 8, maxRows: 30 }}
                        style={{
                          fontFamily: 'Menlo, Monaco, "Courier New", monospace',
                          fontSize: 13,
                        }}
                      />
                    ),
                  }))}
                  defaultActiveKey={Object.keys(editableFiles).slice(0, 2)}
                />
                <Space>
                  <Button
                    type="primary"
                    icon={<CheckOutlined />}
                    onClick={handleConfirmSaveCode}
                    loading={saving}
                  >
                    {t('studio:codegen.reSave')}
                  </Button>
                  <Button
                    icon={<ReloadOutlined />}
                    onClick={handleGenerate}
                    disabled={running}
                  >
                    {t('studio:codegen.regenerate')}
                  </Button>
                </Space>
              </Space>
            </Card>
          )}

          {/* 已保存的代码展示（只读，可点击编辑）/ Saved code display (read-only, click edit to modify) */}
          {Object.keys(editableFiles).length === 0 && existingCode && (
            <div>
              <Space style={{ marginBottom: 8, width: '100%', justifyContent: 'space-between' }}>
                <Alert
                  type="success"
                  message={t('studio:codegen.saved')}
                  showIcon
                  style={{ flex: 1 }}
                />
                <Button
                  icon={<CheckOutlined />}
                  onClick={() => {
                    // 加载已保存的代码到可编辑区 / Load saved code into editable area
                    setEditableFiles({ ...existingCode.files })
                    setEditableGraph(existingCode.content_graph)
                    setUserCleared(false)
                  }}
                >
                  {t('studio:codegen.editCode')}
                </Button>
              </Space>
              {Object.keys(existingCode.files).length === 0 ? (
                <Empty image={Empty.PRESENTED_IMAGE_SIMPLE} />
              ) : (
                <Collapse
                  items={Object.entries(existingCode.files).map(([filename, code]) => ({
                    key: filename,
                    label: <Text code style={{ fontSize: 12 }}>{filename}</Text>,
                    children: (
                      <pre
                        style={{
                          background: '#1e1e1e',
                          color: '#e0e0e0',
                          padding: 12,
                          borderRadius: 6,
                          overflow: 'auto',
                          fontSize: 13,
                          fontFamily: 'Menlo, Monaco, "Courier New", monospace',
                          maxHeight: 400,
                        }}
                      >
                        {code}
                      </pre>
                    ),
                  }))}
                  defaultActiveKey={Object.keys(existingCode.files).slice(0, 2)}
                />
              )}
            </div>
          )}
        </Space>
      </Card>
    </div>
  )
}

export default GenerateCodePanel
