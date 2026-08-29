/**
 * Onboarding.tsx - 首次启动引导 / First-Run Onboarding
 *
 * 中文：检测是否已配置 API Key 和 Godot 路径，未配置则强制引导（2步）。
 *      步骤1：填写 GLM API Key 并测试；步骤2：选择 Godot 路径并检测。
 * English: Checks if API Key and Godot path are configured; if not, forces onboarding (2 steps).
 *          Step 1: enter GLM API Key and test; Step 2: select Godot path and detect.
 */

import React, { useEffect, useState } from 'react'
import {
  Card,
  Steps,
  Button,
  Input,
  Space,
  Typography,
  message,
  Spin,
  Tag,
  theme,
} from 'antd'
import {
  CheckCircleOutlined,
  CloseCircleOutlined,
  FolderOpenOutlined,
  ApiOutlined,
  RocketOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { api } from '../services/api'
import { useAppStore } from '../store/useAppStore'
import {
  type Settings as SettingsType,
  type HealthStatus,
  type TestLLMResponse,
} from '../services/types'

const { Title, Text, Paragraph } = Typography

/**
 * Onboarding - 首次启动引导 / First-run onboarding
 *
 * 中文：两步引导配置，完成后调用 onComplete 进入主界面。
 * English: Two-step onboarding; calls onComplete to enter main UI when done.
 */
const Onboarding: React.FC<{ onComplete: () => void }> = ({ onComplete }) => {
  const { t } = useTranslation(['settings', 'common', 'errors'])
  const { setSettings } = useAppStore()
  // 主题 token / Theme token（适配亮暗模式）
  const { token } = theme.useToken()

  // ===== 步骤状态 / Step state =====
  const [current, setCurrent] = useState(0)
  const [loading, setLoading] = useState(true)
  const [apiKey, setApiKey] = useState('')
  const [godotPath, setGodotPath] = useState('')
  const [testing, setTesting] = useState(false)
  const [testResult, setTestResult] = useState<'success' | 'fail' | null>(null)
  const [detecting, setDetecting] = useState(false)
  const [health, setHealth] = useState<HealthStatus | null>(null)
  const [needOnboarding, setNeedOnboarding] = useState(false)

  // ===== 检测是否需要引导 / Check if onboarding needed =====
  useEffect(() => {
    checkOnboarding()
  }, [])

  /** 检查配置状态 / Check config status */
  const checkOnboarding = async () => {
    setLoading(true)
    try {
      const settings = await api.get<SettingsType>('/settings')
      setSettings(settings)

      // 检查 GLM API Key 与 Godot 路径 / Check GLM API key and Godot path
      const glmProvider = settings.llm.providers['glm']
      const hasApiKey = glmProvider && glmProvider.api_key && !glmProvider.api_key.includes('*')
      const hasGodot = !!settings.paths.godot_bin

      // 预填已有值 / Prefill existing values
      if (glmProvider?.api_key && !glmProvider.api_key.includes('*')) {
        setApiKey(glmProvider.api_key)
      }
      if (settings.paths.godot_bin) {
        setGodotPath(settings.paths.godot_bin)
      }

      if (!hasApiKey || !hasGodot) {
        setNeedOnboarding(true)
        // 跳到对应步骤 / Jump to corresponding step
        setCurrent(!hasApiKey ? 0 : 1)
      } else {
        // 已配置，直接完成 / Already configured, complete directly
        onComplete()
      }
    } catch (err) {
      console.error('检测配置失败 / Check config failed:', err)
      setNeedOnboarding(true)
    } finally {
      setLoading(false)
    }
  }

  /** 保存 API Key / Save API key */
  const handleSaveApiKey = async () => {
    try {
      await api.patch('/settings', {
        llm: {
          providers: {
            glm: { api_key: apiKey, model: 'glm-5.2', base_url: 'https://open.bigmodel.cn/api/paas/v4/' },
          },
        },
      })
    } catch (err) {
      console.error('保存 API Key 失败 / Save API key failed:', err)
    }
  }

  /** 测试 LLM 连接 / Test LLM connection */
  const handleTest = async () => {
    if (!apiKey.trim()) {
      message.warning(t('settings:llm.apiKeyPlaceholder'))
      return
    }
    // 先保存 / Save first
    await handleSaveApiKey()

    setTesting(true)
    setTestResult(null)
    try {
      const res = await api.post<TestLLMResponse>('/settings/llm/test', { provider: 'glm' })
      setTestResult(res.success ? 'success' : 'fail')
      if (res.success) {
        message.success(t('settings:llm.testSuccess'))
      } else {
        message.error(res.message || t('settings:llm.testFail'))
      }
    } catch (err) {
      setTestResult('fail')
      message.error(t('settings:llm.testFail'))
    } finally {
      setTesting(false)
    }
  }

  /** 浏览选择 Godot / Browse Godot */
  const handleBrowse = async () => {
    if (!window.api) return
    const path = await window.api.openFileDialog([
      { name: 'Godot Executable', extensions: ['*'] },
    ])
    if (path) setGodotPath(path)
  }

  /** 保存路径并检测 / Save path and detect */
  const handleDetect = async () => {
    if (!godotPath.trim()) {
      message.warning(t('settings:paths.godotPlaceholder'))
      return
    }
    setDetecting(true)
    try {
      // 保存路径 / Save path
      await api.patch('/settings', { paths: { godot_bin: godotPath } })
      // 检测健康 / Detect health
      const res = await api.get<HealthStatus>('/settings/health')
      setHealth(res)
      if (res.godot.available) {
        message.success(t('settings:paths.valid'))
      } else {
        message.error(t('settings:paths.invalid'))
      }
    } catch (err) {
      console.error('检测失败 / Detect failed:', err)
      message.error(t('errors:loadFailed'))
    } finally {
      setDetecting(false)
    }
  }

  /** 下一步 / Next step */
  const handleNext = () => {
    setCurrent(current + 1)
  }

  /** 完成 / Complete */
  const handleComplete = () => {
    onComplete()
  }

  // 加载中 / Loading
  if (loading) {
    return (
      <div style={{ display: 'flex', justifyContent: 'center', alignItems: 'center', height: '100vh' }}>
        <Spin size="large" />
      </div>
    )
  }

  // 不需要引导 / No onboarding needed
  if (!needOnboarding) {
    return null
  }

  /** 步骤项 / Step items */
  const stepItems = [
    {
      title: t('settings:llm.title'),
      icon: <ApiOutlined />,
    },
    {
      title: t('settings:paths.godot'),
      icon: <FolderOpenOutlined />,
    },
  ]

  /** 当前步骤是否可继续 / Whether current step can proceed */
  const canProceed =
    current === 0 ? testResult === 'success' : health?.godot.available === true

  return (
    <div style={{ maxWidth: 600, margin: '60px auto', padding: 24 }}>
      <Card>
        {/* 标题 / Title */}
        <div style={{ textAlign: 'center', marginBottom: 32 }}>
          <RocketOutlined style={{ fontSize: 48, color: token.colorPrimary }} />
          <Title level={3} style={{ marginTop: 16 }}>
            game2video
          </Title>
          <Text type="secondary">
            {t('settings:title')}
          </Text>
        </div>

        {/* 步骤条 / Steps */}
        <Steps current={current} items={stepItems} style={{ marginBottom: 32 }} />

        {/* 步骤1：API Key / Step 1: API Key */}
        {current === 0 && (
          <div>
            <Paragraph>{t('settings:llm.apiKey')}</Paragraph>
            <Input.Password
              value={apiKey}
              onChange={(e) => setApiKey(e.target.value)}
              placeholder={t('settings:llm.apiKeyPlaceholder')}
              style={{ marginBottom: 16 }}
            />
            <Space style={{ marginBottom: 16 }}>
              <Button
                icon={testResult === 'success' ? <CheckCircleOutlined /> : testResult === 'fail' ? <CloseCircleOutlined /> : <ApiOutlined />}
                onClick={handleTest}
                loading={testing}
              >
                {t('settings:llm.test')}
              </Button>
              {testResult === 'success' && (
                <Tag color="green" icon={<CheckCircleOutlined />}>
                  {t('settings:llm.testSuccess')}
                </Tag>
              )}
              {testResult === 'fail' && (
                <Tag color="red" icon={<CloseCircleOutlined />}>
                  {t('settings:llm.testFail')}
                </Tag>
              )}
            </Space>
            <div style={{ textAlign: 'right' }}>
              <Button type="primary" onClick={handleNext} disabled={!canProceed}>
                {t('common:button.confirm')}
              </Button>
            </div>
          </div>
        )}

        {/* 步骤2：Godot 路径 / Step 2: Godot path */}
        {current === 1 && (
          <div>
            <Paragraph>{t('settings:paths.godot')}</Paragraph>
            <Space.Compact style={{ width: '100%', marginBottom: 16 }}>
              <Input
                value={godotPath}
                onChange={(e) => setGodotPath(e.target.value)}
                placeholder={t('settings:paths.godotPlaceholder')}
              />
              <Button icon={<FolderOpenOutlined />} onClick={handleBrowse}>
                {t('settings:paths.browse')}
              </Button>
            </Space.Compact>
            <Space style={{ marginBottom: 16 }}>
              <Button onClick={handleDetect} loading={detecting}>
                {t('settings:paths.detect')}
              </Button>
              {health?.godot.available && (
                <Tag color="green" icon={<CheckCircleOutlined />}>
                  {t('settings:paths.valid')}
                  {health.godot.version && ` ${health.godot.version}`}
                </Tag>
              )}
              {health && !health.godot.available && (
                <Tag color="red" icon={<CloseCircleOutlined />}>
                  {t('settings:paths.invalid')}
                </Tag>
              )}
            </Space>
            <div style={{ textAlign: 'right' }}>
              <Button type="primary" onClick={handleComplete} disabled={!canProceed}>
                {t('common:button.confirm')}
              </Button>
            </div>
          </div>
        )}
      </Card>
    </div>
  )
}

export default Onboarding
