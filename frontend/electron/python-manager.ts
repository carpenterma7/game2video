/**
 * python-manager.ts - Python Sidecar 子进程管理 / Python Sidecar Process Manager
 *
 * 中文：管理核心引擎（FastAPI）的 Python 子进程生命周期。
 *      开发模式使用项目根 .venv/bin/python 运行 core_engine/server.py；
 *      打包后使用 process.resourcesPath 下的打包 Python 环境。
 *      提供健康检查轮询、优雅退出、崩溃检测与事件通知。
 * English: Manages the lifecycle of the core engine (FastAPI) Python child process.
 *          Dev mode uses project-root .venv/bin/python to run core_engine/server.py;
 *          packaged builds use bundled Python env under process.resourcesPath.
 *          Provides health-check polling, graceful shutdown, crash detection & events.
 */

import { spawn, ChildProcess } from 'child_process'
import { existsSync } from 'fs'
import { join, dirname } from 'path'
import { EventEmitter } from 'events'
import http from 'http'

/** 健康检查端点配置 / Health check endpoint config */
const HEALTH_HOST = '127.0.0.1'
const HEALTH_PORT = 7878
const HEALTH_PATH = '/api/health'
/** 健康检查最大重试次数 / Max health check retries */
const MAX_RETRIES = 30
/** 每次重试间隔（毫秒）/ Retry interval in ms */
const RETRY_INTERVAL = 500

/**
 * PythonManager - Python 子进程管理器 / Python child process manager
 *
 * 中文：封装 Python 引擎的启动、健康检查、停止与崩溃检测。
 * English: Wraps Python engine start, health check, stop and crash detection.
 */
export class PythonManager extends EventEmitter {
  private process: ChildProcess | null = null
  private crashed = false
  private isDev: boolean

  constructor() {
    super()
    // 判断是否开发模式 / Determine if dev mode
    this.isDev = !app.isPackaged
  }

  /**
   * 启动 Python 引擎 / Start the Python engine
   *
   * 中文：根据环境解析 Python 路径、启动参数与运行时环境变量，spawn 子进程并监听输出。
   * English: Resolves Python path, launch args & runtime env vars by env,
   *          spawns child process and listens.
   */
  async start(): Promise<void> {
    const { pythonBin, args, cwd, env: runtimeEnv } = this.resolvePaths()
    console.log(`[PythonManager] 启动引擎 / Starting engine: ${pythonBin} ${args.join(' ')}`)

    // spawn 子进程 / Spawn child process
    this.process = spawn(pythonBin, args, {
      cwd,
      env: {
        ...process.env,
        ...runtimeEnv,            // 注入运行时环境变量（打包模式含 G2V_GODOT_BIN/G2V_FFMPEG_BIN）/ Inject runtime env
        PYTHONUNBUFFERED: '1', // 禁用缓冲，实时输出日志 / Disable buffering for real-time logs
        G2V_LANG: process.env.G2V_LANG || 'zh-CN',
      },
      stdio: ['ignore', 'pipe', 'pipe'],
    })

    // 监听 stdout / Listen stdout
    this.process.stdout?.on('data', (data: Buffer) => {
      const text = data.toString().trim()
      if (text) console.log(`[Python] ${text}`)
    })

    // 监听 stderr（uvicorn 日志走 stderr）/ Listen stderr (uvicorn logs to stderr)
    this.process.stderr?.on('data', (data: Buffer) => {
      const text = data.toString().trim()
      if (text) console.error(`[Python] ${text}`)
    })

    // 监听退出事件（崩溃检测）/ Listen exit event (crash detection)
    this.process.on('exit', (code, signal) => {
      console.log(`[PythonManager] 进程退出 / Process exited: code=${code} signal=${signal}`)
      this.process = null
      // 非主动停止视为崩溃 / Treat non-intentional stop as crash
      if (!this.intentionallyStopped && code !== 0 && code !== null) {
        this.crashed = true
        this.emit('crash', { code, signal })
      }
    })

    this.process.on('error', (err) => {
      console.error(`[PythonManager] 进程错误 / Process error:`, err)
      this.emit('crash', { error: err.message })
    })

    // 等待健康检查通过 / Wait for health check to pass
    await this.waitForHealth()
  }

  /** 是否主动停止（用于区分崩溃）/ Whether intentionally stopped */
  private intentionallyStopped = false

  /**
   * 等待引擎健康检查通过 / Wait for engine health check to pass
   *
   * 中文：轮询 /api/health，最多重试 MAX_RETRIES 次。
   * English: Polls /api/health, up to MAX_RETRIES retries.
   */
  private async waitForHealth(): Promise<void> {
    for (let i = 0; i < MAX_RETRIES; i++) {
      try {
        const ok = await this.checkHealth()
        if (ok) {
          console.log(`[PythonManager] 引擎就绪 / Engine ready (after ${i + 1} retries)`)
          return
        }
      } catch {
        // 忽略错误继续重试 / Ignore error and retry
      }
      await this.sleep(RETRY_INTERVAL)
    }
    throw new Error(
      `引擎健康检查超时 / Engine health check timeout after ${MAX_RETRIES} retries`,
    )
  }

  /**
   * 单次健康检查 / Single health check
   *
   * 中文：发起 HTTP GET 到 /api/health，返回状态是否 ok。
   * English: Sends HTTP GET to /api/health, returns whether status is ok.
   */
  private checkHealth(): Promise<boolean> {
    return new Promise((resolve, reject) => {
      const req = http.get(
        {
          hostname: HEALTH_HOST,
          port: HEALTH_PORT,
          path: HEALTH_PATH,
          timeout: 2000,
        },
        (res) => {
          let body = ''
          res.on('data', (chunk) => (body += chunk))
          res.on('end', () => {
            try {
              const json = JSON.parse(body)
              resolve(json.status === 'ok')
            } catch {
              resolve(false)
            }
          })
        },
      )
      req.on('error', reject)
      req.on('timeout', () => {
        req.destroy()
        reject(new Error('timeout'))
      })
    })
  }

  /**
   * 停止 Python 引擎 / Stop the Python engine
   *
   * 中文：优雅终止子进程，先发 SIGTERM，超时后 SIGKILL。
   * English: Gracefully terminates child process; SIGTERM then SIGKILL on timeout.
   */
  stop(): void {
    if (!this.process) return
    this.intentionallyStopped = true
    const proc = this.process

    // 优雅终止 / Graceful terminate
    proc.kill('SIGTERM')

    // 超时强杀 / Force kill on timeout
    setTimeout(() => {
      if (!proc.killed) {
        proc.kill('SIGKILL')
      }
    }, 3000)

    this.process = null
  }

  /** 是否已崩溃 / Whether crashed */
  isCrashed(): boolean {
    return this.crashed
  }

  /**
   * 解析 Python 路径、启动参数与运行时环境变量 / Resolve Python path, args & runtime env
   *
   * 中文：
   *   - 开发模式（.venv 存在）：用 .venv 的 python 以模块方式启动 core_engine.server，
   *     运行时由 paths.py 自动发现项目根 runtimes/ 下的 Godot/FFmpeg。
   *   - 打包模式：使用 resourcesPath 下的 PyInstaller 单文件 game2video-engine，
   *     并通过环境变量 G2V_GODOT_BIN/G2V_FFMPEG_BIN 告知 Python 引擎内置运行时的位置
   *     （因 PyInstaller 的 _MEIPASS 不含 Godot/FFmpeg，它们由 Electron extraResources 提供）。
   * English:
   *   - Dev mode (.venv exists): launch core_engine.server as a module via .venv python;
   *     runtimes auto-discovered by paths.py under project-root runtimes/.
   *   - Packaged mode: run the PyInstaller single-file game2video-engine under resourcesPath,
   *     and pass G2V_GODOT_BIN/G2V_FFMPEG_BIN so the Python engine finds the bundled
   *     runtimes (PyInstaller's _MEIPASS lacks Godot/FFmpeg; they come from Electron extraResources).
   */
  private resolvePaths(): {
    pythonBin: string
    args: string[]
    cwd: string
    env: Record<string, string>
  } {
    // 开发模式：检测项目根 .venv 是否存在（比 app.isPackaged 更可靠）
    // Dev mode: detect if project-root .venv exists (more reliable than app.isPackaged)
    // electron/ 的上级是 frontend/，再上级是项目根 / parent of electron/ is frontend/, then project root
    const projectRoot = dirname(dirname(dirname(__filename)))
    const venvPython = join(projectRoot, '.venv', 'bin', 'python')
    if (existsSync(venvPython)) {
      // .venv 存在 → 开发模式 / .venv exists → dev mode
      return {
        pythonBin: venvPython,
        args: ['-m', 'core_engine.server'],
        cwd: projectRoot,
        // 开发模式不注入运行时 env，由 paths.py 第 3 层自动发现 runtimes/
        // Dev mode: no runtime env; paths.py tier 3 auto-discovers runtimes/
        env: {},
      }
    }

    // 打包模式：使用 resourcesPath 下的打包资源 / Packaged: use bundled resources
    const resourcesPath = process.resourcesPath
    const isWin = process.platform === 'win32'
    const exeSuffix = isWin ? '.exe' : ''
    const engineName = `game2video-engine${exeSuffix}`

    // 轻量版检测：resourcesPath 下有 lite-build.marker 则为轻量版
    // Lite build detection: lite-build.marker in resourcesPath indicates lite build
    const isLite = existsSync(join(resourcesPath, 'lite-build.marker'))

    // 用户数据目录（轻量版下载 runtime/assets 到此处）
    // User data dir (lite build downloads runtime/assets here)
    const userDataDir = app.getPath('userData')

    // 构建环境变量 / Build env vars
    const env: Record<string, string> = {}

    if (isLite) {
      // 轻量版：runtime/assets 未打包，指向用户数据目录（可写）
      // Lite: runtimes/assets not bundled, point to writable user data dir
      env.G2V_RUNTIMES_DIR = join(userDataDir, 'runtimes')
      env.G2V_ASSETS_DIR = join(userDataDir, 'assets')
      env.G2V_CUSTOM_ASSETS_DIR = join(userDataDir, 'assets-custom')
      console.log('[PythonManager] 轻量版模式 / Lite build mode — runtimes/assets will be downloaded on demand')
    } else {
      // 完整版：runtime 已打包在 resourcesPath / Full: runtimes bundled in resourcesPath
      // macOS Godot 以 .app bundle 分发，需指向 bundle 内的可执行文件
      // macOS Godot ships as .app bundle; point to executable inside bundle
      if (process.platform === 'darwin') {
        env.G2V_GODOT_BIN = join(
          resourcesPath, 'godot', 'Godot.app', 'Contents', 'MacOS', 'Godot',
        )
      } else {
        env.G2V_GODOT_BIN = join(resourcesPath, 'godot', `godot${exeSuffix}`)
      }
      env.G2V_FFMPEG_BIN = join(resourcesPath, 'ffmpeg', `ffmpeg${exeSuffix}`)
    }

    return {
      // PyInstaller 单文件二进制，自身即入口，无需 -m / PyInstaller single-file binary, self-entry
      pythonBin: join(resourcesPath, 'core_engine', engineName),
      args: [],
      cwd: resourcesPath,
      env,
    }
  }

  /** sleep 工具 / Sleep utility */
  private sleep(ms: number): Promise<void> {
    return new Promise((resolve) => setTimeout(resolve, ms))
  }
}

// 导入 app（避免循环依赖，延后引入）/ Import app lazily to avoid circular deps
import { app } from 'electron'
