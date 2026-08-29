/**
 * ConfigPanel.tsx - Studio 配置面板 / Studio Config Panel
 *
 * 中文：项目配置：维度（2D/3D）、LLM 角色映射。
 *      LLM 角色映射每行单行展示（符合用户偏好），显示项目覆盖状态。
 *      场景模板与资产生成已移除（模板不再使用，资产生成转移到素材面板）。
 * English: Project config: dimension (2D/3D), LLM role mapping.
 *          LLM role mapping shown one-per-line (per user preference), with project-override status.
 *          Scene template and asset generation removed (template no longer used, asset gen moved to assets panel).
 */

import React from 'react'
import {
  Card,
  Radio,
  Select,
  Button,
  Typography,
  Tag,
  Empty,
  message,
  theme,
} from 'antd'
import { SaveOutlined } from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useStudioStore } from '../../store/useStudioStore'
import type { Dimension } from '../../services/types'

const { Text } = Typography

/**
 * ConfigPanel - Studio 配置面板 / Studio config panel
 *
 * 中文：项目配置：维度（2D/3D）、LLM 角色映射。
 *      LLM 角色映射每行单行展示（符合用户偏好），显示项目覆盖状态。
 * English: Project config: dimension (2D/3D), LLM role mapping.
 *          LLM role mapping shown one-per-line (per user preference), with project-override status.
 */
const ConfigPanel: React.FC = () => {
  const { t, i18n } = useTranslation(['studio', 'common'])
  // 主题 token / Theme token（适配亮暗模式）
  const { token } = theme.useToken()
  const {
    dimensionDraft,
    llmRolesDraft,
    roleDefinitions,
    availableProviders,
    globalMapping,
    setDimensionDraft,
    setLlmRolesDraft,
    saveDrafts,
  } = useStudioStore()

  const isZh = i18n.language.startsWith('zh')

  /** 保存配置 / Save config */
  const handleSave = async () => {
    try {
      await saveDrafts()
      message.success(t('studio:config.saved'))
    } catch (err) {
      console.error('保存配置失败 / Save config failed:', err)
      message.error(t('studio:config.saved'))
    }
  }

  /** 解析角色当前选中 Provider / Resolve role's currently selected provider
   *
   * 中文：优先项目级 llmRolesDraft，回退全局 globalMapping。
   * English: Prefer project-level llmRolesDraft, fallback to global globalMapping.
   */
  const resolveRoleProvider = (roleKey: string): string => {
    return llmRolesDraft[roleKey] || globalMapping[roleKey] || ''
  }

  /** 切换角色 Provider / Switch role provider */
  const handleRoleChange = (roleKey: string, providerName: string) => {
    setLlmRolesDraft({ ...llmRolesDraft, [roleKey]: providerName })
  }

  return (
    <div>
      {/* 维度 / Dimension */}
      <Card size="small" title={t('studio:config.dimension')} style={{ marginBottom: 16, borderRadius: 8 }}>
        <Radio.Group
          value={dimensionDraft}
          onChange={(e) => setDimensionDraft(e.target.value as Dimension)}
        >
          <Radio value="3d">{t('studio:config.dimension3d')}</Radio>
          <Radio value="2d">{t('studio:config.dimension2d')}</Radio>
        </Radio.Group>
      </Card>

      {/* LLM 角色映射 / LLM role mapping */}
      <Card
        size="small"
        title={t('studio:config.llmRoles')}
        extra={<Text type="secondary" style={{ fontSize: 12 }}>{t('studio:config.llmRolesDesc')}</Text>}
        style={{ marginBottom: 16, borderRadius: 8 }}
      >
        {roleDefinitions.length === 0 ? (
          <Empty image={Empty.PRESENTED_IMAGE_SIMPLE} />
        ) : (
          <div>
            {roleDefinitions.map((role) => {
              const currentProvider = resolveRoleProvider(role.key)
              const globalProvider = globalMapping[role.key] || ''
              const isOverride = !!llmRolesDraft[role.key] && llmRolesDraft[role.key] !== globalProvider
              return (
                <div
                  key={role.key}
                  style={{
                    display: 'flex',
                    alignItems: 'center',
                    gap: 12,
                    padding: '8px 0',
                    borderBottom: `1px solid ${token.colorBorderSecondary}`,
                  }}
                >
                  {/* 左：角色描述 / Left: role description */}
                  <div style={{ flex: 1, minWidth: 0 }}>
                    <Text strong style={{ fontSize: 13 }}>
                      {role.key}
                    </Text>
                    <div>
                      <Text type="secondary" style={{ fontSize: 11 }}>
                        {isZh ? role.zh : role.en}
                      </Text>
                    </div>
                  </div>
                  {/* 中：Provider 下拉 / Middle: provider select */}
                  <Select
                    value={currentProvider || undefined}
                    onChange={(v) => handleRoleChange(role.key, v as string)}
                    style={{ width: 220 }}
                    allowClear
                    placeholder={t('studio:config.llmRoles')}
                    options={availableProviders.map((p) => ({
                      value: p.name,
                      label: `${p.name}${p.model ? ` (${p.model})` : ''}`,
                      disabled: !p.has_key && !p.is_local,
                    }))}
                  />
                  {/* 右：覆盖状态 / Right: override status */}
                  {isOverride ? (
                    <Tag color="orange" style={{ margin: 0 }}>
                      {t('studio:config.llmRoles')}
                    </Tag>
                  ) : (
                    <Tag color="default" style={{ margin: 0 }}>
                      {globalProvider || '-'}
                    </Tag>
                  )}
                </div>
              )
            })}
          </div>
        )}
      </Card>

      {/* 保存按钮 / Save button */}
      <div style={{ textAlign: 'right' }}>
        <Button type="primary" icon={<SaveOutlined />} onClick={handleSave}>
          {t('studio:config.save')}
        </Button>
      </div>
    </div>
  )
}

export default ConfigPanel
