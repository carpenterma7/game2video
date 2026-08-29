/**
 * api.ts - HTTP API 封装 / HTTP API Wrapper
 *
 * 中文：封装 fetch 调用，统一处理请求头（Accept-Language）、错误解析与重试。
 *      所有请求自动从 localStorage 读取语言并设置 Accept-Language 头。
 * English: Wraps fetch calls, unifies request headers (Accept-Language), error parsing.
 *          All requests auto-read language from localStorage and set Accept-Language header.
 */

import { ApiError, type ApiErrorDetail, type Lang } from './types'
import type {
  ProviderCatalogResponse,
  ModelListResponse,
  TTSEngineInfo,
  VoiceInfo,
  Project,
  ContentGraph,
  NarrationUploadResponse,
  NarrationEditResponse,
  NarrationRegenerateResponse,
  TTSModelsStatusResponse,
  SkillListResponse,
  CreateSkillRequest,
  Skill,
  LLMRolesResponse,
  GenerateImageResponse,
  PreviewRequirementsResponse,
  Dimension,
  CreateLlmTaskRequest,
  CreateLlmTaskResponse,
  ListBgmResponse,
  BgmCategoriesResponse,
  BgmTrack,
  ImportBgmRequest,
} from './types'

/** API 基础地址 / API base URL */
export const API_BASE = 'http://127.0.0.1:7878/api'

/**
 * 获取当前语言 / Get current language
 *
 * 中文：从 localStorage 读取 g2v-lang，默认 zh-CN。
 * English: Reads g2v-lang from localStorage, defaults to zh-CN.
 */
function getLang(): Lang {
  const saved = localStorage.getItem('g2v-lang')
  if (saved === 'zh-CN' || saved === 'en-US') return saved
  return navigator.language.startsWith('zh') ? 'zh-CN' : 'en-US'
}

/**
 * 解析错误响应 / Parse error response
 *
 * 中文：尝试解析后端 {error:{code,message,detail,suggestion}} 结构，失败则用状态码兜底。
 * English: Tries parsing backend {error:{...}} structure, falls back to status code.
 */
async function parseError(response: Response): Promise<ApiError> {
  let detail: ApiErrorDetail
  try {
    const body = await response.json()
    // 后端错误结构：{error:{code,message,...}} / Backend error structure
    if (body.error && body.error.code) {
      detail = body.error as ApiErrorDetail
    } else if (body.detail && typeof body.detail === 'object' && body.detail.code) {
      // FastAPI HTTPException 的 detail 字段 / FastAPI HTTPException detail field
      detail = body.detail as ApiErrorDetail
    } else {
      detail = {
        code: 'UNKNOWN',
        message: body.detail || body.message || `HTTP ${response.status}`,
      }
    }
  } catch {
    // JSON 解析失败，用状态码兜底 / JSON parse failed, fallback to status code
    detail = {
      code: `HTTP_${response.status}`,
      message: `请求失败 / Request failed: ${response.statusText}`,
    }
  }
  return new ApiError(response.status, detail)
}

/** 通用请求选项 / Common request options */
interface RequestOptions {
  method?: 'GET' | 'POST' | 'PATCH' | 'DELETE'
  body?: unknown
  signal?: AbortSignal
  query?: Record<string, string | number | boolean | undefined | null>
}

/**
 * 核心请求方法 / Core request method
 *
 * 中文：构建 URL（含 query），设置头与 body，发送请求并解析响应。
 *      非 2xx 响应抛出 ApiError。
 * English: Builds URL (with query), sets headers & body, sends request and parses response.
 *          Non-2xx responses throw ApiError.
 */
async function request<T>(path: string, options: RequestOptions = {}): Promise<T> {
  const { method = 'GET', body, signal, query } = options

  // 构建 URL（含查询参数）/ Build URL with query params
  let url = `${API_BASE}${path}`
  if (query) {
    const params = new URLSearchParams()
    Object.entries(query).forEach(([k, v]) => {
      if (v !== undefined && v !== null && v !== '') {
        params.append(k, String(v))
      }
    })
    const qs = params.toString()
    if (qs) url += `?${qs}`
  }

  // 构建请求头 / Build headers
  const headers: Record<string, string> = {
    Accept: 'application/json',
    'Accept-Language': getLang(), // i18n 头 / i18n header
  }

  // 有 body 时设置 Content-Type / Set Content-Type when body present
  if (body !== undefined) {
    headers['Content-Type'] = 'application/json'
  }

  // 发送请求 / Send request
  const response = await fetch(url, {
    method,
    headers,
    body: body !== undefined ? JSON.stringify(body) : undefined,
    signal,
  })

  // 解析错误 / Parse error on non-2xx
  if (!response.ok) {
    throw await parseError(response)
  }

  // 204 无内容 / 204 No Content
  if (response.status === 204) {
    return undefined as T
  }

  // 解析 JSON / Parse JSON
  return response.json() as Promise<T>
}

/**
 * api - 对外暴露的 API 对象 / Exported API object
 *
 * 中文：提供 get/post/patch/delete 方法，调用时拼路径。
 * English: Provides get/post/patch/delete methods, paths are appended.
 */
export const api = {
  /** GET 请求 / GET request */
  get<T>(path: string, query?: RequestOptions['query'], signal?: AbortSignal): Promise<T> {
    return request<T>(path, { method: 'GET', query, signal })
  },

  /** POST 请求 / POST request */
  post<T>(path: string, body?: unknown, signal?: AbortSignal): Promise<T> {
    return request<T>(path, { method: 'POST', body, signal })
  },

  /** PATCH 请求 / PATCH request */
  patch<T>(path: string, body?: unknown, signal?: AbortSignal): Promise<T> {
    return request<T>(path, { method: 'PATCH', body, signal })
  },

  /** DELETE 请求 / DELETE request */
  delete<T>(path: string, signal?: AbortSignal): Promise<T> {
    return request<T>(path, { method: 'DELETE', signal })
  },
}

/** 游戏试玩基础 URL（静态文件，不走 /api）/ Game play base URL (static, not under /api) */
export const PLAY_BASE = 'http://127.0.0.1:7878/play'

// ============================================================================
// LLM 专用 API / LLM-specific API helpers
// ============================================================================

/** 获取 Provider 目录 / Get provider catalog */
export async function getProviderCatalog(signal?: AbortSignal): Promise<ProviderCatalogResponse> {
  return api.get<ProviderCatalogResponse>('/settings/llm/catalog', undefined, signal)
}

/** 获取 Provider 的模型列表 / Get models for a provider */
export async function getProviderModels(provider: string, signal?: AbortSignal): Promise<ModelListResponse> {
  return api.get<ModelListResponse>(`/settings/llm/models/${provider}`, undefined, signal)
}

// ============================================================================
// TTS 专用 API / TTS-specific API helpers
// ============================================================================

/** 列出可用 TTS 引擎 / List available TTS engines */
export async function getTTSEngines(signal?: AbortSignal): Promise<{ engines: TTSEngineInfo[]; total: number }> {
  return api.get('/tts/engines', undefined, signal)
}

/** 列出引擎的语音 / List voices for an engine */
export async function getTTSVoices(engine: string, lang?: string, signal?: AbortSignal): Promise<{ voices: VoiceInfo[]; total: number }> {
  return api.get(`/tts/voices/${engine}`, lang ? { lang } : undefined, signal)
}

/** TTS 预览 / TTS preview */
export async function ttsPreview(text: string, engine?: string, voice?: string, signal?: AbortSignal): Promise<{ audio_base64: string; duration: number; engine: string }> {
  return api.post('/tts/preview', { text, engine, voice }, signal)
}

/** 测试 TTS 引擎 / Test TTS engine */
export async function testTTSEngine(engine: string, signal?: AbortSignal): Promise<{ success: boolean; message: string; engine: string }> {
  return api.post('/tts/test', { engine }, signal)
}

/** 获取 TTS 模型下载状态 / Get TTS model download status */
export async function getTTSModelsStatus(signal?: AbortSignal): Promise<TTSModelsStatusResponse> {
  return api.get('/tts/models/status', undefined, signal)
}

/** 启动 TTS 模型下载 / Start TTS model download (returns task_id + events_url for SSE) */
export async function startTTSModelDownload(
  engine: string,
  voiceId?: string,
  force?: boolean,
  signal?: AbortSignal,
): Promise<{ task_id: string; events_url: string; engine: string; voice_id: string | null; message: string }> {
  return api.post('/tts/models/download', { engine, voice_id: voiceId, force }, signal)
}

// ============================================================================
// 文件上传辅助 / File Upload Helper
// ============================================================================

/**
 * 上传文件（FormData）/ Upload file via FormData
 *
 * 中文：api.request() 固定 Content-Type: application/json，无法上传文件。
 *      此函数用 FormData 发送，仅设置 Accept-Language 头（不设 Content-Type，
 *      浏览器自动添加 multipart boundary）。
 * English: api.request() hardcodes JSON content-type, can't upload files.
 *          This sends FormData, only sets Accept-Language (browser adds boundary).
 */
export async function uploadFile<T>(
  path: string,
  file: File,
  query?: Record<string, string | number | boolean | undefined | null>,
  signal?: AbortSignal,
): Promise<T> {
  // 构建 URL（含查询参数）/ Build URL with query params
  let url = `${API_BASE}${path}`
  if (query) {
    const params = new URLSearchParams()
    Object.entries(query).forEach(([k, v]) => {
      if (v !== undefined && v !== null && v !== '') {
        params.append(k, String(v))
      }
    })
    const qs = params.toString()
    if (qs) url += `?${qs}`
  }

  const formData = new FormData()
  formData.append('file', file)

  const response = await fetch(url, {
    method: 'POST',
    headers: {
      Accept: 'application/json',
      'Accept-Language': getLang(),
    },
    body: formData,
    signal,
  })

  if (!response.ok) {
    throw await parseError(response)
  }
  return response.json() as Promise<T>
}

// ============================================================================
// 旁白管理 API / Narration Management API
// ============================================================================

/**
 * 获取项目内容图谱 / Get project content graph
 *
 * 中文：调用 GET /projects/{id}，解析 content_graph JSON 字符串为 ContentGraph 对象。
 *      若项目尚未生成内容，graph 返回 null。
 * English: Calls GET /projects/{id}, parses content_graph JSON string into ContentGraph.
 *          Returns null graph if project has no generated content yet.
 */
export async function getProjectContentGraph(
  projectId: string,
  signal?: AbortSignal,
): Promise<{ project: Project; graph: ContentGraph | null }> {
  const project = await api.get<Project>(`/projects/${projectId}`, undefined, signal)
  let graph: ContentGraph | null = null
  if (project.content_graph) {
    try {
      graph = JSON.parse(project.content_graph) as ContentGraph
    } catch {
      // 解析失败视为无图谱 / Parse failure treated as no graph
      graph = null
    }
  }
  return { project, graph }
}

/**
 * 上传旁白脚本 / Upload narration script
 *
 * 中文：上传 .txt 或 .srt 文件，后端解析分段。apply=true 时直接写入场景旁白。
 * English: Uploads .txt or .srt file; backend parses into segments.
 *          apply=true writes segments into scene narrations directly.
 */
export async function uploadNarrationScript(
  projectId: string,
  file: File,
  options?: { apply?: boolean; numScenes?: number },
  signal?: AbortSignal,
): Promise<NarrationUploadResponse> {
  return uploadFile<NarrationUploadResponse>(
    '/tts/narration/upload',
    file,
    {
      project_id: projectId,
      apply: options?.apply,
      num_scenes: options?.numScenes,
    },
    signal,
  )
}

/**
 * 编辑场景旁白 / Edit scene narration
 *
 * 中文：保存用户编辑的旁白文本到项目 ContentGraph 的指定场景。
 * English: Saves user-edited narration text to a specific scene in project ContentGraph.
 */
export async function editNarration(
  projectId: string,
  sceneId: string,
  narration: string,
  signal?: AbortSignal,
): Promise<NarrationEditResponse> {
  return api.post('/tts/narration/edit', { project_id: projectId, scene_id: sceneId, narration }, signal)
}

/**
 * 重新生成场景旁白 / Regenerate scene narration
 *
 * 中文：调用 LLM 为指定场景生成新的旁白文本（不自动保存，需用户确认后调 editNarration）。
 * English: Calls LLM to generate new narration for a scene (not auto-saved;
 *          user confirms then calls editNarration).
 */
export async function regenerateNarration(
  projectId: string,
  sceneId: string,
  prompt?: string,
  signal?: AbortSignal,
): Promise<NarrationRegenerateResponse> {
  return api.post('/tts/narration/regenerate', { project_id: projectId, scene_id: sceneId, prompt: prompt || '' }, signal)
}

// ============================================================================
// Skill 管理 API / Skill Management API
// ============================================================================

/** 列出全部 Skill / List all skills */
export async function listSkills(category?: string, signal?: AbortSignal): Promise<SkillListResponse> {
  return api.get<SkillListResponse>('/skills', category ? { category } : undefined, signal)
}

/** 创建自定义 Skill / Create custom skill */
export async function createSkill(req: CreateSkillRequest, signal?: AbortSignal): Promise<Skill> {
  return api.post<Skill>('/skills', req, signal)
}

/** 删除自定义 Skill / Delete custom skill */
export async function deleteSkill(name: string, signal?: AbortSignal): Promise<{ deleted: boolean; name: string }> {
  return api.delete(`/skills/${encodeURIComponent(name)}`, signal)
}

// ============================================================================
// LLM 角色 API / LLM Roles API
// ============================================================================

/** 获取 LLM 角色映射 / Get LLM role mapping */
export async function getLLMRoles(signal?: AbortSignal): Promise<LLMRolesResponse> {
  return api.get<LLMRolesResponse>('/settings/llm/roles', undefined, signal)
}

/** 更新 LLM 角色映射 / Update LLM role mapping */
export async function updateLLMRoles(roles: Record<string, string>, signal?: AbortSignal): Promise<LLMRolesResponse> {
  return api.patch<LLMRolesResponse>('/settings/llm/roles', { roles }, signal)
}

// ============================================================================
// 资产生成 API / Asset Generation API
// ============================================================================

/** 手动图片生成 / Manual image generation */
export async function generateImage(
  prompt: string,
  name: string,
  size?: string,
  signal?: AbortSignal,
): Promise<GenerateImageResponse> {
  return api.post<GenerateImageResponse>('/generation/image', { prompt, name, size: size || '1024x1024' }, signal)
}

/** 资产需求预览 / Asset requirement preview (Pass 1, no generation) */
export async function previewRequirements(
  story: string,
  templateId?: string,
  dimension?: Dimension,
  signal?: AbortSignal,
): Promise<PreviewRequirementsResponse> {
  return api.post<PreviewRequirementsResponse>(
    '/generation/preview-requirements',
    { story, template_id: templateId, dimension: dimension || '3d' },
    signal,
  )
}

// ============================================================================
// 项目复制 API / Project Copy API
// ============================================================================

/** 复制项目 / Copy project
 *
 * 中文：复制源项目的所有配置字段，返回新项目。新名称自动添加"副本"/"(copy)"后缀。
 * English: Copies all config fields from source project, returns new project.
 *          New name auto-suffixed with "副本"/"(copy)".
 */
export async function copyProject(projectId: string, signal?: AbortSignal): Promise<Project> {
  return api.post<Project>(`/projects/${projectId}/copy`, undefined, signal)
}

// ============================================================================
// LLM 任务 API / LLM Task API
// ============================================================================

/** 创建 LLM 任务 / Create LLM task (202)
 *
 * 中文：创建并异步启动 LLM 任务，返回 task_id + events_url。
 *      客户端通过 subscribeLlmTask() 订阅 SSE 日志流。
 * English: Creates and starts LLM task async, returns task_id + events_url.
 *          Client subscribes to SSE logs via subscribeLlmTask().
 */
export async function createLlmTask(req: CreateLlmTaskRequest, signal?: AbortSignal): Promise<CreateLlmTaskResponse> {
  return api.post<CreateLlmTaskResponse>('/llm-tasks', req, signal)
}

/** 获取 LLM 任务结果 / Get LLM task result
 *
 * 中文：任务完成后获取最终结果（故事线/素材列表/代码等）。
 * English: Gets final result after task completes (story/assets/code etc.).
 */
export async function getLlmTaskResult(taskId: string, signal?: AbortSignal): Promise<Record<string, unknown>> {
  return api.get<Record<string, unknown>>(`/llm-tasks/${taskId}/result`, undefined, signal)
}

// ============================================================================
// BGM 背景音乐 API / BGM (Background Music) API
// ============================================================================

/** 列出 BGM / List BGM
 *
 * 中文：获取 BGM 列表，可按来源和分类筛选。
 * English: Gets BGM list, filterable by source and category.
 */
export async function listBgm(
  source?: 'all' | 'builtin' | 'custom',
  category?: string,
  signal?: AbortSignal,
): Promise<ListBgmResponse> {
  const params: Record<string, string> = {}
  if (source) params.source = source
  if (category) params.category = category
  return api.get<ListBgmResponse>('/bgm', params, signal)
}

/** 获取 BGM 分类 / Get BGM categories */
export async function getBgmCategories(signal?: AbortSignal): Promise<BgmCategoriesResponse> {
  return api.get<BgmCategoriesResponse>('/bgm/categories', undefined, signal)
}

/** 获取 BGM 详情 / Get BGM by ID */
export async function getBgm(bgmId: string, signal?: AbortSignal): Promise<BgmTrack> {
  return api.get<BgmTrack>(`/bgm/${bgmId}`, undefined, signal)
}

/** 获取 BGM 音频文件 URL / Get BGM audio file URL
 *
 * 中文：返回 BGM 音频文件的完整 URL，供 <audio> 标签使用。
 * English: Returns full URL for BGM audio file, for <audio> element.
 */
export function getBgmFileUrl(bgmId: string): string {
  return `${API_BASE}/bgm/${bgmId}/file`
}

/** 导入自定义 BGM / Import custom BGM
 *
 * 中文：通过源文件路径导入自定义 BGM。
 * English: Import custom BGM via source file path.
 */
export async function importCustomBgm(req: ImportBgmRequest, signal?: AbortSignal): Promise<{ bgm: BgmTrack; success: boolean }> {
  return api.post<{ bgm: BgmTrack; success: boolean }>('/bgm/custom', req, signal)
}

/** 上传 BGM 文件 / Upload BGM file
 *
 * 中文：通过 multipart/form-data 上传 BGM 音频文件。
 * English: Upload BGM audio file via multipart/form-data.
 */
export async function uploadBgmFile(
  file: File,
  name?: string,
  category?: string,
  description?: string,
  signal?: AbortSignal,
): Promise<{ bgm: BgmTrack; success: boolean }> {
  const formData = new FormData()
  formData.append('file', file)
  if (name) formData.append('name', name)
  if (category) formData.append('category', category)
  if (description) formData.append('description', description)

  const lang = getLang()
  const resp = await fetch(`${API_BASE}/bgm/upload`, {
    method: 'POST',
    headers: {
      'Accept-Language': lang,
    },
    body: formData,
    signal,
  })
  if (!resp.ok) {
    throw await parseError(resp)
  }
  return resp.json()
}

/** 删除自定义 BGM / Delete custom BGM */
export async function deleteBgm(bgmId: string, signal?: AbortSignal): Promise<{ success: boolean; bgm_id: string }> {
  return api.delete<{ success: boolean; bgm_id: string }>(`/bgm/${bgmId}`, signal)
}

