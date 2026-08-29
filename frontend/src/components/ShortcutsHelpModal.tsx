/**
 * ShortcutsHelpModal.tsx - 快捷键帮助弹窗 / Shortcuts Help Modal
 *
 * 中文：Cmd/Ctrl+/ 唤起，显示所有可用快捷键。
 * English: Invoked by Cmd/Ctrl+/, shows all available shortcuts.
 */

import React from 'react'
import { Modal, Table, Typography } from 'antd'
import { useAppStore } from '../store/useAppStore'
import { SHORTCUTS_HELP } from '../hooks/useKeyboardShortcuts'

const { Text } = Typography

interface ShortcutsHelpModalProps {
  open: boolean
  onClose: () => void
}

/**
 * ShortcutsHelpModal - 快捷键帮助弹窗 / Shortcuts help modal
 */
const ShortcutsHelpModal: React.FC<ShortcutsHelpModalProps> = ({ open, onClose }) => {
  const { lang } = useAppStore()

  const columns = [
    {
      title: lang.startsWith('zh') ? '快捷键' : 'Shortcut',
      dataIndex: 'keys',
      key: 'keys',
      width: 180,
      render: (keys: string) => (
        <code
          style={{
            background: 'rgba(114, 46, 209, 0.1)',
            padding: '2px 8px',
            borderRadius: 4,
            fontFamily: 'ui-monospace, SFMono-Regular, Menlo, monospace',
            fontSize: 12,
          }}
        >
          {keys}
        </code>
      ),
    },
    {
      title: lang.startsWith('zh') ? '功能' : 'Action',
      dataIndex: 'description',
      key: 'description',
    },
    {
      title: '',
      dataIndex: 'icon',
      key: 'icon',
      width: 40,
      render: (icon: string) => <span style={{ fontSize: 16 }}>{icon}</span>,
    },
  ]

  return (
    <Modal
      title={lang.startsWith('zh') ? '⌨️ 键盘快捷键' : '⌨️ Keyboard Shortcuts'}
      open={open}
      onCancel={onClose}
      footer={null}
      width={640}
    >
      <Text type="secondary" style={{ display: 'block', marginBottom: 12 }}>
        {lang.startsWith('zh')
          ? 'macOS 使用 ⌘ 键，Windows/Linux 使用 Ctrl 键。'
          : 'macOS uses ⌘ key, Windows/Linux uses Ctrl key.'}
      </Text>
      <Table
        dataSource={[...SHORTCUTS_HELP]}
        columns={columns}
        rowKey="keys"
        pagination={false}
        size="small"
      />
    </Modal>
  )
}

export default ShortcutsHelpModal
