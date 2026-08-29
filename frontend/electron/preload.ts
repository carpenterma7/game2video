/**
 * preload.ts - Electron 预加载脚本 / Electron Preload Script
 *
 * 中文：通过 contextBridge 向渲染进程暴露安全的 API。
 *      contextIsolation:true 时，渲染进程无法直接访问 Node API，
 *      只能通过 window.api 调用此处暴露的方法。
 * English: Exposes a safe API to the renderer via contextBridge.
 *          With contextIsolation:true, renderer cannot access Node API directly,
 *          only methods exposed here via window.api.
 */

import { contextBridge, ipcRenderer, OpenDialogOptions } from 'electron'

/**
 * 暴露给渲染进程的 API 类型 / API type exposed to renderer
 *
 * 中文：定义 window.api 的接口契约，供前端类型检查使用。
 * English: Defines the window.api interface contract for frontend type checking.
 */
export interface ExposedAPI {
  /** 打开外部 URL（用系统默认浏览器）/ Open external URL in default browser */
  openExternal: (url: string) => Promise<void>
  /** 打开文件选择对话框 / Open file picker dialog */
  openFileDialog: (filters?: Array<{ name: string; extensions: string[] }>) => Promise<string | null>
  /** 打开多文件选择对话框 / Open multi-file picker dialog */
  openFileDialogMulti: (
    filters?: Array<{ name: string; extensions: string[] }>,
  ) => Promise<string[] | null>
  /** 打开文件夹选择对话框 / Open directory picker dialog */
  openDirectoryDialog: () => Promise<string | null>
  /** 打开保存文件对话框 / Open save file dialog */
  saveFileDialog: (defaultName?: string) => Promise<string | null>
  /** 在文件管理器中显示文件 / Show file in file manager */
  showItemInFolder: (path: string) => void
  /** 监听 Python 引擎崩溃事件 / Listen for Python engine crash */
  onPythonCrash: (callback: (info: unknown) => void) => void
  /** 获取应用语言 / Get app locale */
  getAppLocale: () => Promise<string>
  /** 获取应用版本 / Get app version */
  getVersion: () => Promise<string>
}

// 通过 contextBridge 暴露安全 API / Expose safe API via contextBridge
contextBridge.exposeInMainWorld('api', {
  /**
   * 打开外部 URL / Open external URL
   * 中文：委托主进程用系统默认浏览器打开。
   * English: Delegates to main process to open in default browser.
   */
  openExternal: (url: string): Promise<void> => {
    return ipcRenderer.invoke('shell:openExternal', url)
  },

  /**
   * 打开文件选择对话框 / Open file picker dialog
   * 中文：弹窗选择文件，返回选中文件路径或 null。
   * English: Shows file picker, returns selected path or null.
   */
  openFileDialog: (
    filters?: Array<{ name: string; extensions: string[] }>,
  ): Promise<string | null> => {
    const options: OpenDialogOptions = {
      properties: ['openFile'],
      filters: filters || [],
    }
    return ipcRenderer.invoke('dialog:openFile', options)
  },

  /**
   * 多文件选择对话框 / Multi-file picker dialog
   * 中文：弹窗选择多个文件，返回选中路径数组或 null。
   * English: Shows multi-file picker, returns selected paths or null.
   */
  openFileDialogMulti: (
    filters?: Array<{ name: string; extensions: string[] }>,
  ): Promise<string[] | null> => {
    const options: OpenDialogOptions = {
      properties: ['openFile', 'multiSelections'],
      filters: filters || [],
    }
    return ipcRenderer.invoke('dialog:openFileMulti', options)
  },

  /**
   * 文件夹选择对话框 / Directory picker dialog
   * 中文：弹窗选择一个文件夹，返回路径或 null。
   * English: Shows directory picker, returns selected path or null.
   */
  openDirectoryDialog: (): Promise<string | null> => {
    const options: OpenDialogOptions = {
      properties: ['openDirectory'],
    }
    return ipcRenderer.invoke('dialog:openDirectory', options)
  },

  /**
   * 打开保存文件对话框 / Open save file dialog
   * 中文：弹窗选择保存位置，返回目标路径或 null。
   * English: Shows save dialog, returns target path or null.
   */
  saveFileDialog: (defaultName?: string): Promise<string | null> => {
    return ipcRenderer.invoke('dialog:saveFile', defaultName)
  },

  /**
   * 在文件管理器中显示 / Show in file manager
   * 中文：在系统文件管理器中高亮显示指定文件。
   * English: Highlights the file in system file manager.
   */
  showItemInFolder: (path: string): void => {
    ipcRenderer.send('shell:showItemInFolder', path)
  },

  /**
   * 监听 Python 崩溃 / Listen for Python crash
   * 中文：注册回调，引擎崩溃时触发。
   * English: Registers callback fired on engine crash.
   */
  onPythonCrash: (callback: (info: unknown) => void): void => {
    ipcRenderer.on('python:crash', (_event, info) => callback(info))
  },

  /**
   * 获取应用语言 / Get app locale
   * 中文：返回系统语言（zh-CN 或 en-US）。
   * English: Returns system locale (zh-CN or en-US).
   */
  getAppLocale: (): Promise<string> => {
    return ipcRenderer.invoke('app:getLocale')
  },

  /**
   * 获取应用版本 / Get app version
   * 中文：返回 package.json 中的版本号。
   * English: Returns version from package.json.
   */
  getVersion: (): Promise<string> => {
    return ipcRenderer.invoke('app:getVersion')
  },
})
