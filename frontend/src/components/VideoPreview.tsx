/**
 * VideoPreview.tsx - 视频预览组件（带安全区辅助线）/ Video Preview with Safe Zone
 *
 * 中文：用 <video> 播放生成结果，提供下载与打开文件夹按钮。
 *      支持叠加短视频平台（抖音/B 站/YouTube）的安全区辅助线，
 *      帮助用户判断字幕是否会被平台 UI 遮挡。
 * English: Plays generated result via <video>, with download and open-folder buttons.
 *          Supports overlaying short-video platform safe zones (Douyin/Bilibili/YouTube)
 *          to help users judge whether subtitles will be obscured by platform UI.
 */

import React, { useState } from 'react'
import { Card, Button, Space, Typography, Empty, Tooltip, Segmented } from 'antd'
import {
  DownloadOutlined,
  FolderOpenOutlined,
  SafetyCertificateOutlined,
  EyeOutlined,
  EyeInvisibleOutlined,
} from '@ant-design/icons'
import { useTranslation } from 'react-i18next'
import { useAppStore } from '../store/useAppStore'
import { PLAY_BASE } from '../services/api'

const { Text } = Typography

/** 平台安全区预设 / Platform safe zone presets
 *
 * 中文：各短视频平台的 UI 会遮挡视频四周一定区域，字幕必须放在安全区内。
 *      数值表示从对应边缘起的"不安全"百分比高度/宽度。
 * English: Short-video platform UIs obscure areas near edges; subtitles must be in safe zone.
 *          Values are percentages of "unsafe" height/width from corresponding edge.
 */
const SAFE_ZONES: Record<string, {
  label: string
  emoji: string
  // 顶部不安全区域百分比 / Top unsafe percentage
  top: number
  // 底部不安全区域百分比（字幕需在此之上）/ Bottom unsafe percentage (subtitles above this)
  bottom: number
  // 左右不安全区域百分比 / Side unsafe percentage
  side: number
  color: string
}> = {
  none: { label: '无 / None', emoji: '🚫', top: 0, bottom: 0, side: 0, color: 'transparent' },
  douyin: {
    label: '抖音 / TikTok',
    emoji: '🎵',
    top: 10,   // 顶部状态栏 + 搜索框
    bottom: 20, // 底部按钮 + 文案 + 音乐信息
    side: 5,
    color: 'rgba(255, 77, 109, 0.15)',
  },
  bilibili: {
    label: 'B 站 / Bilibili',
    emoji: '📺',
    top: 8,
    bottom: 18, // 底部弹幕输入 + 按钮
    side: 5,
    color: 'rgba(0, 161, 214, 0.15)',
  },
  youtube: {
    label: 'YouTube Shorts',
    emoji: '▶️',
    top: 8,
    bottom: 22, // 底部标题 + 按钮 + 音乐
    side: 5,
    color: 'rgba(255, 0, 0, 0.15)',
  },
  wechat: {
    label: '视频号 / WeChat',
    emoji: '💚',
    top: 8,
    bottom: 18,
    side: 5,
    color: 'rgba(7, 193, 96, 0.15)',
  },
}

interface VideoPreviewProps {
  /** 视频文件路径（服务端本地路径）/ Video file path (server-side local path) */
  videoPath: string | null
  /** 渲染 ID（用于构造播放 URL）/ Render ID (for building play URL) */
  renderId: string
}

/**
 * VideoPreview - 视频预览组件 / Video preview component
 *
 * 中文：无视频时显示空状态；有视频时显示播放器、下载按钮与安全区辅助线。
 * English: Shows empty state when no video; shows player, download, and safe zone overlay.
 */
const VideoPreview: React.FC<VideoPreviewProps> = ({ videoPath, renderId }) => {
  const { t } = useTranslation(['home', 'common'])
  const { lang } = useAppStore()
  const [safeZoneKey, setSafeZoneKey] = useState<string>('none')
  const [showSafeZone, setShowSafeZone] = useState(true)

  // 构造视频播放 URL / Build video play URL
  const videoUrl = videoPath ? `${PLAY_BASE}/${renderId}/video.mp4` : null

  /** 下载视频 / Download video */
  const handleDownload = () => {
    if (videoUrl) {
      const a = document.createElement('a')
      a.href = videoUrl
      a.download = `video-${renderId}.mp4`
      document.body.appendChild(a)
      a.click()
      document.body.removeChild(a)
    }
  }

  /** 在文件夹中显示 / Show in folder */
  const handleShowInFolder = () => {
    if (videoPath && window.api) {
      window.api.showItemInFolder(videoPath)
    }
  }

  if (!videoUrl) {
    return (
      <Card title={t('home:preview')}>
        <Empty description={t('home:noOutput')} />
      </Card>
    )
  }

  const safeZone = SAFE_ZONES[safeZoneKey]
  const hasSafeZone = safeZoneKey !== 'none' && showSafeZone

  return (
    <Card
      title={t('home:preview')}
      extra={
        <Space>
          <Button icon={<DownloadOutlined />} onClick={handleDownload} type="primary">
            {t('common:button.download')}
          </Button>
          {window.api && videoPath && (
            <Button icon={<FolderOpenOutlined />} onClick={handleShowInFolder} />
          )}
        </Space>
      }
    >
      {/* 视频容器（相对定位，用于叠加安全区）/ Video container (relative for overlay) */}
      <div style={{ position: 'relative', borderRadius: 8, overflow: 'hidden', background: '#000' }}>
        <video
          controls
          style={{ width: '100%', display: 'block' }}
          src={videoUrl}
        />

        {/* 安全区辅助线叠加层 / Safe zone overlay */}
        {hasSafeZone && (
          <>
            {/* 顶部不安全区 / Top unsafe zone */}
            <div
              style={{
                position: 'absolute',
                top: 0,
                left: 0,
                right: 0,
                height: `${safeZone.top}%`,
                background: safeZone.color,
                borderTop: '2px dashed rgba(255, 100, 100, 0.6)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontSize: 11,
                color: 'rgba(255, 255, 255, 0.7)',
                pointerEvents: 'none',
              }}
            >
              ⚠️ {lang.startsWith('zh') ? '顶部不安全' : 'Top Unsafe'}
            </div>
            {/* 底部不安全区 / Bottom unsafe zone */}
            <div
              style={{
                position: 'absolute',
                bottom: 0,
                left: 0,
                right: 0,
                height: `${safeZone.bottom}%`,
                background: safeZone.color,
                borderBottom: '2px dashed rgba(255, 100, 100, 0.6)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontSize: 11,
                color: 'rgba(255, 255, 255, 0.7)',
                pointerEvents: 'none',
              }}
            >
              ⚠️ {lang.startsWith('zh') ? '底部不安全（UI 遮挡）' : 'Bottom Unsafe (UI Obstruction)'}
            </div>
            {/* 左右不安全区 / Side unsafe zones */}
            <div
              style={{
                position: 'absolute',
                top: `${safeZone.top}%`,
                bottom: `${safeZone.bottom}%`,
                left: 0,
                width: `${safeZone.side}%`,
                background: safeZone.color,
                borderLeft: '2px dashed rgba(255, 100, 100, 0.4)',
                pointerEvents: 'none',
              }}
            />
            <div
              style={{
                position: 'absolute',
                top: `${safeZone.top}%`,
                bottom: `${safeZone.bottom}%`,
                right: 0,
                width: `${safeZone.side}%`,
                background: safeZone.color,
                borderRight: '2px dashed rgba(255, 100, 100, 0.4)',
                pointerEvents: 'none',
              }}
            />
            {/* 安全区边框（绿色虚线）/ Safe zone border (green dashed) */}
            <div
              style={{
                position: 'absolute',
                top: `${safeZone.top}%`,
                bottom: `${safeZone.bottom}%`,
                left: `${safeZone.side}%`,
                right: `${safeZone.side}%`,
                border: '2px dashed rgba(0, 255, 136, 0.6)',
                pointerEvents: 'none',
                display: 'flex',
                alignItems: 'flex-start',
                justifyContent: 'flex-end',
                padding: 4,
              }}
            >
              <span style={{ fontSize: 10, color: 'rgba(0, 255, 136, 0.9)', background: 'rgba(0,0,0,0.5)', padding: '2px 6px', borderRadius: 3 }}>
                ✓ {lang.startsWith('zh') ? '安全区' : 'Safe Zone'}
              </span>
            </div>
          </>
        )}
      </div>

      {/* 安全区选择器 / Safe zone selector */}
      <div style={{ marginTop: 12, display: 'flex', alignItems: 'center', gap: 8, flexWrap: 'wrap' }}>
        <Space>
          <SafetyCertificateOutlined style={{ color: '#722ed1' }} />
          <Text type="secondary" style={{ fontSize: 12 }}>
            {lang.startsWith('zh') ? '平台安全区预览：' : 'Platform safe zone:'}
          </Text>
        </Space>
        <Segmented
          size="small"
          value={safeZoneKey}
          onChange={(v) => setSafeZoneKey(v as string)}
          options={Object.entries(SAFE_ZONES).map(([key, zone]) => ({
            label: `${zone.emoji} ${zone.label}`,
            value: key,
          }))}
        />
        {safeZoneKey !== 'none' && (
          <Tooltip title={showSafeZone ? (lang.startsWith('zh') ? '隐藏辅助线' : 'Hide overlay') : (lang.startsWith('zh') ? '显示辅助线' : 'Show overlay')}>
            <Button
              size="small"
              type="text"
              icon={showSafeZone ? <EyeOutlined /> : <EyeInvisibleOutlined />}
              onClick={() => setShowSafeZone(!showSafeZone)}
            />
          </Tooltip>
        )}
      </div>

      <Text type="secondary" style={{ fontSize: 12, marginTop: 8, display: 'block' }}>
        {t('home:videoReady')}
      </Text>
    </Card>
  )
}

export default VideoPreview
