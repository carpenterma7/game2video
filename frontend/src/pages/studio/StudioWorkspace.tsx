/**
 * StudioWorkspace.tsx - Studio 右侧工作区 / Studio Right Workspace
 *
 * 中文：选中项目后显示工作区，顶部项目标题 + 项目工作进度条 + 6 个 Tab。
 *      Tab 顺序：① Agent配置 → ② Skill技能 → ③ 故事线 → ④ 项目素材 → ⑤ 生成驱动代码 → ⑥ 驱动引擎创作。
 *      每个 Tab 标签两行布局（步骤序号+图标+名称 / 状态图标+状态文字），并显示完成状态图标。
 *      进度条展示 6 个步骤完成情况，全部完成时提示可进行驱动引擎创作。
 * English: Shows workspace after selecting a project: top title + project progress bar + 6 tabs.
 *          Tab order: ① Agent Config → ② Skills → ③ Story → ④ Project Assets → ⑤ Generate Code → ⑥ Engine Creation.
 *          Each tab label uses two-line layout (step number+icon+name / status icon+text) with completion icon.
 *          Progress bar shows 6 steps; alerts user when all ready for engine creation.
 */

import React, { useEffect } from 'react'
import { Card, Tabs, Tag, Typography, Space, Progress, Alert, theme } from 'antd'
import {
  ReadOutlined,
  RobotOutlined,
  AppstoreOutlined,
  ThunderboltOutlined,
  VideoCameraOutlined,
  CodeOutlined,
  CheckCircleFilled,
  ClockCircleOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useStudioStore } from '../../store/useStudioStore'
import { useResourcesStore } from '../../store/useResourcesStore'
import ConfigPanel from './ConfigPanel'
import SkillsPanel from './SkillsPanel'
import AssetsPanel from './AssetsPanel'
import StoryPanel from './StoryPanel'
import GenerateCodePanel from './GenerateCodePanel'
import CreationsPanel from './CreationsPanel'

const { Title, Text } = Typography

/** 项目状态 → Tag 颜色 / Project status → tag color */
const STATUS_COLORS: Record<string, string> = {
  draft: 'default',
  active: 'processing',
  generated: 'success',
  archived: 'warning',
}

/** Tab 状态类型 / Tab status type */
type StepStatus = 'done' | 'pending' | 'default'

/**
 * TabLabel - Tab 标签（两行布局：步骤序号+名称+状态）/ Tab label (two-line)
 *
 * 中文：第一行显示步骤序号圆圈+图标+名称，第二行显示状态图标+状态文字。
 *      done=绿色对勾，default=蓝色，pending=灰色时钟。
 * English: Line 1 shows step badge+icon+name, line 2 shows status icon+text.
 *          done=green check, default=blue, pending=gray clock.
 */
const TabLabel: React.FC<{
  step: number
  icon: React.ReactNode
  name: string
  status: StepStatus
  statusText: string
  token: ReturnType<typeof theme.useToken>['token']
}> = ({ step, icon, name, status, statusText, token }) => {
  const statusIcon =
    status === 'done' ? (
      <CheckCircleFilled style={{ color: token.colorSuccess, fontSize: 10 }} />
    ) : (
      <ClockCircleOutlined style={{ color: token.colorTextTertiary, fontSize: 10 }} />
    )
  return (
    <div
      style={{
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        gap: 2,
        padding: '2px 4px',
      }}
    >
      <Space size={4}>
        {/* 步骤序号圆圈 / Step number badge */}
        <span
          style={{
            display: 'inline-flex',
            alignItems: 'center',
            justifyContent: 'center',
            width: 18,
            height: 18,
            borderRadius: '50%',
            background: status === 'done' ? token.colorSuccess : token.colorPrimary,
            color: '#fff',
            fontSize: 11,
            fontWeight: 'bold',
            flexShrink: 0,
          }}
        >
          {step}
        </span>
        {icon}
        <span>{name}</span>
      </Space>
      <Space size={3}>
        {statusIcon}
        <span style={{ fontSize: 10, color: token.colorTextTertiary }}>{statusText}</span>
      </Space>
    </div>
  )
}

/**
 * StudioWorkspace - Studio 右侧工作区 / Studio right workspace
 *
 * 中文：渲染项目标题、项目工作进度条与 6 个 Tab。每个 Tab 渲染对应子面板。
 *      Tab 标签显示步骤序号、两行布局与完成状态，进度条联动 6 个步骤。
 * English: Renders project title, project progress bar and 6 tabs. Each tab renders its sub-panel.
 *          Tab labels show step number, two-line layout with completion status; progress bar tracks 6 steps.
 */
const StudioWorkspace: React.FC = () => {
  const { t } = useTranslation(['studio', 'common'])
  const { token } = theme.useToken()
  const {
    currentProject,
    storyDraft,
    availableProviders,
    updateProjectName,
  } = useStudioStore()
  // 资源 store（读取自定义素材数量）/ Resources store (read custom asset count)
  const resStore = useResourcesStore()

  // 挂载时拉取资产分类统计，确保素材状态在页面加载时即准确 / Fetch categories on mount
  useEffect(() => {
    resStore.fetchCategories()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  if (!currentProject) return null

  /** 判定各步骤状态 / Determine status of each step */
  // 步骤1 Agent配置：至少一个 provider 有 key 或为本地 / At least one provider has key or is local
  const configDone = availableProviders.some((p) => p.has_key || p.is_local)
  // 步骤2 Skill技能：默认全启用即为就绪（opt-out 模式）/ Default all-enabled is ready
  const skillsDone = true
  // 步骤3 故事线：草稿非空 / Story draft non-empty
  const storyDone = storyDraft.trim() !== ''
  // 步骤4 项目素材：有自定义/生成的素材即完成 / Done when has custom/generated assets
  const customCount = resStore.categories?.custom_count || 0
  const assetsDone = customCount > 0
  // 步骤5 生成驱动代码：项目 generated_code 非空 / Project has generated_code
  const codegenDone = !!currentProject.generated_code
  // 步骤6 驱动引擎创作：前 5 步全完成即就绪 / Ready when all 5 prior steps done
  const creationsReady = [configDone, skillsDone, storyDone, assetsDone, codegenDone].every(Boolean)

  /** 进度计算 / Progress calculation (6 steps) */
  const steps = [configDone, skillsDone, storyDone, assetsDone, codegenDone, creationsReady]
  const doneCount = steps.filter(Boolean).length
  const prepPercent = (doneCount / 6) * 100
  const allReady = creationsReady

  /** Tab 项配置（6 步新顺序 + 步骤序号 + 状态标签）/ Tab items (6-step new order) */
  const tabItems = [
    {
      key: 'config',
      label: (
        <TabLabel
          step={1}
          icon={<RobotOutlined />}
          name={t('studio:workspace.tab.config')}
          status={configDone ? 'done' : 'pending'}
          statusText={
            configDone
              ? t('studio:workspace.status.done')
              : t('studio:workspace.status.pending')
          }
          token={token}
        />
      ),
      children: <ConfigPanel />,
    },
    {
      key: 'skills',
      label: (
        <TabLabel
          step={2}
          icon={<ThunderboltOutlined />}
          name={t('studio:workspace.tab.skills')}
          status="default"
          statusText={t('studio:workspace.status.defaultConfig')}
          token={token}
        />
      ),
      children: <SkillsPanel />,
    },
    {
      key: 'story',
      label: (
        <TabLabel
          step={3}
          icon={<ReadOutlined />}
          name={t('studio:workspace.tab.story')}
          status={storyDone ? 'done' : 'pending'}
          statusText={
            storyDone
              ? t('studio:workspace.status.done')
              : t('studio:workspace.status.notFilled')
          }
          token={token}
        />
      ),
      children: <StoryPanel />,
    },
    {
      key: 'assets',
      label: (
        <TabLabel
          step={4}
          icon={<AppstoreOutlined />}
          name={t('studio:workspace.tab.assets')}
          status={assetsDone ? 'done' : 'default'}
          statusText={
            assetsDone
              ? t('studio:workspace.status.configured')
              : t('studio:workspace.status.defaultConfig')
          }
          token={token}
        />
      ),
      children: <AssetsPanel />,
    },
    {
      key: 'codegen',
      label: (
        <TabLabel
          step={5}
          icon={<CodeOutlined />}
          name={t('studio:workspace.tab.codegen')}
          status={codegenDone ? 'done' : 'pending'}
          statusText={
            codegenDone
              ? t('studio:workspace.status.done')
              : t('studio:workspace.status.pending')
          }
          token={token}
        />
      ),
      children: <GenerateCodePanel />,
    },
    {
      key: 'creations',
      label: (
        <TabLabel
          step={6}
          icon={<VideoCameraOutlined />}
          name={t('studio:workspace.tab.creations')}
          status={allReady ? 'done' : 'pending'}
          statusText={
            allReady
              ? t('studio:workspace.status.ready')
              : t('studio:workspace.status.waiting')
          }
          token={token}
        />
      ),
      children: <CreationsPanel />,
    },
  ]

  return (
    <div>
      {/* 顶部项目标题（可编辑）/ Top project title (editable) */}
      <Card size="small" style={{ marginBottom: 16, borderRadius: 8 }}>
        <Space size="middle" align="center" wrap>
          <Title
            level={4}
            style={{ margin: 0 }}
            editable={{
              onChange: (value) => {
                if (value.trim() && value !== currentProject.name) {
                  updateProjectName(value)
                }
              },
              triggerType: ['icon', 'text'],
            }}
          >
            {currentProject.name}
          </Title>
          {currentProject.dimension && (
            <Tag color={currentProject.dimension === '3d' ? 'blue' : 'green'}>
              {currentProject.dimension === '3d'
                ? t('studio:projectList.dimension3d')
                : t('studio:projectList.dimension2d')}
            </Tag>
          )}
          <Tag color={STATUS_COLORS[currentProject.status] || 'default'}>
            {currentProject.status}
          </Tag>
        </Space>
      </Card>

      {/* Tabs 工作区（含进度条）/ Tabs workspace (with progress bar) */}
      <Card style={{ borderRadius: 8 }} styles={{ body: { padding: 16 } }}>
        {/* 项目工作进度条 / Project progress bar */}
        <div style={{ marginBottom: 16 }}>
          <div
            style={{
              display: 'flex',
              justifyContent: 'space-between',
              alignItems: 'center',
              marginBottom: 4,
            }}
          >
            <Text strong>{t('studio:workspace.prepProgress')}</Text>
            <Text type="secondary" style={{ fontSize: 12 }}>
              {t('studio:workspace.prepSummary', { done: doneCount, total: 6 })}
            </Text>
          </div>
          <Progress
            percent={prepPercent}
            strokeColor={{ from: '#722ed1', to: '#b37feb' }}
            status={allReady ? 'success' : 'active'}
            format={(percent) => `${percent?.toFixed(2)}%`}
          />
          {allReady && (
            <Alert
              type="success"
              showIcon
              message={t('studio:workspace.prepComplete')}
              style={{ marginTop: 8, borderRadius: 8 }}
            />
          )}
        </div>
        <Tabs items={tabItems} size="small" destroyInactiveTabPane={false} />
      </Card>
    </div>
  )
}

export default StudioWorkspace
