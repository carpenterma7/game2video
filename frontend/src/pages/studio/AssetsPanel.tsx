/**
 * AssetsPanel.tsx - Studio 项目素材面板 / Studio Project Assets Panel
 *
 * 中文：步骤 4 面板，双区域（零素材架构，所有素材均为代码）：
 *   区域 1：本项目特有素材（LLM 生成/用户创建的代码素材），底部折叠展示内置素材统计
 *   区域 2：LLM 生成代码素材，输入框 + "自动生成故事线所需素材提示词"按钮 + LLM 信息 + 日志终端
 * English: Step 4 panel, two areas (zero-material architecture; all assets are code):
 *   Area 1: Project-specific assets (LLM generated / user created code assets),
 *           collapsible builtin stats at bottom
 *   Area 2: LLM code asset generation, input + "auto-generate from storyline"
 *           button + LLM info + log shell
 */

import React, { useEffect, useState, useRef } from 'react'
import {
  Card,
  Button,
  Table,
  Tag,
  Space,
  Statistic,
  Row,
  Col,
  Input,
  Typography,
  Collapse,
  Descriptions,
  message,
  Spin,
  Empty,
} from 'antd'
import {
  ReloadOutlined,
  ThunderboltOutlined,
  AppstoreOutlined,
  RobotOutlined,
  CheckOutlined,
  EyeOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useResourcesStore } from '../../store/useResourcesStore'
import { useStudioStore } from '../../store/useStudioStore'
import { createLlmTask } from '../../services/api'
import { subscribeLlmTask } from '../../services/sse'
import LlmLogShell from '../../components/LlmLogShell'
import AssetPreviewModal from '../../components/AssetPreviewModal'
import type { LlmLogEvent, AssetEntry } from '../../services/types'

const { Text } = Typography
const { TextArea } = Input

/** 来源 → Tag 颜色 / Source → tag color */
const SOURCE_COLORS: Record<string, string> = {
  builtin: 'blue',
  custom: 'green',
}

/** 获取当前语言映射到后端 lang 参数 / Map frontend lang to backend lang */
function getBackendLang(): string {
  const saved = localStorage.getItem('g2v-lang')
  if (saved === 'en-US') return 'en'
  return 'zh' // 默认中文 / Default Chinese
}

/**
 * AssetsPanel - Studio 项目素材面板 / Studio project assets panel
 */
const AssetsPanel: React.FC = () => {
  const { t } = useTranslation(['studio', 'common'])
  const resStore = useResourcesStore()
  const {
    currentProject,
    storyDraft,
    dimensionDraft,
    llmRolesDraft,
    globalMapping,
    availableProviders,
  } = useStudioStore()

  // LLM 生成素材状态 / LLM asset generation state
  const [assetPrompt, setAssetPrompt] = useState('')
  const [logs, setLogs] = useState<LlmLogEvent[]>([])
  const [running, setRunning] = useState(false)
  const [done, setDone] = useState(false)
  const [success, setSuccess] = useState(false)
  // LLM 生成的素材列表（待用户确认）/ LLM generated assets (awaiting user confirmation)
  const [generatedAssets, setGeneratedAssets] = useState<Array<{ name: string; asset_id: string; code_type: string; category: string }>>([])
  const cleanupRef = useRef<(() => void) | null>(null)

  // 预览弹窗 / Preview modal
  const [previewAsset, setPreviewAsset] = useState<AssetEntry | null>(null)
  const [previewOpen, setPreviewOpen] = useState(false)

  // 拉取资产 / Fetch assets on mount
  useEffect(() => {
    resStore.fetchAssets()
    resStore.fetchCategories()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  /** 解析素材角色 LLM 信息 / Resolve asset role LLM info
   *
   * 中文：根据维度选择 asset_2d 或 asset_3d 角色
   * English: Select asset_2d or asset_3d role based on dimension
   */
  const assetRole = dimensionDraft === '2d' ? 'asset_2d' : 'asset_3d'
  const assetProvider = llmRolesDraft[assetRole] || globalMapping[assetRole] || ''
  const providerInfo = availableProviders.find((p) => p.name === assetProvider)

  /** 自动生成故事线所需素材的提示词 / Auto-generate asset prompt from storyline */
  const handleAutoGenPrompt = () => {
    if (!storyDraft.trim()) {
      message.warning(t('studio:codegen.noStory'))
      return
    }
    // 组织一段话 + 故事线文本 / Compose prompt with storyline
    const lang = getBackendLang()
    const prefix = lang === 'zh'
      ? '请根据以下故事线，分析并生成所需的素材（人物、场景、道具等）：\n\n'
      : 'Please analyze the following storyline and generate the required assets (characters, scenes, props, etc.):\n\n'
    setAssetPrompt(prefix + storyDraft)
  }

  /** LLM 生成素材 / LLM generate assets */
  const handleLlmGenerate = async () => {
    if (!currentProject) return
    if (!assetPrompt.trim()) {
      message.warning(t('studio:assets.llmGenDesc'))
      return
    }

    // 重置状态 / Reset state
    setLogs([])
    setRunning(true)
    setDone(false)
    setSuccess(false)
    setGeneratedAssets([])

    try {
      // 创建 LLM 任务 / Create LLM task
      const resp = await createLlmTask({
        project_id: currentProject.id,
        task_type: 'asset_gen',
        lang: getBackendLang(),
        asset_prompt: assetPrompt,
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
          // 提取生成的素材列表 / Extract generated assets list
          if (event.data?.assets && Array.isArray(event.data.assets)) {
            setGeneratedAssets(event.data.assets as Array<{ name: string; asset_id: string; code_type: string; category: string }>)
          }
        },
        // onDone / Done event
        (event) => {
          setLogs((prev) => [...prev, event])
          setRunning(false)
          setDone(true)
          setSuccess(event.success ?? false)
          if (event.success) {
            message.success(t('studio:assets.generatedSuccess'))
            // 自动刷新资产列表（素材已由后端自动保存到资产库）/ Auto-refresh asset list (assets auto-saved by backend)
            resStore.fetchAssets()
            resStore.fetchCategories()
          }
        },
        // onError / Error event
        (error) => {
          console.error('[Asset SSE] 错误 / Error:', error)
        },
      )
    } catch (err) {
      console.error('LLM 生成素材失败 / LLM asset gen failed:', err)
      setRunning(false)
      setDone(true)
      setSuccess(false)
      message.error(t('studio:assets.startGenBtn'))
    }
  }

  /** 确认使用生成的素材 / Confirm use generated assets */
  const handleConfirmUseAssets = () => {
    // 刷新资产列表以显示新生成的素材 / Refresh asset list to show newly generated assets
    resStore.fetchAssets()
    resStore.fetchCategories()
    setGeneratedAssets([])
    message.success(t('studio:assets.confirmUse'))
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

  /** 项目特有素材（LLM 生成/用户创建的代码素材）/ Project-specific code assets */
  const projectAssets = resStore.assets.filter(
    (a) => a.source === 'custom',
  )

  /** 资产表格列 / Asset table columns */
  const columns = [
    {
      title: t('studio:assets.name'),
      key: 'name',
      ellipsis: true,
      // 名称回退到 id / Fall back to id for name
      render: (_: unknown, record: AssetEntry) => record.name || record.id,
    },
    {
      title: t('studio:assets.type'),
      dataIndex: 'code_type',
      key: 'code_type',
      width: 130,
      render: (v: string) => <Tag>{v}</Tag>,
    },
    {
      title: t('studio:assets.source'),
      dataIndex: 'source',
      key: 'source',
      width: 90,
      render: (v: string) => (
        <Tag color={SOURCE_COLORS[v] || 'default'}>
          {v === 'builtin'
            ? t('studio:assets.builtin')
            : t('studio:assets.custom')}
        </Tag>
      ),
    },
    {
      title: t('common:button.actions'),
      key: 'actions',
      width: 70,
      render: (_: unknown, record: AssetEntry) => (
        <Button
          size="small"
          icon={<EyeOutlined />}
          onClick={() => { setPreviewAsset(record); setPreviewOpen(true) }}
          title={t('resources:preview.title')}
        />
      ),
    },
  ]

  /** 内置素材分类统计项 / Builtin asset category stats items */
  const builtinByType = resStore.categories?.by_type || {}
  const builtinCount = resStore.categories?.builtin_count || 0

  return (
    <div>
      {/* ===== 区域 1：本项目特有素材 / Area 1: Project-specific assets ===== */}
      <Card
        size="small"
        title={
          <Space>
            <AppstoreOutlined />
            {t('studio:assets.projectAssets')}
          </Space>
        }
        extra={
          <Space size={4}>
            <Button
              size="small"
              icon={<ReloadOutlined />}
              onClick={() => { resStore.fetchAssets(); resStore.fetchCategories() }}
            >
              {t('common:button.refresh')}
            </Button>
          </Space>
        }
        style={{ marginBottom: 16, borderRadius: 8 }}
      >
        <Spin spinning={resStore.loadingAssets}>
          {projectAssets.length === 0 ? (
            <Empty description={t('studio:assets.empty')} />
          ) : (
            <Table
              size="small"
              columns={columns}
              dataSource={projectAssets}
              rowKey="id"
              pagination={{ pageSize: 8, showSizeChanger: true, size: 'small' }}
            />
          )}
        </Spin>

        {/* 内置素材统计（折叠）/ Builtin asset stats (collapsible) */}
        <Collapse
          ghost
          size="small"
          style={{ marginTop: 8 }}
          items={[
            {
              key: 'builtin',
              label: (
                <Space>
                  <Text strong>{t('studio:assets.builtinStats')}</Text>
                  <Tag>{builtinCount}</Tag>
                </Space>
              ),
              children: (
                <Row gutter={16}>
                  {Object.entries(builtinByType).map(([type, count]) => (
                    <Col key={type} span={6}>
                      <Statistic title={type} value={count} />
                    </Col>
                  ))}
                </Row>
              ),
            },
          ]}
        />
      </Card>

      {/* ===== 区域 2：LLM 生成素材 / Area 2: LLM asset generation ===== */}
      <Card
        size="small"
        title={
          <Space>
            <RobotOutlined />
            {t('studio:assets.llmGenArea')}
          </Space>
        }
        style={{ borderRadius: 8 }}
      >
        <Space direction="vertical" style={{ width: '100%' }} size={12}>
          {/* LLM 信息 / LLM info */}
          <Descriptions size="small" column={2} bordered>
            <Descriptions.Item label={t('studio:llmLog.provider')}>
              {providerInfo?.name || assetProvider || '-'}
            </Descriptions.Item>
            <Descriptions.Item label={t('studio:llmLog.model')}>
              {providerInfo?.model || '-'}
            </Descriptions.Item>
          </Descriptions>

          {/* 素材要求输入 / Asset requirement input */}
          <div>
            <Space style={{ marginBottom: 4, display: 'flex', justifyContent: 'space-between' }}>
              <Text strong>{t('studio:assets.llmGenDesc')}</Text>
              <Button
                size="small"
                type="primary"
                onClick={handleAutoGenPrompt}
                disabled={!storyDraft.trim()}
              >
                {t('studio:assets.autoGenBtn')}
              </Button>
            </Space>
            <TextArea
              value={assetPrompt}
              onChange={(e) => setAssetPrompt(e.target.value)}
              placeholder={t('studio:assets.llmGenDescPlaceholder')}
              autoSize={{ minRows: 4, maxRows: 8 }}
            />
          </div>

          {/* 生成按钮 / Generate button */}
          <Button
            type="primary"
            icon={<ThunderboltOutlined />}
            onClick={handleLlmGenerate}
            loading={running}
            disabled={running || !assetPrompt.trim()}
            size="large"
          >
            {t('studio:assets.startGenBtn')}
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

          {/* 生成结果展示（已自动保存，可确认使用或重新生成）/ Generated result (auto-saved, confirm or regenerate) */}
          {generatedAssets.length > 0 && success && (
            <Card size="small" style={{ borderRadius: 6 }}>
              <Space direction="vertical" style={{ width: '100%' }} size={8}>
                <Space>
                  <Text strong>{t('studio:assets.generatedResult')}</Text>
                  <Tag color="green">{t('studio:assets.autoSaved')}</Tag>
                </Space>
                <Table
                  size="small"
                  dataSource={generatedAssets}
                  rowKey="asset_id"
                  pagination={false}
                  columns={[
                    { title: t('studio:assets.name'), dataIndex: 'name', key: 'name', ellipsis: true },
                    { title: 'ID', dataIndex: 'asset_id', key: 'asset_id', width: 140, ellipsis: true, render: (v: string) => <Text code style={{ fontSize: 11 }}>{v?.slice(0, 16)}</Text> },
                    { title: t('studio:assets.type'), dataIndex: 'code_type', key: 'code_type', width: 150, render: (v: string) => <Tag>{v}</Tag> },
                    { title: t('resources:asset.assetCategory'), dataIndex: 'category', key: 'category', width: 110, render: (v: string) => <Tag color="blue">{v}</Tag> },
                  ]}
                />
                <Space>
                  <Button
                    type="primary"
                    icon={<CheckOutlined />}
                    onClick={handleConfirmUseAssets}
                  >
                    {t('studio:assets.confirmUse')}
                  </Button>
                  <Button
                    icon={<ReloadOutlined />}
                    onClick={handleLlmGenerate}
                    disabled={running}
                  >
                    {t('studio:assets.regenerate')}
                  </Button>
                </Space>
              </Space>
            </Card>
          )}
        </Space>
      </Card>

      {/* 预览弹窗 / Preview modal */}
      <AssetPreviewModal
        asset={previewAsset}
        open={previewOpen}
        onClose={() => setPreviewOpen(false)}
      />
    </div>
  )
}

export default AssetsPanel
