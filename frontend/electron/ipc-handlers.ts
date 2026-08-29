/**
 * ipc-handlers.ts - IPC 通道处理器 / IPC Channel Handlers
 *
 * 中文：注册主进程的 IPC invoke/send 处理器，处理渲染进程请求。
 *      包括：对话框（打开/保存文件）、Shell（外部链接/文件管理器）、应用信息。
 * English: Registers IPC invoke/send handlers in main process for renderer requests.
 *          Includes: dialogs (open/save file), shell (external links/file manager), app info.
 */

import { ipcMain, dialog, shell, app, BrowserWindow, OpenDialogOptions } from 'electron'

/**
 * 注册所有 IPC 处理器 / Register all IPC handlers
 *
 * 中文：集中注册 IPC 通道，避免散落在各处。
 * English: Centralized IPC channel registration to avoid scattering.
 */
export function registerIpcHandlers(): void {
  // ===== 对话框 / Dialogs =====

  /**
   * 打开文件对话框 / Open file dialog
   * 中文：返回选中文件路径，取消则返回 null。
   * English: Returns selected file path, null if cancelled.
   */
  ipcMain.handle('dialog:openFile', async (_event, options: OpenDialogOptions) => {
    const win = BrowserWindow.getFocusedWindow()
    const result = win
      ? await dialog.showOpenDialog(win, options)
      : await dialog.showOpenDialog(options)
    if (result.canceled || result.filePaths.length === 0) return null
    return result.filePaths[0]
  })

  /**
   * 保存文件对话框 / Save file dialog
   * 中文：返回目标保存路径，取消则返回 null。
   * English: Returns target save path, null if cancelled.
   */
  ipcMain.handle('dialog:saveFile', async (_event, defaultName?: string) => {
    const win = BrowserWindow.getFocusedWindow()
    const options = {
      defaultPath: defaultName,
    }
    const result = win
      ? await dialog.showSaveDialog(win, options)
      : await dialog.showSaveDialog(options)
    if (result.canceled) return null
    return result.filePath
  })

  /**
   * 多文件选择对话框 / Multi-file picker dialog
   * 中文：允许选择多个文件，返回路径数组，取消则返回 null。
   * English: Allows selecting multiple files, returns path array, null if cancelled.
   */
  ipcMain.handle('dialog:openFileMulti', async (_event, options: OpenDialogOptions) => {
    const win = BrowserWindow.getFocusedWindow()
    const result = win
      ? await dialog.showOpenDialog(win, options)
      : await dialog.showOpenDialog(options)
    if (result.canceled || result.filePaths.length === 0) return null
    return result.filePaths
  })

  /**
   * 文件夹选择对话框 / Directory picker dialog
   * 中文：选择一个文件夹，返回路径，取消则返回 null。
   * English: Selects a directory, returns path, null if cancelled.
   */
  ipcMain.handle('dialog:openDirectory', async () => {
    const win = BrowserWindow.getFocusedWindow()
    const options: OpenDialogOptions = { properties: ['openDirectory'] }
    const result = win
      ? await dialog.showOpenDialog(win, options)
      : await dialog.showOpenDialog(options)
    if (result.canceled || result.filePaths.length === 0) return null
    return result.filePaths[0]
  })

  // ===== Shell =====

  /**
   * 打开外部 URL / Open external URL
   * 中文：用系统默认浏览器打开链接。
   * English: Opens link in default system browser.
   */
  ipcMain.handle('shell:openExternal', async (_event, url: string) => {
    await shell.openExternal(url)
  })

  /**
   * 在文件管理器中显示 / Show in file manager
   * 中文：在系统文件管理器中高亮显示文件。
   * English: Highlights file in system file manager.
   */
  ipcMain.on('shell:showItemInFolder', (_event, path: string) => {
    shell.showItemInFolder(path)
  })

  // ===== 应用信息 / App Info =====

  /**
   * 获取应用语言 / Get app locale
   * 中文：返回系统语言，zh 开头返回 zh-CN，否则 en-US。
   * English: Returns system locale; zh prefix → zh-CN, else en-US.
   */
  ipcMain.handle('app:getLocale', () => {
    const locale = app.getLocale()
    return locale.startsWith('zh') ? 'zh-CN' : 'en-US'
  })

  /**
   * 获取应用版本 / Get app version
   * 中文：返回 package.json 中定义的版本号。
   * English: Returns version defined in package.json.
   */
  ipcMain.handle('app:getVersion', () => {
    return app.getVersion()
  })
}
