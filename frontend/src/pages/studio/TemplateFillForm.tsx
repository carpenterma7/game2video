/**
 * TemplateFillForm.tsx - 模板填充点表单 / Template Fill Points Form
 *
 * 中文：当选中模板时，展示模板的 fill_points 并收集 fill_values。
 *      收集的值由 CreationsPanel 提交渲染时作为 fill_values 传入。
 * English: When a template is selected, renders its fill_points and collects fill_values.
 *          Collected values are passed as fill_values when CreationsPanel submits a render.
 */

import React from 'react'
import { Form, Input, InputNumber, Typography, Empty } from 'antd'
import { useTranslation } from 'react-i18next'
import type { Template } from '../../services/types'

const { Text } = Typography

interface TemplateFillFormProps {
  /** 模板（含 fill_points）/ Template (with fill_points) */
  template: Template
  /** 当前填充值 / Current fill values */
  value: Record<string, string>
  /** 填充值变更回调 / Fill values change callback */
  onChange: (values: Record<string, string>) => void
}

/**
 * TemplateFillForm - 模板填充点表单 / Template fill points form
 *
 * 中文：遍历 fill_points 渲染输入控件，按 type 判断用 Input 或 InputNumber。
 * English: Iterates fill_points to render inputs; uses Input or InputNumber by type.
 */
const TemplateFillForm: React.FC<TemplateFillFormProps> = ({ template, value, onChange }) => {
  const { t } = useTranslation(['studio', 'common'])

  const fillPoints = template.fill_points || []

  if (fillPoints.length === 0) {
    return <Empty image={Empty.PRESENTED_IMAGE_SIMPLE} description={t('studio:config.templateNone')} />
  }

  /** 更新单个填充值 / Update a single fill value */
  const handleChange = (name: string, v: string) => {
    onChange({ ...value, [name]: v })
  }

  return (
    <Form layout="vertical" size="small">
      {fillPoints.map((fp) => {
        const isNumber = fp.type === 'number' || fp.type === 'integer' || fp.type === 'int'
        return (
          <Form.Item
            key={fp.name}
            label={<Text strong style={{ fontSize: 13 }}>{fp.name}</Text>}
            help={fp.description}
          >
            {isNumber ? (
              <InputNumber
                value={value[fp.name] !== undefined ? Number(value[fp.name]) : undefined}
                onChange={(v) => handleChange(fp.name, v !== null && v !== undefined ? String(v) : '')}
                style={{ width: '100%' }}
                placeholder={fp.description}
              />
            ) : (
              <Input
                value={value[fp.name] || ''}
                onChange={(e) => handleChange(fp.name, e.target.value)}
                placeholder={fp.description}
              />
            )}
          </Form.Item>
        )
      })}
    </Form>
  )
}

export default TemplateFillForm
