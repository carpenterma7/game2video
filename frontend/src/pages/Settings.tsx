/**
 * Settings.tsx - 设置页面 / Settings Page
 *
 * 中文：Tabs 分页：路径 / 成本 / 语言。
 *      AI 模型配置已提取到独立页面 /ai-model，语音配置已提取到 /voice。
 *      本页面仅保留路径检测、成本统计、语言切换。
 * English: Tabs: Paths / Cost / Language.
 *          AI model config has been extracted to /ai-model, voice config to /voice.
 *          This page only retains path detection, cost stats, and language switch.
 */

import React, { useEffect, useState, useCallback } from 'react'
import {
  Card,
  Tabs,
  Form,
  Select,
  Button,
  Space,
  Typography,
  message,
  Statistic,
  Row,
  Col,
  Tag,
  Spin,
} from 'antd'
import {
  CheckCircleOutlined,
  CloseCircleOutlined,
  ReloadOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { api } from '../services/api'
import { useAppStore } from '../store/useAppStore'
import {
  type Settings as SettingsType,
  type HealthStatus,
} from '../services/types'

const { Text, Title } = Typography

/**
 * Settings - 设置页面 / Settings page
 *
 * 中文：管理路径检测、成本统计、语言切换。
 * English: Manages path detection, cost stats, and language switch.
 */
const Settings: React.FC = () => {
  const { t, i18n } = useTranslation(['settings', 'common'])
  const { lang, setLang, setSettings, settings: globalSettings } = useAppStore()

  // ===== 数据状态 / Data state =====
  const [health, setHealth] = useState<HealthStatus | null>(null)
  const [loading, setLoading] = useState(false)

  // ===== 加载设置 / Load settings =====
  const loadSettings = useCallback(async () => {
    setLoading(true)
    try {
      const settingsRes = await api.get<SettingsType>('/settings')
      setSettings(settingsRes)
    } catch (err) {
      console.error('加载设置失败 / Load settings failed:', err)
      message.error(t('errors:loadFailed'))
    } finally {
      setLoading(false)
    }
  }, [setSettings, t])

  useEffect(() => {
    loadSettings()
  }, [loadSettings])

  // 页面加载时检测健康状态 / Detect health on mount
  useEffect(() => {
    detectHealth()
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [])

  /** 检测系统健康 / Detect system health */
  const detectHealth = async () => {
    try {
      const res = await api.get<HealthStatus>('/settings/health')
      setHealth(res)
    } catch (err) {
      console.error('检测失败 / Detect failed:', err)
      message.error(t('errors:loadFailed'))
    }
  }

  /** 切换语言 / Switch language */
  const handleLangChange = (value: 'zh-CN' | 'en-US') => {
    setLang(value)
    i18n.changeLanguage(value)
    message.success(t('settings:language.switched'))
  }

  // ===== Tab 项 / Tab items =====
  const tabItems = [
    {
      key: 'paths',
      label: t('settings:tabs.paths'),
      children: (
        <div>
          {/* 内置说明 / Bundled notice */}
          <Space style={{ marginBottom: 16 }}>
            <Tag color="blue">{t('settings:paths.bundled')}</Tag>
            <Text type="secondary" style={{ fontSize: 12 }}>
              {t('settings:paths.bundledDesc')}
            </Text>
          </Space>

          {/* 检测结果 / Detection result */}
          <Spin spinning={loading}>
            <Row gutter={[16, 16]}>
              <Col span={12}>
                <Card size="small" title={t('settings:paths.godot')}>
                  {health ? (
                    <Space direction="vertical" size={4}>
                      <Tag color={health.godot.available ? 'green' : 'red'} icon={
                        health.godot.available ? <CheckCircleOutlined /> : <CloseCircleOutlined />
                      }>
                        {health.godot.available ? t('settings:paths.valid') : t('settings:paths.invalid')}
                        {health.godot.version && ` · ${health.godot.version}`}
                      </Tag>
                      {health.godot.path && (
                        <Text type="secondary" style={{ fontSize: 11, wordBreak: 'break-all' }}>
                          {t('settings:paths.resolvedPath')}: {health.godot.path}
                        </Text>
                      )}
                    </Space>
                  ) : (
                    <Text type="secondary">{t('settings:paths.notDetected')}</Text>
                  )}
                </Card>
              </Col>
              <Col span={12}>
                <Card size="small" title={t('settings:paths.ffmpeg')}>
                  {health ? (
                    <Space direction="vertical" size={4}>
                      <Tag color={health.ffmpeg.available ? 'green' : 'red'} icon={
                        health.ffmpeg.available ? <CheckCircleOutlined /> : <CloseCircleOutlined />
                      }>
                        {health.ffmpeg.available ? t('settings:paths.valid') : t('settings:paths.invalid')}
                      </Tag>
                      {health.ffmpeg.path && (
                        <Text type="secondary" style={{ fontSize: 11, wordBreak: 'break-all' }}>
                          {t('settings:paths.resolvedPath')}: {health.ffmpeg.path}
                        </Text>
                      )}
                    </Space>
                  ) : (
                    <Text type="secondary">{t('settings:paths.notDetected')}</Text>
                  )}
                </Card>
              </Col>
            </Row>
          </Spin>

          <Space style={{ marginTop: 16 }}>
            <Button icon={<ReloadOutlined />} onClick={detectHealth}>
              {t('settings:paths.detect')}
            </Button>
          </Space>
        </div>
      ),
    },
    {
      key: 'cost',
      label: t('settings:tabs.cost'),
      children: (
        <Row gutter={16}>
          <Col span={8}>
            <Card>
              <Statistic
                title={t('settings:cost.total')}
                value={globalSettings ? 0 : 0}
                prefix="¥"
                precision={2}
              />
            </Card>
          </Col>
          <Col span={8}>
            <Card>
              <Statistic title={t('settings:cost.tokens')} value={0} />
            </Card>
          </Col>
          <Col span={8}>
            <Card>
              <Statistic title={t('settings:cost.count')} value={0} />
            </Card>
          </Col>
          <Col span={24}>
            <Text type="secondary" style={{ fontSize: 12 }}>
              {t('settings:cost.input')} / {t('settings:cost.output')}
            </Text>
          </Col>
        </Row>
      ),
    },
    {
      key: 'language',
      label: t('settings:tabs.language'),
      children: (
        <Form layout="vertical">
          <Form.Item label={t('settings:language.label')}>
            <Select
              value={lang}
              onChange={handleLangChange}
              style={{ width: 200 }}
              options={[
                { value: 'zh-CN', label: t('common:lang.zh') },
                { value: 'en-US', label: t('common:lang.en') },
              ]}
            />
          </Form.Item>
        </Form>
      ),
    },
  ]

  return (
    <div style={{ maxWidth: 800, margin: '0 auto' }}>
      <Title level={4} style={{ marginBottom: 16 }}>
        {t('settings:title')}
      </Title>
      <Card>
        <Tabs items={tabItems} />
      </Card>
    </div>
  )
}

export default Settings
