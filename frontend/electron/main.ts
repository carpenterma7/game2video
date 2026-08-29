/**
 * main.ts - Electron 主进程入口 / Electron Main Process Entry
 *
 * 中文：创建应用窗口、管理 Python 引擎生命周期、注册 IPC 处理器。
 *      安全配置：contextIsolation=true, nodeIntegration=false。
 * English: Creates app window, manages Python engine lifecycle, registers IPC handlers.
 *          Security: contextIsolation=true, nodeIntegration=false.
 */

import { app, BrowserWindow, shell, dialog } from 'electron'
import { join } from 'path'
import { PythonManager } from './python-manager'
import { registerIpcHandlers } from './ipc-handlers'

// 全局 Python 管理器引用（避免被 GC）/ Global Python manager ref (avoid GC)
let pythonManager: PythonManager | null = null
// 主窗口引用 / Main window reference
let mainWindow: BrowserWindow | null = null

/**
 * 检测系统语言并设入环境变量 / Detect system locale and set env var
 *
 * 中文：zh 开头设 zh-CN，否则 en-US，写入 G2V_LANG 供 Python 引擎读取。
 * English: zh prefix → zh-CN, else en-US; written to G2V_LANG for Python engine.
 */
function detectAndSetLocale(): void {
  const locale = app.getLocale()
  const lang = locale.startsWith('zh') ? 'zh-CN' : 'en-US'
  process.env.G2V_LANG = lang
  console.log(`[Main] 系统语言 / System locale: ${locale} → ${lang}`)
}

/**
 * 创建主窗口 / Create the main window
 *
 * 中文：创建 1280x800 窗口，加载 Vite dev server（开发）或本地文件（打包）。
 * English: Creates 1280x800 window, loads Vite dev server (dev) or local file (packaged).
 */
function createWindow(): void {
  mainWindow = new BrowserWindow({
    width: 1280,
    height: 800,
    minWidth: 1024,
    minHeight: 640,
    show: false, // 就绪后再显示，避免白屏 / Show after ready to avoid white flash
    title: 'game2video',
    webPreferences: {
      preload: join(__dirname, 'preload.js'),
      contextIsolation: true, // 安全：上下文隔离 / Security: context isolation
      nodeIntegration: false, // 安全：禁用 Node 集成 / Security: disable Node integration
      sandbox: true,
    },
  })

  // 窗口就绪后显示 / Show window when ready
  mainWindow.once('ready-to-show', () => {
    mainWindow?.show()
  })

  // 拦截外部链接，用系统浏览器打开 / Intercept external links, open in system browser
  mainWindow.webContents.setWindowOpenHandler(({ url }) => {
    shell.openExternal(url)
    return { action: 'deny' }
  })

  // 开发模式加载 Vite dev server，打包后加载本地文件 / Dev: Vite server; Packaged: local file
  const isDev = !app.isPackaged
  if (isDev) {
    mainWindow.loadURL('http://localhost:5173')
    // 开发模式自动打开 DevTools / Auto open DevTools in dev
    mainWindow.webContents.openDevTools()
  } else {
    mainWindow.loadFile(join(__dirname, '..', 'out', 'index.html'))
  }

  mainWindow.on('closed', () => {
    mainWindow = null
  })
}

/**
 * 应用就绪 / App ready
 *
 * 中文：检测语言 → 启动 Python 引擎 → 注册 IPC → 创建窗口。
 *      引擎启动失败时弹窗提示并退出。
 * English: Detect locale → start Python engine → register IPC → create window.
 *          Shows dialog and quits if engine fails to start.
 */
app.whenReady().then(async () => {
  // 1. 检测系统语言 / Detect system locale
  detectAndSetLocale()

  // 2. 注册 IPC 处理器 / Register IPC handlers
  registerIpcHandlers()

  // 3. 启动 Python 引擎 / Start Python engine
  pythonManager = new PythonManager()

  // 监听崩溃事件，通知所有窗口 / Listen crash, notify all windows
  pythonManager.on('crash', (info) => {
    console.error('[Main] Python 引擎崩溃 / Engine crashed:', info)
    // 通知所有渲染进程 / Notify all renderer processes
    BrowserWindow.getAllWindows().forEach((win) => {
      win.webContents.send('python:crash', info)
    })
    // 弹窗提示 / Show error dialog
    dialog.showErrorBox(
      '引擎崩溃 / Engine Crashed',
      '核心引擎意外退出，请重启应用。\nThe core engine crashed unexpectedly. Please restart the app.',
    )
  })

  try {
    await pythonManager.start()
    console.log('[Main] Python 引擎已就绪 / Python engine ready')
  } catch (err) {
    console.error('[Main] Python 引擎启动失败 / Engine start failed:', err)
    dialog.showErrorBox(
      '引擎启动失败 / Engine Start Failed',
      `无法启动核心引擎，请检查 Python 环境配置。\nFailed to start core engine. Check Python env.\n\n${err}`,
    )
    app.quit()
    return
  }

  // 4. 创建主窗口 / Create main window
  createWindow()

  // macOS 激活时重新创建窗口 / Recreate window on macOS activate
  app.on('activate', () => {
    if (BrowserWindow.getAllWindows().length === 0) {
      createWindow()
    }
  })
})

/**
 * 所有窗口关闭 / All windows closed
 *
 * 中文：非 macOS 退出应用并停止引擎；macOS 保持后台。
 * English: Non-macOS quits app and stops engine; macOS keeps alive.
 */
app.on('window-all-closed', () => {
  // 停止 Python 引擎 / Stop Python engine
  if (pythonManager) {
    pythonManager.stop()
    pythonManager = null
  }

  if (process.platform !== 'darwin') {
    app.quit()
  }
})

/**
 * 应用退出前 / Before app quit
 *
 * 中文：确保 Python 子进程被正确终止。
 * English: Ensure Python child process is properly terminated.
 */
app.on('before-quit', () => {
  if (pythonManager) {
    pythonManager.stop()
    pythonManager = null
  }
})
