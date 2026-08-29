/**
 * useStudioStore.ts - 创作工作台状态 / Studio Workspace State (Zustand)
 *
 * 中文：管理 Studio 工作台状态：项目列表、当前选中项目、故事/维度/角色/资产配置草稿、
 *      模板列表、当前项目的创作（渲染）列表、LLM 角色元信息。
 *      草稿字段为编辑中未保存的值，saveDrafts() 将其写回后端。
 * English: Manages Studio workspace state: project list, selected project, drafts for
 *          story/dimension/roles/asset config, templates, renders of current project,
 *          and LLM role metadata. Drafts are unsaved in-progress values; saveDrafts()
 *          persists them to the backend.
 */

import { create } from 'zustand'
import { api, getLLMRoles, copyProject as copyProjectApi } from '../services/api'
import type {
  Project,
  Render,
  Template,
  CreateProjectRequest,
  Dimension,
  AssetGenConfig,
  SkillConfig,
  RoleDefinition,
  LLMProviderInfo,
  PaginatedResponse,
  TemplateListResponse,
  StoryOptions,
} from '../services/types'

/** 安全解析 JSON 字符串为对象 / Safely parse JSON string to object */
function safeParse<T>(raw: string | null | undefined, fallback: T): T {
  if (!raw) return fallback
  try {
    return JSON.parse(raw) as T
  } catch {
    return fallback
  }
}

/** Studio 状态接口 / Studio state interface */
interface StudioState {
  // ===== 项目列表 / Project list =====
  projects: Project[]
  projectsLoading: boolean
  projectsTotal: number
  // ===== 当前选中项目 / Selected project =====
  currentProject: Project | null
  currentLoading: boolean
  // ===== 草稿字段（编辑中未保存）/ Draft fields (unsaved) =====
  storyDraft: string
  dimensionDraft: Dimension
  llmRolesDraft: Record<string, string>
  assetConfigDraft: AssetGenConfig
  skillConfigDraft: SkillConfig
  templateIdDraft: string | null
  storyOptionsDraft: StoryOptions
  // ===== 模板 / Templates =====
  templates: Template[]
  templatesLoading: boolean
  // ===== 当前项目的创作列表 / Creations (renders) of current project =====
  renders: Render[]
  rendersLoading: boolean
  // ===== LLM 角色元信息（来自全局）/ LLM role meta (global) =====
  roleDefinitions: RoleDefinition[]
  availableProviders: LLMProviderInfo[]
  globalMapping: Record<string, string>

  // ===== 动作 / Actions =====
  /** 拉取项目列表 / Fetch project list */
  fetchProjects: () => Promise<void>
  /** 选中项目（null 清空）/ Select project (null to clear) */
  selectProject: (id: string | null) => Promise<void>
  /** 创建项目，返回新项目 ID / Create project, returns new project ID */
  createProject: (req: CreateProjectRequest) => Promise<string>
  /** 复制项目，返回新项目 ID / Copy project, returns new project ID */
  copyProject: (id: string) => Promise<string>
  /** 删除项目 / Delete project */
  deleteProject: (id: string) => Promise<void>
  /** 保存草稿到后端 / Save drafts to backend (PATCH /projects/{id}) */
  saveDrafts: () => Promise<void>
  /** 更新项目名称 / Update project name (PATCH /projects/{id}) */
  updateProjectName: (name: string) => Promise<void>
  /** 保存生成的驱动代码到后端 / Save generated code to backend (PATCH /projects/{id}) */
  saveGeneratedCode: (code: string) => Promise<void>
  /** 拉取模板列表 / Fetch template list */
  fetchTemplates: () => Promise<void>
  /** 拉取当前项目的创作列表 / Fetch renders of current project */
  fetchRenders: () => Promise<void>
  /** 拉取 LLM 角色元信息 / Fetch LLM role metadata (global) */
  fetchRoleMeta: () => Promise<void>

  // 草稿 setter / Draft setters
  setStoryDraft: (s: string) => void
  setDimensionDraft: (d: Dimension) => void
  setLlmRolesDraft: (r: Record<string, string>) => void
  setAssetConfigDraft: (c: AssetGenConfig) => void
  setSkillConfigDraft: (c: SkillConfig) => void
  setTemplateIdDraft: (t: string | null) => void
  setStoryOptionsDraft: (o: StoryOptions) => void

  /** 重置 / Reset */
  reset: () => void
}

/** 默认资产配置 / Default asset config */
const DEFAULT_ASSET_CONFIG: AssetGenConfig = {
  enable_llm_generation: false,
  default_style: '',
  image_size: '1024x1024',
}

/** 默认技能配置（全部启用）/ Default skill config (all enabled) */
const DEFAULT_SKILL_CONFIG: SkillConfig = { disabled: [] }

/** 默认故事生成选项 / Default story generation options */
const DEFAULT_STORY_OPTIONS: StoryOptions = {
  scene_count: 10,
  total_duration: 60,
  style: '',
  tone: '',
  perspective: '',
}

/**
 * Studio Store / Studio state store
 *
 * 中文：使用 Zustand 创建。项目数据来自后端，不持久化到 localStorage。
 * English: Created with Zustand. Project data comes from backend; not persisted to localStorage.
 */
export const useStudioStore = create<StudioState>((set, get) => ({
  projects: [],
  projectsLoading: false,
  projectsTotal: 0,
  currentProject: null,
  currentLoading: false,
  storyDraft: '',
  dimensionDraft: '3d',
  llmRolesDraft: {},
  assetConfigDraft: { ...DEFAULT_ASSET_CONFIG },
  skillConfigDraft: { ...DEFAULT_SKILL_CONFIG },
  templateIdDraft: null,
  storyOptionsDraft: { ...DEFAULT_STORY_OPTIONS },
  templates: [],
  templatesLoading: false,
  renders: [],
  rendersLoading: false,
  roleDefinitions: [],
  availableProviders: [],
  globalMapping: {},

  fetchProjects: async () => {
    set({ projectsLoading: true })
    try {
      const res = await api.get<PaginatedResponse<Project>>('/projects', {
        page: 1,
        page_size: 100,
      })
      set({ projects: res.items, projectsTotal: res.total })
    } catch (err) {
      console.error('拉取项目列表失败 / Fetch projects failed:', err)
    } finally {
      set({ projectsLoading: false })
    }
  },

  selectProject: async (id) => {
    // null 表示清空选中 / null clears selection
    if (!id) {
      set({
        currentProject: null,
        storyDraft: '',
        dimensionDraft: '3d',
        llmRolesDraft: {},
        assetConfigDraft: { ...DEFAULT_ASSET_CONFIG },
        skillConfigDraft: { ...DEFAULT_SKILL_CONFIG },
        templateIdDraft: null,
        storyOptionsDraft: { ...DEFAULT_STORY_OPTIONS },
        renders: [],
      })
      return
    }
    set({ currentLoading: true })
    try {
      const project = await api.get<Project>(`/projects/${id}`)
      // 同步项目字段到草稿 / Sync project fields to drafts
      set({
        currentProject: project,
        storyDraft: project.story || '',
        dimensionDraft: (project.dimension as Dimension) || '3d',
        llmRolesDraft: safeParse<Record<string, string>>(project.llm_roles, {}),
        assetConfigDraft: safeParse<AssetGenConfig>(
          project.asset_config,
          { ...DEFAULT_ASSET_CONFIG },
        ),
        skillConfigDraft: safeParse<SkillConfig>(
          project.skill_config,
          { ...DEFAULT_SKILL_CONFIG },
        ),
        templateIdDraft: project.template_id,
        storyOptionsDraft: safeParse<StoryOptions>(
          project.story_options,
          { ...DEFAULT_STORY_OPTIONS },
        ),
      })
      // 拉取该项目的创作列表 / Fetch renders of this project
      await get().fetchRenders()
    } catch (err) {
      console.error('选中项目失败 / Select project failed:', err)
      set({ currentProject: null })
    } finally {
      set({ currentLoading: false })
    }
  },

  createProject: async (req) => {
    const project = await api.post<{ id: string }>('/projects', req)
    // 刷新列表并选中新建项目 / Refresh list and select new project
    await get().fetchProjects()
    await get().selectProject(project.id)
    return project.id
  },

  copyProject: async (id) => {
    // 调用后端复制接口 / Call backend copy endpoint
    const newProject = await copyProjectApi(id)
    // 刷新列表并选中复制的新项目 / Refresh list and select the copied project
    await get().fetchProjects()
    await get().selectProject(newProject.id)
    return newProject.id
  },

  deleteProject: async (id) => {
    await api.delete(`/projects/${id}`)
    // 若删除的是当前选中项，清空选中 / Clear selection if deleted the current one
    if (get().currentProject?.id === id) {
      set({ currentProject: null, storyDraft: '', renders: [] })
    }
    await get().fetchProjects()
  },

  saveDrafts: async () => {
    const { currentProject, storyDraft, dimensionDraft, llmRolesDraft, assetConfigDraft, skillConfigDraft, templateIdDraft, storyOptionsDraft } = get()
    if (!currentProject) return
    // 构造更新请求（仅传草稿字段）/ Build update request (draft fields only)
    const updated = await api.patch<Project>(`/projects/${currentProject.id}`, {
      story: storyDraft,
      dimension: dimensionDraft,
      llm_roles: llmRolesDraft,
      asset_config: assetConfigDraft,
      skill_config: skillConfigDraft,
      template_id: templateIdDraft,
      story_options: storyOptionsDraft,
    })
    // 用返回值更新当前项目 / Update current project with returned value
    set({ currentProject: updated })
  },

  updateProjectName: async (name) => {
    const { currentProject } = get()
    if (!currentProject || !name.trim()) return
    // 仅更新项目名称 / Only update project name
    const updated = await api.patch<Project>(`/projects/${currentProject.id}`, {
      name: name.trim(),
    })
    set({ currentProject: updated })
    // 同步更新项目列表中的对应项 / Sync project list item
    set((state) => ({
      projects: state.projects.map((p) =>
        p.id === updated.id ? { ...p, name: updated.name } : p,
      ),
    }))
  },

  saveGeneratedCode: async (code) => {
    const { currentProject } = get()
    if (!currentProject) return
    // 保存生成的驱动代码到项目 / Save generated code to project
    const updated = await api.patch<Project>(`/projects/${currentProject.id}`, {
      generated_code: code,
    })
    set({ currentProject: updated })
  },

  fetchTemplates: async () => {
    set({ templatesLoading: true })
    try {
      const res = await api.get<TemplateListResponse>('/templates')
      set({ templates: res.items })
    } catch (err) {
      console.error('拉取模板列表失败 / Fetch templates failed:', err)
    } finally {
      set({ templatesLoading: false })
    }
  },

  fetchRenders: async () => {
    const { currentProject } = get()
    if (!currentProject) {
      set({ renders: [] })
      return
    }
    set({ rendersLoading: true })
    try {
      const res = await api.get<PaginatedResponse<Render>>(
        `/projects/${currentProject.id}/renders`,
        { page: 1, page_size: 50 },
      )
      set({ renders: res.items })
    } catch (err) {
      console.error('拉取创作列表失败 / Fetch renders failed:', err)
    } finally {
      set({ rendersLoading: false })
    }
  },

  fetchRoleMeta: async () => {
    try {
      const res = await getLLMRoles()
      set({
        roleDefinitions: res.role_definitions,
        availableProviders: res.available_providers,
        globalMapping: res.current_mapping,
      })
    } catch (err) {
      console.error('拉取 LLM 角色元信息失败 / Fetch role meta failed:', err)
    }
  },

  setStoryDraft: (s) => set({ storyDraft: s }),
  setDimensionDraft: (d) => set({ dimensionDraft: d }),
  setLlmRolesDraft: (r) => set({ llmRolesDraft: r }),
  setAssetConfigDraft: (c) => set({ assetConfigDraft: c }),
  setSkillConfigDraft: (c) => set({ skillConfigDraft: c }),
  setTemplateIdDraft: (t) => set({ templateIdDraft: t }),
  setStoryOptionsDraft: (o) => set({ storyOptionsDraft: o }),

  reset: () => {
    set({
      projects: [],
      projectsTotal: 0,
      currentProject: null,
      storyDraft: '',
      dimensionDraft: '3d',
      llmRolesDraft: {},
      assetConfigDraft: { ...DEFAULT_ASSET_CONFIG },
      skillConfigDraft: { ...DEFAULT_SKILL_CONFIG },
      templateIdDraft: null,
      storyOptionsDraft: { ...DEFAULT_STORY_OPTIONS },
      renders: [],
    })
  },
}))
