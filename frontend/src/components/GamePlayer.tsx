/**
 * GamePlayer.tsx - 游戏试玩组件 / Game Player Component
 *
 * 中文：用 iframe 嵌入生成的 HTML5 游戏，提供全屏按钮。
 * English: Embeds generated HTML5 game via iframe, provides fullscreen button.
 */

import React, { useRef, useState } from 'react'
import { Card, Button, Space, Empty, Typography, Modal, theme } from 'antd'
import { PlayCircleOutlined, FullscreenOutlined, CloseOutlined } from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { PLAY_BASE } from '../services/api'

const { Text } = Typography

interface GamePlayerProps {
  /** 渲染 ID（构造游戏 URL）/ Render ID (for building game URL) */
  renderId: string | null
  /** 游戏路径（判断是否已生成）/ Game path (to check if generated) */
  gamePath: string | null
}

/**
 * GamePlayer - 游戏试玩组件 / Game player component
 *
 * 中文：无游戏时显示空状态；有游戏时显示试玩按钮，点击弹出全屏 iframe。
 * English: Shows empty state when no game; shows play button, click opens fullscreen iframe modal.
 */
const GamePlayer: React.FC<GamePlayerProps> = ({ renderId, gamePath }) => {
  const { t } = useTranslation(['home', 'common'])
  // 主题 token / Theme token（适配亮暗模式）
  const { token } = theme.useToken()
  const [modalOpen, setModalOpen] = useState(false)
  const iframeRef = useRef<HTMLIFrameElement>(null)

  // 构造游戏 URL / Build game URL
  const gameUrl = renderId && gamePath ? `${PLAY_BASE}/${renderId}/index.html` : null

  /** 打开游戏弹窗 / Open game modal */
  const handlePlay = () => {
    setModalOpen(true)
  }

  /** 全屏 / Enter fullscreen */
  const handleFullscreen = () => {
    const iframe = iframeRef.current
    if (iframe) {
      if (iframe.requestFullscreen) {
        iframe.requestFullscreen()
      }
    }
  }

  if (!gameUrl) {
    return (
      <Card title={t('home:playGame')}>
        <Empty description={t('home:noOutput')} />
      </Card>
    )
  }

  return (
    <>
      <Card
        title={t('home:playGame')}
        extra={
          <Button icon={<PlayCircleOutlined />} type="primary" onClick={handlePlay}>
            {t('common:button.play')}
          </Button>
        }
      >
        {/* 游戏预览缩略图 / Game preview thumbnail */}
        <div
          style={{
            height: 120,
            background: `linear-gradient(135deg, ${token.colorSuccessBg} 0%, ${token.colorInfoBg} 100%)`,
            borderRadius: 8,
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            flexDirection: 'column',
            gap: 8,
          }}
        >
          <PlayCircleOutlined style={{ fontSize: 40, color: token.colorSuccess }} />
          <Text type="secondary">{t('home:gameReady')}</Text>
        </div>
      </Card>

      {/* 游戏全屏弹窗 / Game fullscreen modal */}
      <Modal
        title={t('home:playGame')}
        open={modalOpen}
        onCancel={() => setModalOpen(false)}
        footer={null}
        width="90%"
        style={{ top: 20 }}
        styles={{ body: { padding: 0, height: '80vh' } }}
        closeIcon={<CloseOutlined />}
      >
        <div style={{ position: 'relative', height: '100%' }}>
          {/* 全屏按钮 / Fullscreen button */}
          <Space style={{ position: 'absolute', top: 8, right: 8, zIndex: 10 }}>
            <Button
              icon={<FullscreenOutlined />}
              onClick={handleFullscreen}
              type="primary"
              ghost
            >
              {t('common:button.fullscreen')}
            </Button>
          </Space>
          {/* 游戏 iframe / Game iframe */}
          <iframe
            ref={iframeRef}
            src={gameUrl}
            style={{ width: '100%', height: '100%', border: 'none', borderRadius: 4 }}
            allow="fullscreen; autoplay; gamepad"
            title="game"
          />
        </div>
      </Modal>
    </>
  )
}

export default GamePlayer
