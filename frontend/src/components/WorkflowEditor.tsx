/**
 * WorkflowEditor.tsx - 节点化工作流编辑器 / Node-based Workflow Editor
 *
 * 中文：轻量级节点编辑器（对标 ComfyUI / Dify），可视化展示 game2video 的
 *      完整渲染管线，每个节点代表一个阶段。无第三方依赖（原生 SVG + 事件）。
 *
 *      节点清单 / Nodes:
 *        1. StoryInput（故事输入）
 *        2. PromptBuilder（提示词构建）
 *        3. LLMCodeGen（LLM 代码生成）
 *        4. AutoRepair（自动修复）
 *        5. GodotRender（Godot 渲染）
 *        6. TTSNarration（TTS 配音）
 *        7. BGMMix（BGM 混音）
 *        8. SubtitleBurn（字幕烧录）
 *        9. VideoOutput（视频输出）
 *       10. GameOutput（游戏输出）
 *
 * English: Lightweight node editor (ComfyUI/Dify-style) visualizing game2video's
 *          full render pipeline. No third-party deps (native SVG + events).
 */

import React, { useState, useRef, useCallback } from 'react'
import { Typography, Tag, Tooltip, Button, theme } from 'antd'
import {
  ZoomInOutlined,
  ZoomOutOutlined,
  FullscreenOutlined,
} from '@ant-design/icons'
import { useAppStore } from '../store/useAppStore'

const { Text } = Typography

/** 节点状态 / Node status */
type NodeStatus = 'idle' | 'running' | 'done' | 'failed' | 'skipped'

/** 节点类型 / Node type */
interface WorkflowNode {
  id: string
  /** 中文标题 / Chinese title */
  title: string
  /** English title */
  titleEn: string
  /** emoji 图标 / Emoji icon */
  emoji: string
  /** 阶段描述 / Stage description */
  description: string
  /** 在画布上的位置 / Position on canvas */
  x: number
  y: number
  /** 节点宽度 / Width */
  width: number
  /** 节点高度 / Height */
  height: number
  /** 当前状态 / Current status */
  status: NodeStatus
  /** 进度 0-100 / Progress 0-100 */
  progress?: number
  /** 颜色主题 / Color theme */
  color: string
}

/** 连接线 / Edge */
interface WorkflowEdge {
  /** 源节点 ID / Source node ID */
  from: string
  /** 目标节点 ID / Target node ID */
  to: string
}

/** 初始节点定义 / Initial node definitions */
const INITIAL_NODES: WorkflowNode[] = [
  {
    id: 'story_input', title: '故事输入', titleEn: 'Story Input',
    emoji: '📖', description: '用户的自然语言需求描述',
    x: 40, y: 80, width: 180, height: 80, status: 'idle', color: '#722ed1',
  },
  {
    id: 'prompt_builder', title: '提示词构建', titleEn: 'Prompt Builder',
    emoji: '🔨', description: '组装系统提示词 + RAG + Skill',
    x: 280, y: 80, width: 180, height: 80, status: 'idle', color: '#722ed1',
  },
  {
    id: 'llm_codegen', title: 'LLM 代码生成', titleEn: 'LLM Code Gen',
    emoji: '🧠', description: 'GLM/Claude/DeepSeek 生成 GDScript',
    x: 520, y: 80, width: 180, height: 80, status: 'idle', color: '#1890ff',
  },
  {
    id: 'auto_repair', title: '自动修复', titleEn: 'Auto Repair',
    emoji: '🔧', description: '错误回传 LLM 修复（≤3 轮）',
    x: 760, y: 80, width: 180, height: 80, status: 'idle', color: '#fa8c16',
  },
  {
    id: 'godot_render', title: 'Godot 渲染', titleEn: 'Godot Render',
    emoji: '🎬', description: 'Movie Maker 离屏录制 + Web 导出',
    x: 1000, y: 80, width: 180, height: 80, status: 'idle', color: '#13c2c2',
  },
  // 下方分支 / Lower branch
  {
    id: 'tts_narration', title: 'TTS 配音', titleEn: 'TTS Narration',
    emoji: '🎙️', description: 'Edge/CosyVoice/Sherpa 合成语音',
    x: 1000, y: 240, width: 180, height: 80, status: 'idle', color: '#52c41a',
  },
  {
    id: 'bgm_mix', title: 'BGM 混音', titleEn: 'BGM Mix',
    emoji: '🎵', description: '配音 + 背景音乐混合',
    x: 760, y: 240, width: 180, height: 80, status: 'idle', color: '#52c41a',
  },
  {
    id: 'subtitle_burn', title: '字幕烧录', titleEn: 'Subtitle Burn',
    emoji: '📝', description: 'SRT/ASS 字幕 + FFmpeg 合成',
    x: 520, y: 240, width: 180, height: 80, status: 'idle', color: '#eb2f96',
  },
  // 最终输出 / Final outputs
  {
    id: 'video_output', title: '视频输出', titleEn: 'Video Output',
    emoji: '📹', description: 'MP4 视频文件（1080p/4K）',
    x: 280, y: 240, width: 180, height: 80, status: 'idle', color: '#f5222d',
  },
  {
    id: 'game_output', title: '游戏输出', titleEn: 'Game Output',
    emoji: '🎮', description: 'Web HTML5 可交互游戏',
    x: 40, y: 240, width: 180, height: 80, status: 'idle', color: '#f5222d',
  },
]

/** 初始连接 / Initial edges */
const INITIAL_EDGES: WorkflowEdge[] = [
  { from: 'story_input', to: 'prompt_builder' },
  { from: 'prompt_builder', to: 'llm_codegen' },
  { from: 'llm_codegen', to: 'auto_repair' },
  { from: 'auto_repair', to: 'godot_render' },
  // 渲染后分支到后处理 / After render, branch to post-processing
  { from: 'godot_render', to: 'tts_narration' },
  { from: 'tts_narration', to: 'bgm_mix' },
  { from: 'bgm_mix', to: 'subtitle_burn' },
  { from: 'subtitle_burn', to: 'video_output' },
  // 渲染后也直接到游戏输出 / Render also goes directly to game output
  { from: 'godot_render', to: 'game_output' },
]

/** 状态颜色映射 / Status to color */
const STATUS_COLORS: Record<NodeStatus, { bg: string; border: string; text: string; pulse?: boolean }> = {
  idle: { bg: 'rgba(128, 128, 128, 0.08)', border: 'rgba(128, 128, 128, 0.3)', text: 'rgba(128, 128, 128, 0.8)' },
  running: { bg: 'rgba(114, 46, 209, 0.15)', border: '#722ed1', text: '#722ed1', pulse: true },
  done: { bg: 'rgba(82, 196, 26, 0.12)', border: '#52c41a', text: '#52c41a' },
  failed: { bg: 'rgba(245, 34, 45, 0.15)', border: '#f5222d', text: '#f5222d' },
  skipped: { bg: 'rgba(128, 128, 128, 0.04)', border: 'rgba(128, 128, 128, 0.2)', text: 'rgba(128, 128, 128, 0.5)' },
}

/** 状态文本 / Status text */
function statusText(status: NodeStatus, lang: string): string {
  const map: Record<NodeStatus, { zh: string; en: string }> = {
    idle: { zh: '待运行', en: 'Idle' },
    running: { zh: '运行中', en: 'Running' },
    done: { zh: '已完成', en: 'Done' },
    failed: { zh: '失败', en: 'Failed' },
    skipped: { zh: '已跳过', en: 'Skipped' },
  }
  return lang.startsWith('zh') ? map[status].zh : map[status].en
}

interface WorkflowEditorProps {
  /** 可选：从外部传入的节点状态（如 SSE 进度）/ Optional external node status (from SSE) */
  externalStatus?: Record<string, NodeStatus>
  /** 可选：外部传入的进度百分比 / Optional external progress */
  externalProgress?: Record<string, number>
  /** 高度 / Height */
  height?: number
}

/**
 * WorkflowEditor - 节点化工作流编辑器 / Node-based workflow editor
 *
 * 中文：用 SVG 绘制连接线 + div 绘制节点。支持画布平移与缩放。
 * English: Uses SVG for edges + div for nodes. Supports canvas pan and zoom.
 */
const WorkflowEditor: React.FC<WorkflowEditorProps> = ({
  externalStatus,
  externalProgress,
  height = 400,
}) => {
  const { lang } = useAppStore()
  const { token } = theme.useToken()
  const [nodes, setNodes] = useState<WorkflowNode[]>(INITIAL_NODES)
  const [zoom, setZoom] = useState(1)
  const [pan, setPan] = useState({ x: 0, y: 0 })
  const [dragging, setDragging] = useState<{ id: string; offsetX: number; offsetY: number } | null>(null)
  const [panning, setPanning] = useState<{ startX: number; startY: number; startPanX: number; startPanY: number } | null>(null)
  const svgRef = useRef<SVGSVGElement>(null)

  // 同步外部状态 / Sync external status
  React.useEffect(() => {
    if (externalStatus) {
      setNodes((prev) =>
        prev.map((n) => ({
          ...n,
          status: externalStatus[n.id] || n.status,
          progress: externalProgress?.[n.id] ?? n.progress,
        })),
      )
    }
  }, [externalStatus, externalProgress])

  // 节点拖拽 / Node drag
  const handleNodeMouseDown = useCallback((e: React.MouseEvent, node: WorkflowNode) => {
    e.stopPropagation()
    const rect = (e.currentTarget as HTMLElement).getBoundingClientRect()
    setDragging({
      id: node.id,
      offsetX: e.clientX - rect.left,
      offsetY: e.clientY - rect.top,
    })
  }, [])

  const handleMouseMove = useCallback((e: React.MouseEvent) => {
    if (dragging && svgRef.current) {
      const svgRect = svgRef.current.getBoundingClientRect()
      // 中文：鼠标位置 → 画布坐标（考虑 pan 与 zoom）
      // English: Mouse pos → canvas coords (account for pan and zoom)
      const canvasX = (e.clientX - svgRect.left - pan.x - dragging.offsetX) / zoom
      const canvasY = (e.clientY - svgRect.top - pan.y - dragging.offsetY) / zoom
      setNodes((prev) =>
        prev.map((n) =>
          n.id === dragging.id
            ? { ...n, x: Math.max(0, canvasX), y: Math.max(0, canvasY) }
            : n,
        ),
      )
    } else if (panning) {
      setPan({
        x: panning.startPanX + (e.clientX - panning.startX),
        y: panning.startPanY + (e.clientY - panning.startY),
      })
    }
  }, [dragging, panning, pan, zoom])

  const handleMouseUp = useCallback(() => {
    setDragging(null)
    setPanning(null)
  }, [])

  // 画布平移 / Canvas pan
  const handleCanvasMouseDown = useCallback((e: React.MouseEvent) => {
    setPanning({
      startX: e.clientX,
      startY: e.clientY,
      startPanX: pan.x,
      startPanY: pan.y,
    })
  }, [pan])

  // 缩放 / Zoom
  const handleWheel = useCallback((e: React.WheelEvent) => {
    const delta = e.deltaY > 0 ? -0.1 : 0.1
    setZoom((z) => Math.min(2, Math.max(0.4, z + delta)))
  }, [])

  // 计算连接线路径 / Compute edge path
  const getEdgePath = (from: WorkflowNode, to: WorkflowNode): string => {
    const x1 = from.x + from.width
    const y1 = from.y + from.height / 2
    const x2 = to.x
    const y2 = to.y + to.height / 2
    // 贝塞尔曲线控制点 / Bezier control points
    const dx = (x2 - x1) / 2
    return `M ${x1} ${y1} C ${x1 + dx} ${y1}, ${x2 - dx} ${y2}, ${x2} ${y2}`
  }

  // 缩放按钮 / Zoom buttons
  const zoomIn = () => setZoom((z) => Math.min(2, z + 0.1))
  const zoomOut = () => setZoom((z) => Math.max(0.4, z - 0.1))
  const resetView = () => {
    setZoom(1)
    setPan({ x: 0, y: 0 })
  }

  return (
    <div
      style={{
        position: 'relative',
        width: '100%',
        height,
        background: lang.startsWith('zh') ? undefined : undefined,
        backgroundImage: `
          radial-gradient(circle at 20px 20px, ${token.colorBorderSecondary} 1px, transparent 1px)
        `,
        backgroundSize: '20px 20px',
        borderRadius: 8,
        overflow: 'hidden',
        border: `1px solid ${token.colorBorderSecondary}`,
        cursor: panning ? 'grabbing' : 'grab',
      }}
      onMouseDown={handleCanvasMouseDown}
      onMouseMove={handleMouseMove}
      onMouseUp={handleMouseUp}
      onMouseLeave={handleMouseUp}
      onWheel={handleWheel}
    >
      {/* 画布（含 SVG 连接 + 节点 div）/ Canvas (SVG edges + node divs) */}
      <div
        style={{
          position: 'absolute',
          top: 0,
          left: 0,
          transform: `translate(${pan.x}px, ${pan.y}px) scale(${zoom})`,
          transformOrigin: '0 0',
          transition: dragging || panning ? 'none' : 'transform 0.2s ease',
        }}
      >
        {/* SVG 连接线层 / SVG edge layer */}
        <svg
          ref={svgRef}
          width="1400"
          height="500"
          style={{ position: 'absolute', top: 0, left: 0, pointerEvents: 'none' }}
        >
          <defs>
            {/* 箭头标记 / Arrow marker */}
            <marker
              id="arrowhead"
              markerWidth="10"
              markerHeight="7"
              refX="8"
              refY="3.5"
              orient="auto"
            >
              <polygon points="0 0, 10 3.5, 0 7" fill={token.colorPrimary} />
            </marker>
            {/* 运行中流动动画 / Running flow animation */}
            <marker
              id="arrowhead-active"
              markerWidth="10"
              markerHeight="7"
              refX="8"
              refY="3.5"
              orient="auto"
            >
              <polygon points="0 0, 10 3.5, 0 7" fill="#52c41a" />
            </marker>
          </defs>
          {INITIAL_EDGES.map((edge, i) => {
            const from = nodes.find((n) => n.id === edge.from)
            const to = nodes.find((n) => n.id === edge.to)
            if (!from || !to) return null
            const isActive = from.status === 'done' || from.status === 'running'
            return (
              <path
                key={i}
                d={getEdgePath(from, to)}
                stroke={isActive ? '#52c41a' : token.colorBorderSecondary}
                strokeWidth={2}
                fill="none"
                markerEnd={isActive ? 'url(#arrowhead-active)' : 'url(#arrowhead)'}
                strokeDasharray={from.status === 'running' ? '5,5' : 'none'}
                style={{
                  animation: from.status === 'running' ? 'dash 1s linear infinite' : undefined,
                }}
              />
            )
          })}
        </svg>

        {/* 节点层 / Node layer */}
        {nodes.map((node) => {
          const statusColor = STATUS_COLORS[node.status]
          return (
            <div
              key={node.id}
              onMouseDown={(e) => handleNodeMouseDown(e, node)}
              style={{
                position: 'absolute',
                left: node.x,
                top: node.y,
                width: node.width,
                height: node.height,
                background: statusColor.bg,
                border: `2px solid ${statusColor.border}`,
                borderRadius: 8,
                padding: 8,
                cursor: 'move',
                userSelect: 'none',
                backdropFilter: 'blur(8px)',
                boxShadow:
                  node.status === 'running'
                    ? `0 0 16px ${statusColor.border}66`
                    : '0 2px 8px rgba(0,0,0,0.08)',
                transition: dragging?.id === node.id ? 'none' : 'all 0.3s ease',
              }}
            >
              {/* 标题行 / Title row */}
              <div style={{ display: 'flex', alignItems: 'center', gap: 6, marginBottom: 4 }}>
                <span style={{ fontSize: 20 }}>{node.emoji}</span>
                <div style={{ flex: 1, minWidth: 0 }}>
                  <div
                    style={{
                      fontSize: 12,
                      fontWeight: 600,
                      color: token.colorText,
                      whiteSpace: 'nowrap',
                      overflow: 'hidden',
                      textOverflow: 'ellipsis',
                    }}
                  >
                    {lang.startsWith('zh') ? node.title : node.titleEn}
                  </div>
                </div>
                {/* 状态点 / Status dot */}
                <div
                  style={{
                    width: 8,
                    height: 8,
                    borderRadius: '50%',
                    background: statusColor.border,
                    animation: statusColor.pulse ? 'pulse 1.5s ease infinite' : undefined,
                  }}
                />
              </div>
              {/* 描述 / Description */}
              <Text
                style={{
                  fontSize: 10,
                  color: token.colorTextSecondary,
                  display: '-webkit-box',
                  lineHeight: 1.3,
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                  WebkitLineClamp: 2,
                  WebkitBoxOrient: 'vertical',
                }}
              >
                {node.description}
              </Text>
              {/* 进度条 / Progress bar */}
              {node.status === 'running' && node.progress !== undefined && (
                <div
                  style={{
                    marginTop: 4,
                    height: 3,
                    background: 'rgba(128,128,128,0.2)',
                    borderRadius: 2,
                    overflow: 'hidden',
                  }}
                >
                  <div
                    style={{
                      width: `${node.progress}%`,
                      height: '100%',
                      background: statusColor.border,
                      transition: 'width 0.3s ease',
                    }}
                  />
                </div>
              )}
              {/* 状态标签 / Status tag */}
              <div style={{ position: 'absolute', bottom: 4, right: 6 }}>
                <Tag
                  color={
                    node.status === 'done' ? 'success' :
                    node.status === 'running' ? 'processing' :
                    node.status === 'failed' ? 'error' :
                    'default'
                  }
                  style={{ fontSize: 10, margin: 0, padding: '0 4px' }}
                >
                  {statusText(node.status, lang)}
                </Tag>
              </div>
            </div>
          )
        })}
      </div>

      {/* 工具栏（右上角）/ Toolbar (top-right) */}
      <div
        style={{
          position: 'absolute',
          top: 8,
          right: 8,
          display: 'flex',
          gap: 4,
          background: token.colorBgElevated,
          padding: 4,
          borderRadius: 6,
          boxShadow: '0 2px 8px rgba(0,0,0,0.12)',
        }}
        onMouseDown={(e) => e.stopPropagation()}
      >
        <Tooltip title={lang.startsWith('zh') ? '放大' : 'Zoom in'}>
          <Button size="small" type="text" icon={<ZoomInOutlined />} onClick={zoomIn} />
        </Tooltip>
        <Tooltip title={lang.startsWith('zh') ? '缩小' : 'Zoom out'}>
          <Button size="small" type="text" icon={<ZoomOutOutlined />} onClick={zoomOut} />
        </Tooltip>
        <Tooltip title={lang.startsWith('zh') ? '重置视图' : 'Reset view'}>
          <Button size="small" type="text" icon={<FullscreenOutlined />} onClick={resetView} />
        </Tooltip>
      </div>

      {/* 缩放指示（左下角）/ Zoom indicator (bottom-left) */}
      <div
        style={{
          position: 'absolute',
          bottom: 8,
          left: 8,
          fontSize: 11,
          color: token.colorTextSecondary,
          background: token.colorBgElevated,
          padding: '2px 8px',
          borderRadius: 4,
        }}
        onMouseDown={(e) => e.stopPropagation()}
      >
        {Math.round(zoom * 100)}%
      </div>

      {/* 全局动画样式 / Global animation styles */}
      <style>{`
        @keyframes dash {
          to { stroke-dashoffset: -10; }
        }
        @keyframes pulse {
          0%, 100% { opacity: 1; transform: scale(1); }
          50% { opacity: 0.5; transform: scale(1.3); }
        }
      `}</style>
    </div>
  )
}

export default WorkflowEditor
