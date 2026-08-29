/**
 * types.ts - 全局 TypeScript 类型定义 / Global TypeScript Type Definitions
 *
 * 中文：定义前端与后端 API 交互的所有数据类型，与后端 schema 保持一致。
 * English: Defines all data types for frontend-backend API interaction, aligned with backend schema.
 */

// ============================================================================
// 语言 / Language
// ============================================================================

/** 支持的语言 / Supported languages */
export type Lang = 'zh-CN' | 'en-US'

// ============================================================================
// 维度与 LLM 角色 / Dimension & LLM Roles
// ============================================================================

/** 游戏维度 / Game dimension (2d/3d) */
export type Dimension = '2d' | '3d'

/** LLM 角色键 / LLM role key */
export type LLMRole = 'story_prompt' | 'engine_code' | 'asset_2d' | 'asset_3d' | 'image'

// ============================================================================
// 项目 / Project
// ============================================================================

/** 项目状态 / Project status */
export type ProjectStatus = 'draft' | 'active' | 'generated' | 'archived'

/** 故事生成选项 / Story generation options
 *
 * 中文：故事线生成时用户可配置的参数（场景数、总时长、风格等），会传递给代码生成 LLM。
 * English: User-configurable params for story generation, passed to code generation LLM.
 */
export interface StoryOptions {
  /** 场景数量（默认 10）/ Scene count (default 10) */
  scene_count?: number
  /** 目标总时长（秒，默认 60）/ Target total duration in seconds (default 60) */
  total_duration?: number
  /** 视觉风格（如"赛博朋克"/"水墨风"）/ Visual style */
  style?: string
  /** 叙事基调（如"轻松"/"悬疑"）/ Narrative tone */
  tone?: string
  /** 叙事视角（如"第一人称"/"上帝视角"）/ Narrative perspective */
  perspective?: string
}

/** 渲染选项 / Render options
 *
 * 中文：渲染时的 TTS 配音 / 字幕样式 / BGM / 视频编码参数，参考 MoneyPrinterTurbo 功能。
 * English: Render-time TTS dubbing / subtitle style / BGM / video encoding options,
 *          inspired by MoneyPrinterTurbo.
 */
export interface RenderOptions {
  /** TTS 配音配置 / TTS dubbing config */
  tts?: {
    /** 引擎名（edge_tts/azure/openai_tts/gtts 等）/ Engine name */
    engine?: string
    /** 语音名 / Voice name */
    voice?: string
    /** 语速（如 "+0%"）/ Speaking rate */
    rate?: string
    /** 音量（如 "+0%"）/ Volume */
    volume?: string
    /** 音调（如 "+0Hz"）/ Pitch */
    pitch?: string
  }
  /** 字幕配置 / Subtitle config */
  subtitle?: {
    /** 是否启用字幕 / Enable subtitle */
    enabled?: boolean
    /** 字体名（如 "Arial"/"微软雅黑"）/ Font name */
    font?: string
    /** 字号 / Font size */
    font_size?: number
    /** 主颜色（ASS 格式 &H00BBGGRR）/ Primary color (ASS format) */
    color?: string
    /** 描边颜色（ASS 格式）/ Outline color */
    outline_color?: string
    /** 位置（top/center/bottom）/ Position */
    position?: string
    /** 单行最大字符数 / Max chars per line */
    max_chars?: number
  }
  /** 背景音乐配置 / BGM config */
  bgm?: {
    /** BGM ID（从 BGM 库选择，优先于 path）/ BGM ID (from library, takes precedence over path) */
    bgm_id?: string
    /** BGM 文件路径（直接指定）/ BGM file path (direct) */
    path?: string
    /** BGM 音量（0.0-1.0）/ BGM volume */
    volume?: number
  }
  /** 视频编码配置 / Video encoding config */
  video?: {
    /** CRF 值（18-28，越小质量越高）/ CRF value (lower = higher quality) */
    crf?: number
    /** 编码预设（ultrafast/superfast/veryfast/faster/fast/medium/slow/slower/veryslow）/ Preset */
    preset?: string
  }
}

/** 项目 / Project */
export interface Project {
  id: string
  name: string
  prompt: string
  template_id: string | null
  status: ProjectStatus
  content_graph: string | null // JSON 字符串 / JSON string
  created_at: string // ISO 时间 / ISO datetime
  updated_at?: string
  // Studio 工作台新字段 / Studio new fields
  story?: string | null                    // 故事线 / Storyline
  dimension?: Dimension | null             // 维度 / Dimension
  llm_roles?: string | null               // JSON 字符串 / JSON string
  skill_config?: string | null            // JSON 字符串 / JSON string
  asset_config?: string | null            // JSON 字符串 / JSON string
  generated_code?: string | null          // 预生成代码 JSON / Pre-generated code JSON
  story_options?: string | null           // 故事生成选项 JSON / Story options JSON string
}

/** 分页列表响应 / Paginated list response */
export interface PaginatedResponse<T> {
  items: T[]
  total: number
  page: number
  page_size: number
}

/** 创建项目请求 / Create project request */
export interface CreateProjectRequest {
  name: string
  prompt: string
  template_id?: string | null
  // Studio 工作台新字段 / Studio new fields
  story?: string
  dimension?: Dimension
  llm_roles?: Record<string, string>
  skill_config?: SkillConfig
  asset_config?: AssetGenConfig
  story_options?: StoryOptions          // 故事生成选项 / Story generation options
}

// ============================================================================
// 渲染 / Render
// ============================================================================

/** 渲染任务状态 / Render task status（数据库存储形态）/ DB-stored form */
export type RenderStatus =
  | 'queued'
  | 'agent'
  | 'testing'
  | 'rendering'
  | 'postprocess'
  | 'done'
  | 'failed'

/** 渲染任务 / Render task */
export interface Render {
  id: string
  project_id: string
  status: RenderStatus
  stage: string | null
  progress: number // 0.0 - 1.0
  output_modes: string // 逗号分隔 / comma-separated, e.g. "video,game"
  resolution: string
  fps: number
  video_path: string | null
  game_path: string | null
  play_url: string | null
  cost_cny: number
  token_input: number
  token_output: number
  repair_attempts: number
  error_log: string | null
  created_at: string
  completed_at: string | null
}

/** 创建渲染任务请求 / Create render request */
export interface CreateRenderRequest {
  project_id: string
  prompt?: string
  template_id?: string | null
  output_modes: string[] // ["video", "game"]
  resolution: string // 720p / 1080p / 4k
  fps: number // 24 / 30 / 60
  lang?: string
  dry_run?: boolean
  // Studio 工作台新字段 / Studio new fields
  story?: string
  dimension?: Dimension
  llm_roles?: Record<string, string>
  skill_config?: SkillConfig
  asset_config?: AssetGenConfig
  fill_values?: Record<string, string>
  use_generated_code?: boolean             // 使用预生成代码 / Use pre-generated code
  render_options?: RenderOptions           // 渲染选项（TTS/字幕/BGM/编码）/ Render options
}

/** 创建渲染任务响应 / Create render response（202）/ 202 response */
export interface CreateRenderResponse {
  render_id: string
  project_id: string
  status: 'queued'
  estimated_cost_cny: number
  output_modes: string[]
  events_url: string
}

/** 渲染结果 / Render result */
export interface RenderResult {
  render_id: string
  status: RenderStatus
  video_path: string | null
  game_path: string | null
  play_url: string | null
  cost_cny: number
  token_input: number
  token_output: number
  repair_attempts: number
  project: Project | null
  llm_calls: LLMCall[]
}

// ============================================================================
// 进度事件（SSE）/ Progress Event (SSE)
// ============================================================================

/** 进度阶段 / Progress stage */
export type ProgressStage = 'story' | 'asset_gen' | 'agent' | 'test' | 'render' | 'postprocess' | 'done' | 'failed'

/** 进度事件 / Progress event */
export interface ProgressEvent {
  stage: ProgressStage
  progress: number // 0.0 - 1.0
  message: string
  detail?: string | null
  attempts?: number | null
  sub_mode?: string | null // "video" | "game"
}

// ============================================================================
// 模板 / Template
// ============================================================================

/** 模板填充点 / Template fill point */
export interface FillPoint {
  name: string
  type: string
  description: string
}

/** 场景模板 / Scene template */
export interface Template {
  id: string
  name: string
  category: string
  description: string
  default_duration?: number
  fill_points?: FillPoint[]
  constraints?: Record<string, unknown>
}

/** 模板列表响应 / Template list response */
export interface TemplateListResponse {
  items: Template[]
  total: number
  category: string | null
}

// ============================================================================
// 资产 / Asset
// ============================================================================

/** CC0 资产 / CC0 asset（仅 BGM 音频仍走文件体系 / only BGM audio still uses files） */

// ============================================================================
// 设置 / Settings
// ============================================================================

/** LLM Provider 配置 / LLM provider config（API 返回时 api_key 已脱敏）/ api_key masked in API response */
export interface LLMProviderConfig {
  type: 'litellm' | 'openai_compatible' | 'anthropic'
  base_url: string
  api_key: string
  model: string
  name: string
  // 新增字段 / New fields
  litellm_prefix?: string
  api_key_env?: string
  region?: string
  features?: string[]
  docs_url?: string
  is_local?: boolean
}

/** Provider 目录项 / Provider catalog entry */
export interface ProviderCatalogEntry {
  name: string
  litellm_prefix: string
  display_name: string
  supported_models: string[]
  default_model: string
  api_key_env: string
  base_url: string
  docs_url: string
  region: string
  features: string[]
  is_local: boolean
}

/** Provider 目录响应 / Provider catalog response */
export interface ProviderCatalogResponse {
  providers: ProviderCatalogEntry[]
  by_region: {
    cloud: ProviderCatalogEntry[]
    local: ProviderCatalogEntry[]
  }
  total: number
}

/** 模型列表响应 / Model list response */
export interface ModelListResponse {
  provider: string
  models: string[]
  default: string
  display_name: string
  docs_url: string
}

/** LLM 配置 / LLM config */
export interface LLMConfig {
  provider: string
  providers: Record<string, LLMProviderConfig>
  roles?: Record<string, string> // 多 LLM 角色映射 / Multi-LLM role mapping
}

/** 路径配置 / Paths config */
export interface PathsConfig {
  godot_bin: string
  ffmpeg_bin: string
  projects_dir: string
  outputs_dir: string
}

/** 渲染配置 / Render config */
export interface RenderConfig {
  default_resolution: string
  default_fps: number
  timeout_seconds: number
}

/** TTS 配置（扩展）/ TTS config (extended) */
export interface TTSConfig {
  voice_zh: string
  voice_en: string
  // 引擎与参数 / Engine and params
  engine: string
  rate: string
  pitch: string
  volume: string
  enable_ssml: boolean
  // 云端 TTS / Cloud TTS
  cloud_provider: string
  cloud_api_key: string
  cloud_region: string
  // CosyVoice / CosyVoice local engine
  cosyvoice_model_path: string
  cosyvoice_device: string
  cosyvoice_voice: string
  // 旁白文本来源 / Narration source
  narration_source: 'llm' | 'user_upload' | 'editable'
  // 按场景语音映射 / Per-scene voice mapping
  scene_voices: Record<string, string>
}

/** TTS 引擎信息 / TTS Engine info */
export interface TTSEngineInfo {
  name: string
  display_name: string
  is_local: boolean
  is_available: boolean
  needs_config: boolean
  description: string
  icon?: string
}

/** 语音信息 / Voice info */
export interface VoiceInfo {
  name: string
  display_name: string
  lang: string
  gender: string
  engine: string
  preview_url?: string
}

/** i18n 配置 / i18n config */
export interface I18nConfig {
  language: string
}

/** 完整应用配置 / Full app config */
export interface Settings {
  llm: LLMConfig
  paths: PathsConfig
  render: RenderConfig
  tts: TTSConfig
  i18n: I18nConfig
}

/** 更新配置请求 / Update config request */
export interface UpdateSettingsRequest {
  llm?: Partial<LLMConfig> & { providers?: Record<string, Partial<LLMProviderConfig>> }
  paths?: Partial<PathsConfig>
  render?: Partial<RenderConfig>
  tts?: Partial<TTSConfig>
  i18n?: Partial<I18nConfig>
}

/** LLM Provider 列表项 / LLM provider list item */
export interface LLMProviderInfo {
  name: string
  type: string
  model: string
  base_url: string
  is_active: boolean
  has_key: boolean
  display_name: string
  // 新增字段 / New fields
  litellm_prefix?: string
  region?: string
  features?: string[]
  docs_url?: string
  is_local?: boolean
  api_key_env?: string
}

/** LLM Provider 列表响应 / LLM provider list response */
export interface LLMProviderListResponse {
  providers: LLMProviderInfo[]
  total: number
}

/** 测试 LLM 响应 / Test LLM response */
export interface TestLLMResponse {
  success: boolean
  message: string
  provider: string | null
}

// ============================================================================
// 健康检查 / Health
// ============================================================================

/** 系统健康状态 / System health status */
export interface HealthStatus {
  godot: {
    available: boolean
    version: string | null
    /** 解析后的实际路径 / Resolved actual path */
    path: string
  }
  ffmpeg: {
    available: boolean
    path: string
  }
  llm: {
    configured: boolean
    provider: string | null
  }
  database: {
    available: boolean
  }
  all_ready: boolean
}

/** 简易健康检查响应 / Simple health response */
export interface HealthResponse {
  status: string
  service?: string
  version: string
}

// ============================================================================
// 资源管理 / Resources Management
// ============================================================================

/** 运行时状态 / Runtime status */
export interface RuntimeStatus {
  godot: { available: boolean; version: string | null; path: string }
  ffmpeg: { available: boolean; path: string }
  /** 是否轻量版（未打包 runtime/asset）/ Is lite build */
  is_lite: boolean
  /** 轻量版运行时下载目录 / Lite build runtimes download dir */
  runtimes_dir: string | null
}

// ============================================================================
// 模块管理 / Module Management
// ============================================================================

/** 模块分类 / Module category */
export type ModuleCategory = 'engine' | 'python' | 'nodejs'

/** 模块安装类型 / Module install type */
export type ModuleInstallType = 'download' | 'pip' | 'pip-all' | 'npm' | 'check-only'

/** 单个模块状态 / Single module status */
export interface ModuleStatus {
  /** 模块 ID / Module ID */
  id: string
  /** 显示名称（中英双语）/ Display name (bilingual) */
  name: string
  /** 描述 / Description */
  description: string
  /** 分类: engine | python | nodejs / Category */
  category: ModuleCategory
  /** 是否已安装 / Is installed */
  installed: boolean
  /** 版本号（如已安装）/ Version (if installed) */
  version: string | null
  /** 安装类型 / Install type */
  install_type: ModuleInstallType
  /** 安装目标（包名/下载目标）/ Install target (package name / download target) */
  install_target: string
}

/** 模块状态列表响应 / Modules status list response */
export interface ModulesStatusResponse {
  modules: ModuleStatus[]
  total: number
  installed: number
  missing: number
}

/** 模块安装请求 / Module install request */
export interface ModuleInstallRequest {
  module: string
}

/** 模块安装响应 / Module install response */
export interface ModuleInstallResponse {
  task_id: string
  events_url: string
  module: string
  module_name: string
}

/** 下载事件级别 / Download event level */
export type DownloadLogLevel = 'info' | 'warning' | 'error' | 'success'

/** 下载事件（SSE）/ Download event (SSE) */
export interface DownloadEvent {
  level: DownloadLogLevel
  message: string
  /** 进度 0.0 - 1.0 / Progress 0.0 - 1.0 */
  progress?: number | null
  /** 阶段标识 / Stage identifier */
  stage?: string
  /** 进度详情（如 "1234KB / 5678KB"）/ Progress detail */
  detail?: string | null
  /** ISO 时间戳 / ISO timestamp */
  timestamp?: string
}

/** 下载任务状态 / Download task status */
export type DownloadStatus = 'idle' | 'running' | 'done' | 'failed' | 'cancelled'

/** 启动下载响应 / Start download response (202) */
export interface StartDownloadResponse {
  task_id: string
  events_url: string
}

/** 完成事件（SSE done）/ Done event (SSE done) */
export interface DownloadDoneEvent {
  success: boolean
  message: string
  cancelled?: boolean
  timestamp?: string
}

/** 代码化素材条目 / Code asset entry
 *
 * 中文：零素材架构下的素材条目，每个素材是一段 GDScript/Shader 代码。
 * English: Asset entry under the zero-material architecture; each asset is a
 *          GDScript/Shader code snippet.
 */
export interface AssetEntry {
  /** 素材 ID / Asset ID */
  id: string
  /** 名称 / Name */
  name: string
  /** 固定为 "code" / Always "code" */
  type: string
  /** 代码类型: gdscript_procedural | sdf_shader | draw2d / Code type */
  code_type: string
  /** 分类: character | prop | environment | effect / Category */
  category: string
  /** GDScript/Shader 代码 / GDScript or Shader code */
  code: string
  /** 来源: "builtin" | "custom" / Source */
  source?: string
  /** 标签 / Tags */
  tags?: string[]
  /** 描述 / Description */
  description?: string
  /** 调用方式说明 / Usage instructions */
  usage?: string
  /** 默认参数 / Default params */
  params?: Record<string, unknown>
  [key: string]: unknown
}

/** 资产分类统计响应 / Asset categories response */
export interface AssetCategoriesResponse {
  by_type: Record<string, number>
  custom_count: number
  builtin_count: number
  total: number
}

/** 可下载资产源条目 / Downloadable asset source entry
 *
 * 中文：对应后端 asset_sources.json 中的一个 pack 条目。
 * English: One pack entry from backend asset_sources.json.
 */
export interface AssetSourceEntry {
  /** 包 ID / Pack ID */
  id: string
  /** 包名称 / Pack name */
  name: string
  /** 作者 / Author */
  author?: string
  /** 来源（quaternius/kenney/github/...）/ Source */
  source: string
  /** 许可证（CC0/CC-BY/CC-BY-SA）/ License */
  license: string
  /** 主页或 pack 页面 URL / Homepage or pack page URL */
  url?: string
  /** 主页（与 url 可能不同）/ Homepage */
  homepage?: string
  /** 下载类型（gdrive/github-zip/scrape-zip/direct）/ Download type */
  download_type?: string
  /** 分类（character/animal/furniture/structure/...）/ Category */
  category: string
  /** 描述 / Description */
  description: string
  /** 标签 / Tags */
  tags?: string[]
  /** 预估体积（MB）/ Estimated size in MB */
  size_mb?: number
  /** 解压目标目录 / Extract target dir */
  extract_to?: string
  /** 署名文本（CC-BY 类）/ Attribution text */
  attribution?: string
}

/** 手动下载源（需浏览器介入）/ Manual source (requires browser) */
export interface ManualSourceEntry {
  id: string
  name: string
  homepage?: string
  license: string
  description: string
  download_hint?: string
}

/** /api/resources/asset-sources 响应 / asset-sources response */
export interface AssetSourcesResponse {
  assets: AssetSourceEntry[]
  assets_manual: ManualSourceEntry[]
  bgm: AssetSourceEntry[]
  bgm_manual: ManualSourceEntry[]
  total_packs: number
  total_tracks: number
}

/** BGM 下载请求 / BGM download request */
export interface BgmDownloadRequest {
  /** BGM 源 / BGM source */
  source?: string
  /** 风格 / Style category */
  category?: string
  /** 预览 / Dry-run */
  dry_run?: boolean
}

/** 资产/BGM 下载响应 / Asset/BGM download response */
export interface DownloadResponse {
  /** 任务 ID / Task ID */
  task_id: string
  /** SSE 事件流 URL / SSE events URL */
  events_url: string
  /** 资产源 / Source */
  source: string
  /** 分类 / Category */
  category?: string
}

/** 创建代码化素材请求 / Create code asset request */
export interface CreateCodeAssetRequest {
  /** 素材名称 / Asset name */
  name: string
  /** GDScript/Shader 代码 / GDScript or Shader code */
  code: string
  /** 代码类型: gdscript_procedural | sdf_shader | draw2d / Code type */
  code_type?: string
  /** 分类: character | prop | environment | effect / Category */
  category?: string
  /** 自定义 ID，不传自动生成 / Custom ID, auto-generated if omitted */
  asset_id?: string
  /** 标签 / Tags */
  tags?: string[]
  /** 描述 / Description */
  description?: string
  /** 默认参数 / Default params */
  params?: Record<string, unknown>
  /** 调用方式说明 / Usage instructions */
  usage?: string
}

/** 更新代码化素材请求 / Update code asset request
 *
 * 中文：所有字段可选，仅更新传入的字段。
 * English: All fields optional; only provided fields are updated.
 */
export interface UpdateAssetRequest {
  name?: string
  code?: string
  code_type?: string
  category?: string
  tags?: string[]
  description?: string
  params?: Record<string, unknown>
  usage?: string
}

// ============================================================================
// BGM 背景音乐 / BGM (Background Music)
// ============================================================================

/** BGM 条目 / BGM entry */
export interface BgmTrack {
  /** BGM ID */
  id: string
  /** 显示名称 / Display name */
  name: string
  /** 文件名 / Filename */
  filename: string
  /** 格式（mp3/wav/ogg 等）/ Format */
  format: string
  /** 来源: "builtin" | "custom" / Source */
  source: 'builtin' | 'custom'
  /** 文件绝对路径 / Absolute file path */
  path: string
  /** 分类（calm/upbeat/inspiring/emotional/technology/general）/ Category */
  category: string
  /** 描述 / Description */
  description: string
}

/** 列出 BGM 响应 / List BGM response */
export interface ListBgmResponse {
  items: BgmTrack[]
  total: number
  source: string
  category: string | null
}

/** 导入自定义 BGM 请求 / Import custom BGM request */
export interface ImportBgmRequest {
  source_path: string
  name?: string
  category?: string
  description?: string
}

/** BGM 分类列表响应 / BGM categories response */
export interface BgmCategoriesResponse {
  categories: string[]
}

// ============================================================================
// 内容图谱 / Content Graph（前端镜像，对应后端 schemas/content_graph.py）
// ============================================================================

/** 场景角色 / Scene character（前端镜像）/ Scene character (frontend mirror) */
export interface SceneCharacter {
  id?: string
  asset_id?: string
  name?: string
}

/** 字幕/标题覆盖层 / Text overlay (frontend mirror) */
export interface SceneTextOverlay {
  text: string
  start_time?: number
  duration?: number
  position?: string
}

/** 场景（前端镜像）/ Scene (frontend mirror)
 *
 * 中文：对应后端 schemas/content_graph.py 的 Scene，仅保留旁白编辑器所需字段。
 * English: Mirrors backend Scene; only fields needed by the narration editor.
 */
export interface Scene {
  id: string
  name: string
  template?: string
  duration: number
  characters?: SceneCharacter[]
  actions?: Array<{ skill: string; start_time?: number; duration?: number }>
  narration: string | null
  text_overlays?: SceneTextOverlay[]
}

/** 内容图谱（前端镜像）/ ContentGraph (frontend mirror) */
export interface ContentGraph {
  title: string
  description?: string
  template?: string
  scenes: Scene[]
  transitions?: Array<Record<string, unknown>>
  total_duration: number
  output_modes?: string[]
  bgm?: string | null
}

// ============================================================================
// 旁白管理 / Narration Management
// ============================================================================

/** 旁白脚本上传响应 / Narration script upload response */
export interface NarrationUploadResponse {
  success: boolean
  project_id: string
  segments: string[]
  count: number
  message: string
  /** 当 apply=true 时返回更新后的图谱 / Updated graph when apply=true */
  graph?: ContentGraph
}

/** 旁白编辑响应 / Narration edit response */
export interface NarrationEditResponse {
  success: boolean
  project_id: string
  scene_id: string
  narration: string
  message: string
}

/** 旁白重新生成响应 / Narration regenerate response */
export interface NarrationRegenerateResponse {
  success: boolean
  project_id: string
  scene_id: string
  narration: string
  message: string
}

// ============================================================================
// TTS 模型下载管理 / TTS Model Download Management
// ============================================================================

/** TTS 模型状态项 / TTS model status item */
export interface TTSModelInfo {
  /** 引擎名: sherpa | cosyvoice / Engine name */
  engine: string
  /** Sherpa 语音 ID (zh/en)，cosyvoice 为 null / Sherpa voice ID, null for cosyvoice */
  voice_id: string | null
  /** 是否已下载 / Whether downloaded */
  downloaded: boolean
  /** 模型目录路径 / Model directory path */
  path: string | null
  /** 模型大小（MB）/ Model size in MB */
  size_mb: number
}

/** TTS 模型状态响应 / TTS model status response */
export interface TTSModelsStatusResponse {
  models: TTSModelInfo[]
  total: number
  models_dir: string
}

// ============================================================================
// LLM 调用记录 / LLM Call Log
// ============================================================================

/** LLM 调用记录 / LLM call log */
export interface LLMCall {
  id: string
  render_id?: string
  provider: string
  model: string
  input_tokens: number
  output_tokens: number
  cost_cny: number
  created_at: string
}

// ============================================================================
// 错误 / Error
// ============================================================================

/** 后端统一错误结构 / Backend unified error structure */
export interface ApiErrorDetail {
  code: string
  message: string
  detail?: unknown
  suggestion?: string
}

/** API 错误 / API error（抛出用）/ thrown error */
export class ApiError extends Error {
  code: string
  status: number
  detail?: unknown
  suggestion?: string

  constructor(status: number, error: ApiErrorDetail) {
    super(error.message)
    this.name = 'ApiError'
    this.code = error.code
    this.status = status
    this.detail = error.detail
    this.suggestion = error.suggestion
  }
}

// ============================================================================
// Studio 工作台：LLM 角色 / Skill / 资产生成 / Studio: LLM Roles / Skills / Asset Gen
// ============================================================================

/** LLM 角色定义 / LLM role definition */
export interface RoleDefinition {
  key: string
  zh: string
  en: string
}

/** LLM 角色映射响应 / LLM roles response（与后端 GET /settings/llm/roles 对齐 / aligned with backend）*/
export interface LLMRolesResponse {
  role_definitions: RoleDefinition[]
  current_mapping: Record<string, string> // {role: provider_name}
  available_providers: LLMProviderInfo[] // Provider 信息列表 / Provider info list
  total_roles: number
}

/** 更新 LLM 角色映射请求 / Update LLM roles request */
export interface UpdateLLMRolesRequest {
  roles: Record<string, string>
}

/** Skill 定义 / Skill definition */
export interface Skill {
  name: string
  description: string
  category: string
  parameters?: Record<string, unknown>
  gdscript_example?: string
  is_custom?: boolean
}

/** Skill 列表响应 / Skill list response */
export interface SkillListResponse {
  skills: Skill[]
  total: number
  by_category: Record<string, Skill[]>
}

/** 创建 Skill 请求 / Create skill request */
export interface CreateSkillRequest {
  name: string
  description: string
  category?: string
  parameters?: Record<string, unknown>
  gdscript_example?: string
}

/** 资产需求 / Asset requirement (from Pass 1 preview) */
export interface AssetRequirement {
  kind: string // image / 3d / audio
  name: string
  desc: string
  prompt: string
}

/** 资产生成配置 / Asset generation config */
export interface AssetGenConfig {
  enable_llm_generation?: boolean // 是否启用 LLM 生成 / Enable LLM generation
  default_style?: string // 默认风格 / Default style
  image_size?: string // 图片尺寸 / Image size
}

/** 项目级技能配置 / Project-level skill config (enable/disable) */
export interface SkillConfig {
  enabled?: string[] // 显式白名单（空/缺省=不限制）/ Explicit whitelist (empty=unrestricted)
  disabled?: string[] // 显式禁用名单（opt-out 模式）/ Disabled list (opt-out mode)
}

/** 资产需求预览响应 / Asset requirement preview response */
export interface PreviewRequirementsResponse {
  requirements: AssetRequirement[]
  asset_refs: Record<string, string | null>
  scenes_breakdown: Array<Record<string, unknown>>
  error?: string
}

/** 图片生成响应 / Image generation response */
export interface GenerateImageResponse {
  asset_id: string
  path: string
  url?: string
  message?: string
}

// ============================================================================
// LLM 任务（SSE 日志流）/ LLM Task (SSE log stream)
// ============================================================================

/** LLM 任务类型 / LLM task type */
export type LlmTaskType = 'story_gen' | 'asset_gen' | 'code_gen'

/** 创建 LLM 任务请求 / Create LLM task request */
export interface CreateLlmTaskRequest {
  project_id: string
  task_type: LlmTaskType
  lang: string                       // "zh" | "en" / Language
  description?: string               // story_gen 必填 / Required for story_gen
  asset_prompt?: string              // asset_gen 必填 / Required for asset_gen
  story_options?: StoryOptions       // story_gen 选项（场景数/时长/风格）/ Story gen options
}

/** 创建 LLM 任务响应 / Create LLM task response (202) */
export interface CreateLlmTaskResponse {
  task_id: string
  events_url: string
}

/** LLM 日志事件（SSE）/ LLM log event (SSE) */
export interface LlmLogEvent {
  type: 'log' | 'result' | 'done' | 'ping'
  level?: string                     // info / warning / error / success
  message?: string
  data?: Record<string, unknown>     // result 事件的数据 / Data for result events
  success?: boolean                  // done 事件的成功标志 / Success flag for done events
  error?: string | null
  timestamp?: string
}

/** 预生成代码结构 / Pre-generated code structure */
export interface GeneratedCode {
  content_graph: Record<string, unknown>
  files: Record<string, string>
}

