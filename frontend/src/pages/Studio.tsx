/**
 * Studio.tsx - 创作工作台主页面 / Studio Workspace Main Page
 *
 * 中文：项目列表已迁移到 AppLayout 侧边栏上部，本页面仅渲染右侧工作区。
 *      - 未选中项目：显示 Gallery 首页（品牌 Hero + 模板画廊 + 最近作品）
 *      - 已选中项目：渲染 StudioWorkspace（5 个 Tab：故事/配置/素材/技能/创作）
 * English: Project list moved to sidebar; this page renders only the right workspace.
 *          - No project selected: Gallery home (Hero + templates + recent works)
 *          - Project selected: StudioWorkspace (5 tabs: story/config/assets/skills/creations)
 */

import React, { useEffect } from 'react'
import { Spin } from 'antd'
import { useParams } from 'react-router-dom'
import { useStudioStore } from '../store/useStudioStore'
import StudioWorkspace from './studio/StudioWorkspace'
import GalleryHome from './GalleryHome'

/**
 * Studio - 创作工作台主页面 / Studio workspace main page
 */
const Studio: React.FC = () => {
  const { projectId } = useParams<{ projectId: string }>()
  const { currentProject, currentLoading, selectProject } = useStudioStore()

  useEffect(() => {
    if (projectId && projectId !== currentProject?.id) {
      selectProject(projectId)
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [projectId])

  // 触发新建项目 Modal（通过自定义事件，StudioProjectList 监听）
  // Trigger new project modal via custom event (StudioProjectList listens)
  const handleNewProject = () => {
    window.dispatchEvent(new CustomEvent('g2v:new-project'))
  }

  if (currentLoading) {
    return (
      <div style={{ display: 'flex', justifyContent: 'center', padding: 80 }}>
        <Spin size="large" />
      </div>
    )
  }

  if (currentProject) {
    return <StudioWorkspace />
  }

  // 无选中项目 → 显示 Gallery 首页 / No project → show Gallery home
  return <GalleryHome onNewProject={handleNewProject} />
}

export default Studio
