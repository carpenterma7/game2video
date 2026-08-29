/**
 * AssetPreviewModal.tsx - 代码素材预览弹窗 / Code Asset Preview Modal
 *
 * 中文：零素材架构下的素材预览组件。每个素材是一段 GDScript/Shader 代码，
 *      直接从条目的 code 字段渲染代码预览，并展示元数据
 *      （代码类型/分类/来源/标签/描述/用法）。
 * English: Asset preview under the zero-material architecture. Each asset is a
 *          GDScript/Shader snippet; renders the code from the entry's `code`
 *          field plus metadata (code type/category/source/tags/description/usage).
 */

import React from 'react'
import { Modal, Typography, Tag, Space, Descriptions } from 'antd'
import { CodeOutlined } from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import type { AssetEntry } from '../services/types'

const { Text, Paragraph } = Typography

/** 代码类型 → 标签颜色 / Code type → tag color */
const CODE_TYPE_COLORS: Record<string, string> = {
  gdscript_procedural: 'blue',
  sdf_shader: 'purple',
  draw2d: 'cyan',
}

interface AssetPreviewModalProps {
  /** 要预览的素材，null 时不显示 / Asset to preview, null = hidden */
  asset: AssetEntry | null
  /** 弹窗是否打开 / Modal open state */
  open: boolean
  /** 关闭弹窗回调 / Close callback */
  onClose: () => void
}

/**
 * AssetPreviewModal - 代码素材预览弹窗 / Code asset preview modal
 *
 * 中文：渲染素材代码与完整元数据。
 * English: Renders asset code and full metadata.
 */
const AssetPreviewModal: React.FC<AssetPreviewModalProps> = ({ asset, open, onClose }) => {
  const { t } = useTranslation(['resources', 'common'])

  if (!asset) return null

  return (
    <Modal
      title={
        <Space>
          <CodeOutlined />
          <span>{asset.name || asset.id}</span>
          <Tag color={CODE_TYPE_COLORS[asset.code_type] || 'default'}>
            {asset.code_type}
          </Tag>
        </Space>
      }
      open={open}
      onCancel={onClose}
      footer={null}
      width={800}
      destroyOnClose
    >
      {/* 代码预览区 / Code preview area */}
      <pre
        style={{
          background: 'rgba(0,0,0,0.04)',
          padding: 16,
          borderRadius: 8,
          maxHeight: '50vh',
          overflow: 'auto',
          fontSize: 13,
          fontFamily: 'monospace',
          whiteSpace: 'pre-wrap',
          wordBreak: 'break-word',
          margin: 0,
        }}
      >
        {asset.code}
      </pre>

      {/* 元数据区 / Metadata area */}
      <Descriptions size="small" column={2} bordered style={{ marginTop: 16 }}>
        <Descriptions.Item label={t('resources:asset.assetId')}>
          <Text code style={{ fontSize: 11 }}>{asset.id}</Text>
        </Descriptions.Item>
        <Descriptions.Item label={t('resources:asset.assetCategory')}>
          <Tag color="blue">{asset.category}</Tag>
        </Descriptions.Item>
        <Descriptions.Item label={t('resources:asset.assetCodeType')}>
          <Tag color={CODE_TYPE_COLORS[asset.code_type] || 'default'}>{asset.code_type}</Tag>
        </Descriptions.Item>
        <Descriptions.Item label={t('resources:asset.assetSource')}>
          <Tag color={asset.source === 'custom' ? 'orange' : 'blue'}>
            {asset.source === 'custom'
              ? t('resources:asset.sourceCustom')
              : t('resources:asset.sourceBuiltin')}
          </Tag>
        </Descriptions.Item>
        {asset.tags && asset.tags.length > 0 && (
          <Descriptions.Item label={t('resources:asset.assetTags')} span={2}>
            <Space size={4} wrap>
              {asset.tags.map((tag, i) => (
                <Tag key={i}>{tag}</Tag>
              ))}
            </Space>
          </Descriptions.Item>
        )}
        {asset.description && (
          <Descriptions.Item label={t('resources:editModal.description')} span={2}>
            {asset.description}
          </Descriptions.Item>
        )}
        {asset.usage && (
          <Descriptions.Item label={t('resources:asset.assetUsage')} span={2}>
            <Paragraph style={{ marginBottom: 0, whiteSpace: 'pre-wrap' }}>{asset.usage}</Paragraph>
          </Descriptions.Item>
        )}
      </Descriptions>
    </Modal>
  )
}

export default AssetPreviewModal
