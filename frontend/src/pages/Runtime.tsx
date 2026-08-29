/**
 * Runtime.tsx - 引擎及模块管理页面 / Engine & Modules Management Page
 *
 * 中文：管理系统运行所需的所有引擎和模块，包括：
 *      - 引擎二进制：Godot、FFmpeg
 *      - Python 包：litellm、python-multipart、edge-tts、py3-tts-wrapper、sherpa-onnx
 *      - Node.js：Node.js 运行时、npm 依赖
 *      每个模块独立安装/下载，底部终端日志同步输出进度。
 * English: Manages all engines and modules required by the system:
 *          - Engine binaries: Godot, FFmpeg
 *          - Python packages: litellm, python-multipart, edge-tts, etc.
 *          - Node.js: Node.js runtime, npm dependencies
 *          Each module installs/downloads independently; terminal log shows synchronized output.
 */

import React, { useEffect, useState } from 'react'
import {
  Card,
  Button,
  Space,
  Tag,
  Row,
  Col,
  message,
  Alert,
  Statistic,
  Typography,
  Spin,
  theme,
} from 'antd'
import {
  DownloadOutlined,
  ReloadOutlined,
  StopOutlined,
  CheckCircleOutlined,
  CloseCircleOutlined,
  ToolOutlined,
  CodeOutlined,
  NodeIndexOutlined,
  CloudServerOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useResourcesStore } from '../store/useResourcesStore'
import TerminalLog from '../components/TerminalLog'
import type { ModuleStatus, ModuleCategory } from '../services/types'

const { Text, Title } = Typography

/**
 * Runtime - 引擎及模块管理页面 / Engine & Modules management page
 *
 * 中文：显示所有系统模块状态，支持独立安装和实时日志。
 * English: Displays all system module status, supports independent install and real-time log.
 */
const Runtime: React.FC = () => {
  const { t } = useTranslation(['resources', 'common'])
  const store = useResourcesStore()
  // 主题 token / Theme token（适配亮暗模式）
  const { token } = theme.useToken()

  // 分类配置 / Category config（使用主题 token 适配亮暗模式）
  // Category config (uses theme token for light/dark mode)
  const CATEGORY_CONFIG: Record<ModuleCategory, { icon: React.ReactNode; color: string; labelKey: string }> = {
    engine: { icon: <ToolOutlined />, color: token.colorPrimary, labelKey: 'resources:modules.categoryEngine' },
    python: { icon: <CodeOutlined />, color: token.colorSuccess, labelKey: 'resources:modules.categoryPython' },
    nodejs: { icon: <NodeIndexOutlined />, color: '#fa8c16', labelKey: 'resources:modules.categoryNodejs' },
  }

  // 当前正在安装的模块 ID / Currently installing module ID
  const [installingModuleId, setInstallingModuleId] = useState<string | null>(null)

  // 页面加载时获取模块状态 / Fetch module status on mount
  useEffect(() => {
    store.fetchModulesStatus()
    store.fetchRuntimeStatus()
    // 组件卸载时清理 SSE / Cleanup SSE on unmount
    return () => {
      store.reset()
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  // 下载状态变化时更新安装模块 ID / Update installing module ID on download status change
  useEffect(() => {
    if (store.downloadStatus === 'done' || store.downloadStatus === 'failed' || store.downloadStatus === 'cancelled') {
      setInstallingModuleId(null)
    }
  }, [store.downloadStatus])

  /** 处理模块安装/下载 / Handle module install/download */
  const handleInstall = async (module: ModuleStatus) => {
    // Node.js 无法自动安装，仅检测 / Node.js cannot be auto-installed, check only
    if (module.install_type === 'check-only' && module.installed) {
      message.info(t('resources:modules.nodeInstalled'))
      return
    }

    setInstallingModuleId(module.id)
    try {
      await store.startModuleInstall(module.id)
    } catch (err) {
      setInstallingModuleId(null)
      console.error(err)
    }
  }

  /** 处理取消安装 / Handle cancel install */
  const handleCancel = () => {
    store.cancelDownload()
    setInstallingModuleId(null)
    message.info(t('resources:runtime.downloadCancelled'))
  }

  /** 处理刷新 / Handle refresh */
  const handleRefresh = () => {
    store.fetchModulesStatus()
    store.fetchRuntimeStatus()
  }

  /** 渲染模块卡片 / Render module card */
  const renderModuleCard = (module: ModuleStatus) => {
    const catConfig = CATEGORY_CONFIG[module.category] || CATEGORY_CONFIG.engine
    const isInstalling = installingModuleId === module.id
    const isAnyInstalling = store.downloadStatus === 'running'
    const isDisabled = isAnyInstalling && !isInstalling

    // 按钮文本 / Button text
    let buttonText: string
    if (module.install_type === 'check-only') {
      buttonText = module.installed ? t('resources:modules.checkAgain') : t('resources:modules.check')
    } else if (module.installed) {
      buttonText = t('resources:modules.reinstall')
    } else {
      buttonText = module.install_type === 'download'
        ? t('resources:modules.download')
        : t('resources:modules.install')
    }

    return (
      <Card
        key={module.id}
        size="small"
        style={{
          height: '100%',
          borderColor: module.installed ? '#d9f7be' : '#ffccc7',
          opacity: isDisabled ? 0.6 : 1,
        }}
      >
        {/* 标题行：图标 + 名称 + 状态 / Title row: icon + name + status */}
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 8 }}>
          <Space size={6}>
            <span style={{ color: catConfig.color, fontSize: 16 }}>{catConfig.icon}</span>
            <Text strong style={{ fontSize: 14 }}>{module.name}</Text>
          </Space>
          {module.installed ? (
            <Tag color="success" icon={<CheckCircleOutlined />} style={{ margin: 0 }}>
              {t('resources:modules.installed')}
            </Tag>
          ) : (
            <Tag color="error" icon={<CloseCircleOutlined />} style={{ margin: 0 }}>
              {t('resources:modules.notInstalled')}
            </Tag>
          )}
        </div>

        {/* 描述 / Description */}
        <Text type="secondary" style={{ fontSize: 12, display: 'block', marginBottom: 8, minHeight: 32 }}>
          {module.description}
        </Text>

        {/* 版本 / Version */}
        {module.version && (
          <div style={{ marginBottom: 8 }}>
            <Text type="secondary" style={{ fontSize: 11 }}>
              {t('resources:modules.version')}: <Text code style={{ fontSize: 11 }}>{module.version}</Text>
            </Text>
          </div>
        )}

        {/* 安装类型标签 / Install type tag */}
        <div style={{ marginBottom: 8 }}>
          <Tag style={{ fontSize: 11 }}>
            {module.install_type === 'download' && t('resources:modules.typeDownload')}
            {module.install_type === 'pip' && t('resources:modules.typePip')}
            {module.install_type === 'pip-all' && t('resources:modules.typePipAll')}
            {module.install_type === 'npm' && t('resources:modules.typeNpm')}
            {module.install_type === 'check-only' && t('resources:modules.typeCheck')}
          </Tag>
        </div>

        {/* 操作按钮 / Action button */}
        <Space>
          <Button
            type={module.installed ? 'default' : 'primary'}
            size="small"
            icon={module.install_type === 'download' ? <DownloadOutlined /> : <ReloadOutlined />}
            loading={isInstalling}
            disabled={isDisabled}
            onClick={() => handleInstall(module)}
          >
            {buttonText}
          </Button>
        </Space>
      </Card>
    )
  }

  /** 渲染分类区块 / Render category section */
  const renderCategorySection = (category: ModuleCategory) => {
    const modules = store.modulesStatus?.filter((m) => m.category === category) || []
    if (modules.length === 0) return null

    const catConfig = CATEGORY_CONFIG[category]
    const installedCount = modules.filter((m) => m.installed).length

    return (
      <div key={category} style={{ marginBottom: 16 }}>
        <div style={{ display: 'flex', alignItems: 'center', marginBottom: 8 }}>
          <span style={{ color: catConfig.color, marginRight: 8, fontSize: 16 }}>{catConfig.icon}</span>
          <Text strong>{t(catConfig.labelKey)}</Text>
          <Tag style={{ marginLeft: 8 }}>
            {installedCount} / {modules.length}
          </Tag>
        </div>
        <Row gutter={[12, 12]}>
          {modules.map((module) => (
            <Col key={module.id} xs={24} sm={12} lg={8}>
              {renderModuleCard(module)}
            </Col>
          ))}
        </Row>
      </div>
    )
  }

  const summary = store.modulesSummary

  return (
    <div style={{ maxWidth: 1200, margin: '0 auto' }}>
      {/* 标题栏 / Title bar */}
      <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', marginBottom: 16 }}>
        <Title level={4} style={{ margin: 0 }}>
          {t('resources:modules.title')}
        </Title>
        <Button
          icon={<ReloadOutlined />}
          onClick={handleRefresh}
          loading={store.loadingModules}
        >
          {t('resources:button.refresh')}
        </Button>
      </div>

      {/* 统计概览 / Summary statistics */}
      <Card style={{ marginBottom: 16 }}>
        <Row gutter={24}>
          <Col span={6}>
            <Statistic
              title={t('resources:modules.totalModules')}
              value={summary?.total || 0}
              prefix={<CloudServerOutlined />}
            />
          </Col>
          <Col span={6}>
            <Statistic
              title={t('resources:modules.installedModules')}
              value={summary?.installed || 0}
              valueStyle={{ color: token.colorSuccess }}
              prefix={<CheckCircleOutlined />}
            />
          </Col>
          <Col span={6}>
            <Statistic
              title={t('resources:modules.missingModules')}
              value={summary?.missing || 0}
              valueStyle={{ color: summary?.missing ? token.colorError : token.colorSuccess }}
              prefix={<CloseCircleOutlined />}
            />
          </Col>
          <Col span={6}>
            <Statistic
              title={t('resources:modules.healthRate')}
              value={summary ? Math.round((summary.installed / summary.total) * 100) : 0}
              suffix="%"
            />
          </Col>
        </Row>
      </Card>

      {/* 轻量版提示 / Lite build notice */}
      {store.runtimeStatus?.is_lite && (
        <Alert
          type="info"
          showIcon
          message={t('resources:runtime.liteMode')}
          description={t('resources:runtime.liteModeHint')}
          style={{ marginBottom: 16 }}
        />
      )}

      {/* 模块卡片 / Module cards */}
      <Spin spinning={store.loadingModules}>
        {store.modulesStatus ? (
          <>
            {renderCategorySection('engine')}
            {renderCategorySection('python')}
            {renderCategorySection('nodejs')}
          </>
        ) : (
          <Card>
            <div style={{ textAlign: 'center', padding: 40, color: token.colorTextTertiary }}>
              {t('resources:modules.loading')}
            </div>
          </Card>
        )}
      </Spin>

      {/* 取消安装按钮 / Cancel install button */}
      {store.downloadStatus === 'running' && (
        <div style={{ marginTop: 16, textAlign: 'center' }}>
          <Button
            danger
            icon={<StopOutlined />}
            onClick={handleCancel}
          >
            {t('resources:modules.cancelInstall')}
          </Button>
        </div>
      )}

      {/* 终端日志 / Terminal log */}
      <Card
        title={t('resources:terminal.title')}
        style={{ marginTop: 16 }}
      >
        <TerminalLog
          events={store.downloadEvents}
          progress={store.downloadProgress}
          status={store.downloadStatus}
          onClear={() => store.clearEvents()}
          height={350}
        />
      </Card>
    </div>
  )
}

export default Runtime
