/**
 * AIModel.tsx - AI 模型配置页面 / AI Model Configuration Page
 *
 * 中文：独立的 LLM 配置页面。将所有 litellm 服务商以行式列表展示（按类型分组），
 *      用户点击某行后，下方表单联动显示该服务商的配置。
 *      三大分类：云端服务商、本地模型、自定义服务商。
 *      支持搜索、类型筛选。智谱 GLM 区分标准 API 和 Coding Plan（不同端点）。
 * English: Standalone LLM config page. All litellm providers shown as row-based list
 *          (grouped by type). Clicking a row updates the form below.
 *          Three categories: Cloud, Local, Custom.
 *          Supports search and type filtering. Zhipu GLM distinguishes standard API
 *          from Coding Plan (different endpoints).
 */

import React, { useEffect, useState, useCallback, useMemo } from 'react'
import {
  Card,
  Form,
  Input,
  Button,
  Select,
  Space,
  Typography,
  message,
  Tag,
  Spin,
  Row,
  Col,
  Segmented,
  Empty,
  theme,
} from 'antd'
import {
  CheckCircleFilled,
  CloseCircleOutlined,
  ApiOutlined,
  LinkOutlined,
  CloudOutlined,
  DesktopOutlined,
  PlusOutlined,
  SearchOutlined,
  EditOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { api, getProviderCatalog } from '../services/api'
import { useAppStore } from '../store/useAppStore'
import {
  type Settings as SettingsType,
  type TestLLMResponse,
  type ProviderCatalogEntry,
  type ProviderCatalogResponse,
} from '../services/types'

const { Text, Title } = Typography

/** 自定义服务商的虚拟 key / Virtual key for custom provider */
const CUSTOM_PROVIDER_KEY = '__custom__'

/**
 * AIModel - AI 模型配置页面 / AI model configuration page
 *
 * 中文：行式列表展示所有服务商，点击选择后下方表单联动。
 *      三大分类：云端、本地、自定义。
 * English: Row-based list of all providers; clicking selects and the form below updates.
 *          Three categories: Cloud, Local, Custom.
 */
const AIModel: React.FC = () => {
  const { t } = useTranslation(['settings', 'common', 'errors'])
  const { setSettings: setGlobalSettings } = useAppStore()
  // 主题 token / Theme token（适配亮暗模式）
  const { token } = theme.useToken()

  // ===== 数据状态 / Data state =====
  const [settings, setLocalSettings] = useState<SettingsType | null>(null)
  const [catalog, setCatalog] = useState<ProviderCatalogResponse | null>(null)
  const [loading, setLoading] = useState(false)

  // ===== 选择与筛选状态 / Selection & filter state =====
  const [selectedProvider, setSelectedProvider] = useState<string>('')
  const [searchText, setSearchText] = useState('')
  const [typeFilter, setTypeFilter] = useState<string>('all')

  // ===== 表单状态 / Form state =====
  const [apiKey, setApiKey] = useState('')
  const [apiKeyModified, setApiKeyModified] = useState(false)
  const [model, setModel] = useState('')
  const [baseUrl, setBaseUrl] = useState('')

  // 自定义服务商字段 / Custom provider fields
  const [customName, setCustomName] = useState('')
  const [customPrefix, setCustomPrefix] = useState('')
  const [customDisplayName, setCustomDisplayName] = useState('')

  // ===== UI 状态 / UI state =====
  const [testing, setTesting] = useState(false)
  const [testResult, setTestResult] = useState<'success' | 'fail' | null>(null)

  // ===== 加载数据 / Load data =====
  const loadData = useCallback(async () => {
    setLoading(true)
    try {
      const [settingsRes, catalogRes] = await Promise.all([
        api.get<SettingsType>('/settings'),
        getProviderCatalog().catch(() => null),
      ])
      setLocalSettings(settingsRes)
      setGlobalSettings(settingsRes)
      if (catalogRes) setCatalog(catalogRes)

      const activeProvider = settingsRes.llm.provider
      setSelectedProvider(activeProvider)
      initFormFromProvider(activeProvider, settingsRes, catalogRes)
    } catch (err) {
      console.error('加载设置失败 / Load settings failed:', err)
      message.error(t('errors:loadFailed'))
    } finally {
      setLoading(false)
    }
  }, [setGlobalSettings, t])

  useEffect(() => {
    loadData()
  }, [loadData])

  /** 从 Provider 初始化表单 / Initialize form from provider */
  const initFormFromProvider = (
    name: string,
    settingsData: SettingsType | null,
    catalogData: ProviderCatalogResponse | null,
  ) => {
    setTestResult(null)
    setApiKeyModified(false)

    if (name === CUSTOM_PROVIDER_KEY) {
      setCustomName('')
      setCustomPrefix('')
      setCustomDisplayName('')
      setApiKey('')
      setModel('')
      setBaseUrl('')
      return
    }

    const savedProvider = settingsData?.llm.providers[name]
    const catalogEntry = catalogData?.providers.find((p) => p.name === name)

    if (savedProvider) {
      setApiKey(savedProvider.api_key)
      setModel(savedProvider.model)
      setBaseUrl(savedProvider.base_url)
    } else if (catalogEntry) {
      setApiKey('')
      setModel(catalogEntry.default_model)
      setBaseUrl(catalogEntry.base_url)
    }
  }

  /** 选择 Provider / Select a provider */
  const handleSelectProvider = (name: string) => {
    setSelectedProvider(name)
    initFormFromProvider(name, settings, catalog)
  }

  /** 当前选中的目录条目 / Current selected catalog entry */
  const currentEntry = useMemo<ProviderCatalogEntry | null>(() => {
    if (!catalog || selectedProvider === CUSTOM_PROVIDER_KEY) return null
    return catalog.providers.find((p) => p.name === selectedProvider) || null
  }, [catalog, selectedProvider])

  const isCustom = selectedProvider === CUSTOM_PROVIDER_KEY

  /** 搜索匹配 / Search match */
  const matchesSearch = useCallback(
    (entry: ProviderCatalogEntry) => {
      if (!searchText) return true
      const q = searchText.toLowerCase()
      return (
        entry.display_name.toLowerCase().includes(q) ||
        entry.name.toLowerCase().includes(q) ||
        entry.litellm_prefix.toLowerCase().includes(q) ||
        entry.supported_models.some((m) => m.toLowerCase().includes(q))
      )
    },
    [searchText],
  )

  /** 过滤后的云端服务商 / Filtered cloud providers */
  const filteredCloud = useMemo(() => {
    if (!catalog) return []
    return catalog.by_region.cloud.filter(matchesSearch)
  }, [catalog, matchesSearch])

  /** 过滤后的本地模型 / Filtered local providers */
  const filteredLocal = useMemo(() => {
    if (!catalog) return []
    return catalog.by_region.local.filter(matchesSearch)
  }, [catalog, matchesSearch])

  /** Provider 是否已配置 / Is provider configured */
  const isConfigured = useCallback(
    (name: string) => !!settings?.llm.providers[name],
    [settings],
  )

  /** Provider 是否为当前使用 / Is provider active */
  const isActive = useCallback(
    (name: string) => settings?.llm.provider === name,
    [settings],
  )

  /** 保存 Provider 配置 / Save provider config */
  const saveProviderConfig = async (): Promise<string | null> => {
    let providerName: string
    let providerData: Record<string, unknown>

    if (isCustom) {
      if (!customName.trim() || !customPrefix.trim() || !model.trim()) {
        message.error(t('settings:llm.customRequired'))
        return null
      }
      providerName = customName.trim()
      providerData = {
        type: 'litellm',
        litellm_prefix: customPrefix.trim(),
        base_url: baseUrl,
        api_key: apiKey,
        model: model,
        name: customDisplayName.trim() || customName.trim(),
        region: 'cloud',
        features: [],
        docs_url: '',
        is_local: false,
      }
    } else {
      if (!currentEntry) return null
      providerName = selectedProvider
      const wasConfigured = isConfigured(providerName)

      providerData = {
        type: 'litellm',
        litellm_prefix: currentEntry.litellm_prefix,
        base_url: baseUrl,
        model: model,
        name: currentEntry.display_name,
      }

      // api_key 处理：新服务商总是发送；已配置的仅在用户修改时发送
      if (!wasConfigured || apiKeyModified) {
        providerData.api_key = apiKey
      }

      // 新服务商需要完整元数据 / New providers need full metadata
      if (!wasConfigured) {
        providerData.api_key_env = currentEntry.api_key_env
        providerData.region = currentEntry.region
        providerData.features = currentEntry.features
        providerData.docs_url = currentEntry.docs_url
        providerData.is_local = currentEntry.is_local
      }
    }

    try {
      await api.patch('/settings', {
        llm: {
          providers: {
            [providerName]: providerData,
          },
        },
      })
      return providerName
    } catch (err) {
      console.error('保存 Provider 配置失败 / Save provider failed:', err)
      message.error(t('settings:saveFail'))
      return null
    }
  }

  /** 测试连接 / Test connection */
  const handleTest = async () => {
    const providerName = await saveProviderConfig()
    if (!providerName) return

    setTesting(true)
    setTestResult(null)
    try {
      const res = await api.post<TestLLMResponse>('/settings/llm/test', {
        provider: providerName,
      })
      setTestResult(res.success ? 'success' : 'fail')
      if (res.success) {
        message.success(t('settings:llm.testSuccess'))
      } else {
        message.error(res.message || t('settings:llm.testFail'))
      }
    } catch {
      setTestResult('fail')
      message.error(t('settings:llm.testFail'))
    } finally {
      setTesting(false)
    }
  }

  /** 使用此 Provider / Use this provider */
  const handleUse = async () => {
    const providerName = await saveProviderConfig()
    if (!providerName) return

    try {
      await api.post('/settings/llm/use', { provider: providerName })
      message.success(t('settings:llm.used'))
      await loadData()
    } catch (err) {
      console.error('切换 Provider 失败 / Switch provider failed:', err)
      message.error(t('errors:submitFailed'))
    }
  }

  /**
   * 渲染服务商行 / Render provider row
   * 中文：每行一个服务商，包含选择指示器、名称、前缀、模型数、状态标签、文档链接
   * English: One provider per row with selection indicator, name, prefix, model count, status tags, docs link
   */
  const renderProviderRow = (entry: ProviderCatalogEntry) => {
    const active = isActive(entry.name)
    const configured = isConfigured(entry.name)
    const selected = selectedProvider === entry.name
    const hasKey = configured && !!settings?.llm.providers[entry.name]?.api_key
    const isLocal = entry.is_local
    const isCodingPlan = entry.name === 'glm_coding'

    return (
      <div
        key={entry.name}
        onClick={() => handleSelectProvider(entry.name)}
        style={{
          display: 'flex',
          alignItems: 'center',
          padding: '10px 12px',
          cursor: 'pointer',
          borderBottom: `1px solid ${token.colorBorderSecondary}`,
          backgroundColor: selected ? token.colorPrimaryBg : active ? token.colorSuccessBg : 'transparent',
          borderLeft: active
            ? `3px solid ${token.colorSuccess}`
            : selected
              ? `3px solid ${token.colorPrimary}`
              : '3px solid transparent',
          transition: 'background-color 0.2s',
        }}
        onMouseEnter={(e) => {
          if (!selected && !active) e.currentTarget.style.backgroundColor = token.colorFillQuaternary
        }}
        onMouseLeave={(e) => {
          if (!selected && !active) e.currentTarget.style.backgroundColor = 'transparent'
        }}
      >
        {/* 选择指示器 / Selection indicator */}
        <div style={{ marginRight: 10, flexShrink: 0, width: 18 }}>
          {selected ? (
            <CheckCircleFilled style={{ color: token.colorPrimary, fontSize: 16 }} />
          ) : (
            <div
              style={{
                width: 16,
                height: 16,
                borderRadius: '50%',
                border: `2px solid ${token.colorBorder}`,
              }}
            />
          )}
        </div>

        {/* 服务商名称（自适应宽度）/ Provider name (flex-grow) */}
        <div style={{ flex: 1, minWidth: 0, marginRight: 12 }}>
          <Text strong ellipsis style={{ fontSize: 13 }}>
            {entry.display_name}
          </Text>
          {isCodingPlan && (
            <Tag color="purple" style={{ marginLeft: 6, fontSize: 10 }}>
              Coding Plan
            </Tag>
          )}
        </div>

        {/* LiteLLM 前缀 / LiteLLM prefix */}
        <div style={{ width: 110, flexShrink: 0, marginRight: 8 }}>
          <Text type="secondary" style={{ fontSize: 11, fontFamily: 'monospace' }}>
            {entry.litellm_prefix}
          </Text>
        </div>

        {/* 模型数量 / Model count */}
        <div style={{ width: 70, flexShrink: 0, marginRight: 8 }}>
          <Text type="secondary" style={{ fontSize: 11 }}>
            {entry.default_model === 'custom-model'
              ? t('settings:llm.customModel')
              : `${entry.supported_models.length} ${t('settings:llm.models')}`}
          </Text>
        </div>

        {/* 状态标签 / Status tags */}
        <div style={{ width: 90, flexShrink: 0, marginRight: 8 }}>
          {active ? (
            <Tag color="green" style={{ fontSize: 10, margin: 0 }}>
              {t('settings:llm.used')}
            </Tag>
          ) : configured ? (
            <Tag color="blue" style={{ fontSize: 10, margin: 0 }}>
              {hasKey ? t('settings:llm.hasKey') : t('settings:llm.noKey')}
            </Tag>
          ) : isLocal ? (
            <Tag color="default" style={{ fontSize: 10, margin: 0 }}>
              {t('settings:llm.local')}
            </Tag>
          ) : (
            <Tag style={{ fontSize: 10, margin: 0, color: token.colorTextTertiary }}>
              {t('settings:llm.notConfigured')}
            </Tag>
          )}
        </div>

        {/* 文档链接 / Docs link */}
        {entry.docs_url && (
          <a
            href={entry.docs_url}
            target="_blank"
            rel="noopener noreferrer"
            onClick={(e) => e.stopPropagation()}
            style={{ flexShrink: 0, color: token.colorTextSecondary }}
          >
            <LinkOutlined />
          </a>
        )}
      </div>
    )
  }

  /** 渲染自定义服务商行 / Render custom provider row */
  const renderCustomRow = () => {
    const selected = isCustom
    return (
      <div
        onClick={() => handleSelectProvider(CUSTOM_PROVIDER_KEY)}
        style={{
          display: 'flex',
          alignItems: 'center',
          padding: '10px 12px',
          cursor: 'pointer',
          borderBottom: `1px solid ${token.colorBorderSecondary}`,
          backgroundColor: selected ? token.colorPrimaryBg : 'transparent',
          borderLeft: selected ? `3px solid ${token.colorPrimary}` : '3px solid transparent',
          transition: 'background-color 0.2s',
        }}
        onMouseEnter={(e) => {
          if (!selected) e.currentTarget.style.backgroundColor = token.colorFillQuaternary
        }}
        onMouseLeave={(e) => {
          if (!selected) e.currentTarget.style.backgroundColor = 'transparent'
        }}
      >
        {/* 选择指示器 / Selection indicator */}
        <div style={{ marginRight: 10, flexShrink: 0, width: 18 }}>
          {selected ? (
            <CheckCircleFilled style={{ color: token.colorPrimary, fontSize: 16 }} />
          ) : (
            <div
              style={{
                width: 16,
                height: 16,
                borderRadius: '50%',
                border: `2px dashed ${token.colorBorder}`,
              }}
            />
          )}
        </div>

        {/* 名称 / Name */}
        <div style={{ flex: 1, minWidth: 0, marginRight: 12 }}>
          <Text strong style={{ fontSize: 13 }}>
            <PlusOutlined style={{ marginRight: 4 }} />
            {t('settings:llm.customProvider')}
          </Text>
        </div>

        {/* 描述 / Description */}
        <div style={{ flexShrink: 0 }}>
          <Text type="secondary" style={{ fontSize: 11 }}>
            {t('settings:llm.customProviderDesc')}
          </Text>
        </div>

        {/* 标签 / Tag */}
        <div style={{ width: 90, flexShrink: 0, marginLeft: 8 }}>
          <Tag color="orange" style={{ fontSize: 10, margin: 0 }}>
            <EditOutlined style={{ marginRight: 2 }} />
            {t('settings:llm.custom')}
          </Tag>
        </div>
      </div>
    )
  }

  /** 渲染分区标题 / Render section header */
  const renderSectionHeader = (icon: React.ReactNode, title: string, count: number) => (
    <div
      style={{
        display: 'flex',
        alignItems: 'center',
        padding: '8px 12px',
        backgroundColor: token.colorFillQuaternary,
        borderBottom: `2px solid ${token.colorBorderSecondary}`,
      }}
    >
      <Space>
        {icon}
        <Text strong>{title}</Text>
        <Tag style={{ margin: 0 }}>{count}</Tag>
      </Space>
    </div>
  )

  // 判断模型字段是否使用下拉 / Determine if model field uses dropdown
  const useModelSelect =
    currentEntry &&
    currentEntry.supported_models.length > 0 &&
    currentEntry.default_model !== 'custom-model'

  // 是否显示各分区 / Whether to show each section
  const showCloud = typeFilter === 'all' || typeFilter === 'cloud'
  const showLocal = typeFilter === 'all' || typeFilter === 'local'
  const showCustom = typeFilter === 'all' || typeFilter === 'custom'

  // 搜索结果是否为空 / Whether search results are empty
  const noResults =
    !loading &&
    searchText &&
    filteredCloud.length === 0 &&
    filteredLocal.length === 0

  return (
    <div style={{ maxWidth: 1200, margin: '0 auto' }}>
      {/* 页面标题 / Page header */}
      <div style={{ marginBottom: 16 }}>
        <Title level={4} style={{ marginBottom: 4 }}>
          {t('settings:tabs.llm')}
        </Title>
        <Text type="secondary">{t('settings:llm.pageSubtitle')}</Text>
      </div>

      <Card>
        <Spin spinning={loading}>
          {/* 搜索与类型筛选 / Search & type filter */}
          <div style={{ marginBottom: 16 }}>
            <Row gutter={[12, 12]} align="middle">
              <Col flex="auto">
                <Input
                  prefix={<SearchOutlined />}
                  placeholder={t('settings:llm.searchPlaceholder')}
                  value={searchText}
                  onChange={(e) => setSearchText(e.target.value)}
                  allowClear
                />
              </Col>
              <Col>
                <Segmented
                  value={typeFilter}
                  onChange={(val) => setTypeFilter(val as string)}
                  options={[
                    { label: t('settings:llm.typeAll'), value: 'all' },
                    { label: t('settings:llm.typeCloud'), value: 'cloud' },
                    { label: t('settings:llm.typeLocal'), value: 'local' },
                    { label: t('settings:llm.typeCustom'), value: 'custom' },
                  ]}
                />
              </Col>
            </Row>
          </div>

          {/* 服务商列表 / Provider list */}
          {noResults ? (
            <Empty description={t('settings:llm.noResults')} style={{ padding: 40 }} />
          ) : (
            <div
              style={{
                border: `1px solid ${token.colorBorderSecondary}`,
                borderRadius: 6,
                overflow: 'hidden',
              }}
            >
              {/* 云端服务商 / Cloud providers */}
              {showCloud && filteredCloud.length > 0 && (
                <div>
                  {renderSectionHeader(
                    <CloudOutlined style={{ color: token.colorPrimary }} />,
                    t('settings:llm.typeCloud'),
                    filteredCloud.length,
                  )}
                  {filteredCloud.map(renderProviderRow)}
                </div>
              )}

              {/* 本地模型 / Local models */}
              {showLocal && filteredLocal.length > 0 && (
                <div>
                  {renderSectionHeader(
                    <DesktopOutlined style={{ color: token.colorTextSecondary }} />,
                    t('settings:llm.typeLocal'),
                    filteredLocal.length,
                  )}
                  {filteredLocal.map(renderProviderRow)}
                </div>
              )}

              {/* 自定义服务商 / Custom provider */}
              {showCustom && (
                <div>
                  {renderSectionHeader(
                    <EditOutlined style={{ color: '#fa8c16' }} />,
                    t('settings:llm.typeCustom'),
                    0,
                  )}
                  {renderCustomRow()}
                </div>
              )}
            </div>
          )}

          {/* 配置表单 / Configuration form */}
          {selectedProvider && (
            <Card
              type="inner"
              title={
                <Space>
                  <ApiOutlined />
                  {isCustom ? (
                    <span>{t('settings:llm.customProvider')}</span>
                  ) : (
                    <span>{currentEntry?.display_name || selectedProvider}</span>
                  )}
                </Space>
              }
              style={{ marginTop: 16 }}
            >
              <Form layout="vertical">
                {/* 自定义服务商额外字段 / Custom provider extra fields */}
                {isCustom && (
                  <Row gutter={16}>
                    <Col span={8}>
                      <Form.Item label={t('settings:llm.customName')} required>
                        <Input
                          value={customName}
                          onChange={(e) => setCustomName(e.target.value)}
                          placeholder="my-llm"
                        />
                      </Form.Item>
                    </Col>
                    <Col span={8}>
                      <Form.Item label={t('settings:llm.customPrefix')} required>
                        <Input
                          value={customPrefix}
                          onChange={(e) => setCustomPrefix(e.target.value)}
                          placeholder="openai_like"
                        />
                      </Form.Item>
                    </Col>
                    <Col span={8}>
                      <Form.Item label={t('settings:llm.customDisplayName')}>
                        <Input
                          value={customDisplayName}
                          onChange={(e) => setCustomDisplayName(e.target.value)}
                          placeholder={t('settings:llm.customDisplayNamePlaceholder')}
                        />
                      </Form.Item>
                    </Col>
                  </Row>
                )}

                {/* 特性标签 / Feature tags */}
                {!isCustom && currentEntry && (
                  <div style={{ marginBottom: 16 }}>
                    <Space wrap>
                      <Tag
                        color={currentEntry.region === 'local' ? 'default' : 'blue'}
                        icon={
                          currentEntry.region === 'local' ? (
                            <DesktopOutlined />
                          ) : (
                            <CloudOutlined />
                          )
                        }
                      >
                        {currentEntry.region === 'local'
                          ? t('settings:llm.typeLocal')
                          : t('settings:llm.typeCloud')}
                      </Tag>
                      {currentEntry.features.map((f) => (
                        <Tag key={f} color="blue" style={{ fontSize: 11 }}>
                          {f}
                        </Tag>
                      ))}
                      {currentEntry.docs_url && (
                        <a
                          href={currentEntry.docs_url}
                          target="_blank"
                          rel="noopener noreferrer"
                        >
                          <Tag color="purple" icon={<LinkOutlined />}>
                            {t('settings:llm.docs')}
                          </Tag>
                        </a>
                      )}
                    </Space>
                  </div>
                )}

                {/* API 密钥 / API Key */}
                <Form.Item
                  label={t('settings:llm.apiKey')}
                  help={
                    !isCustom && currentEntry?.api_key_env ? (
                      <Text type="secondary" style={{ fontSize: 11 }}>
                        {t('settings:llm.envVarHint')}: {currentEntry.api_key_env}
                      </Text>
                    ) : null
                  }
                >
                  <Input.Password
                    value={apiKey}
                    onChange={(e) => {
                      setApiKey(e.target.value)
                      setApiKeyModified(true)
                    }}
                    onFocus={() => {
                      // 脱敏值含 *，聚焦时清空以便输入新值
                      // Masked value contains *, clear on focus for new input
                      if (apiKey.includes('*')) {
                        setApiKey('')
                        setApiKeyModified(true)
                      }
                    }}
                    placeholder={t('settings:llm.apiKeyPlaceholder')}
                  />
                </Form.Item>

                {/* 模型 / Model */}
                <Form.Item label={t('settings:llm.model')}>
                  {useModelSelect ? (
                    <Select
                      value={model}
                      onChange={setModel}
                      showSearch
                      options={currentEntry!.supported_models.map((m) => ({
                        value: m,
                        label: m,
                      }))}
                    />
                  ) : (
                    <Input
                      value={model}
                      onChange={(e) => setModel(e.target.value)}
                      placeholder={t('settings:llm.modelPlaceholder')}
                    />
                  )}
                </Form.Item>

                {/* 接口地址 / Base URL */}
                <Form.Item
                  label={t('settings:llm.baseUrl')}
                  help={
                    !isCustom && currentEntry?.base_url === '' ? (
                      <Text type="secondary" style={{ fontSize: 11 }}>
                        {t('settings:llm.baseUrlEmptyHint')}
                      </Text>
                    ) : null
                  }
                >
                  <Input
                    value={baseUrl}
                    onChange={(e) => setBaseUrl(e.target.value)}
                    placeholder={t('settings:llm.baseUrlPlaceholder')}
                  />
                </Form.Item>

                {/* 操作按钮 / Action buttons */}
                <Space>
                  <Button
                    icon={
                      testResult === 'success' ? (
                        <CheckCircleFilled />
                      ) : testResult === 'fail' ? (
                        <CloseCircleOutlined />
                      ) : (
                        <ApiOutlined />
                      )
                    }
                    onClick={handleTest}
                    loading={testing}
                  >
                    {t('settings:llm.test')}
                  </Button>
                  <Button onClick={handleUse} type="primary">
                    {t('settings:llm.use')}
                  </Button>
                </Space>
              </Form>
            </Card>
          )}

          {/* 提示信息 / Hint */}
          {!selectedProvider && !loading && (
            <div style={{ textAlign: 'center', padding: 40 }}>
              <Text type="secondary">{t('settings:llm.selectHint')}</Text>
            </div>
          )}
        </Spin>
      </Card>
    </div>
  )
}

export default AIModel
