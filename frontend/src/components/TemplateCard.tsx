/**
 * TemplateCard.tsx - 模板选择卡片 / Template Selection Card
 *
 * 中文：展示模板缩略图、名称、描述，支持选中态。
 * English: Displays template thumbnail, name, description; supports selected state.
 */

import React from 'react'
import { Card, Tag, Typography, theme } from 'antd'
import { CheckCircleFilled } from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import type { Template } from '../services/types'

const { Text, Paragraph } = Typography

/** 模板分类 → 颜色映射 / Template category → color mapping */
const CATEGORY_COLORS: Record<string, string> = {
  education: 'blue',
  dataviz: 'geekblue',
  marketing: 'gold',
  story: 'purple',
  nature: 'green',
  city: 'cyan',
  festival: 'magenta',
  process: 'orange',
}

interface TemplateCardProps {
  /** 模板数据 / Template data */
  template: Template
  /** 是否选中 / Whether selected */
  selected: boolean
  /** 点击选中回调 / Click select callback */
  onSelect: (template: Template) => void
}

/**
 * TemplateCard - 模板卡片组件 / Template card component
 *
 * 中文：卡片式展示模板，选中时高亮边框并显示勾选图标。
 * English: Card-style template display; selected state shows highlighted border and check icon.
 */
const TemplateCard: React.FC<TemplateCardProps> = ({ template, selected, onSelect }) => {
  const { i18n } = useTranslation()
  const isZh = i18n.language.startsWith('zh')
  // 主题 token / Theme token（适配亮暗模式）
  const { token } = theme.useToken()

  // 解析模板名称（后端用 "中 / En" 格式）/ Parse name (backend uses "中 / En" format)
  const displayName = isZh
    ? template.name.split(' / ')[0] || template.name
    : template.name.split(' / ')[1] || template.name
  const displayDesc = isZh
    ? template.description.split(' / ')[0] || template.description
    : template.description.split(' / ')[1] || template.description

  return (
    <Card
      hoverable
      size="small"
      onClick={() => onSelect(template)}
      style={{
        borderColor: selected ? token.colorPrimary : undefined,
        borderWidth: selected ? 2 : 1,
        position: 'relative',
        height: '100%',
      }}
      styles={{
        body: { padding: 12 },
      }}
    >
      {/* 选中标记 / Selected marker */}
      {selected && (
        <CheckCircleFilled
          style={{
            position: 'absolute',
            top: 8,
            right: 8,
            fontSize: 18,
            color: token.colorPrimary,
            zIndex: 1,
          }}
        />
      )}

      {/* 缩略图占位区 / Thumbnail placeholder */}
      <div
        style={{
          height: 80,
          background: `linear-gradient(135deg, ${token.colorPrimaryBg} 0%, ${token.colorPrimaryBgHover} 100%)`,
          borderRadius: 6,
          marginBottom: 8,
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          color: token.colorPrimary,
          fontSize: 28,
          fontWeight: 700,
        }}
      >
        {displayName.charAt(0)}
      </div>

      {/* 模板名称 / Template name */}
      <Text strong style={{ fontSize: 13, display: 'block' }} ellipsis>
        {displayName}
      </Text>

      {/* 描述 / Description */}
      <Paragraph
        type="secondary"
        style={{ fontSize: 11, marginBottom: 4, marginTop: 4 }}
        ellipsis={{ rows: 2 }}
      >
        {displayDesc}
      </Paragraph>

      {/* 分类标签 / Category tag */}
      <Tag color={CATEGORY_COLORS[template.category] || 'default'} style={{ fontSize: 11 }}>
        {template.category}
      </Tag>
    </Card>
  )
}

export default TemplateCard
