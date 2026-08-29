/**
 * global.d.ts - 全局类型声明 / Global Type Declarations
 *
 * 中文：声明 window.api 类型（由 preload.ts 暴露）及其他全局类型。
 * English: Declares window.api type (exposed by preload.ts) and other global types.
 */

/** Electron preload 暴露的 API（定义见 electron/preload.ts）/ API exposed by preload */
interface ExposedAPI {
  openExternal: (url: string) => Promise<void>
  openFileDialog: (
    filters?: Array<{ name: string; extensions: string[] }>,
  ) => Promise<string | null>
  /** 多文件选择对话框 / Multi-file picker dialog */
  openFileDialogMulti: (
    filters?: Array<{ name: string; extensions: string[] }>,
  ) => Promise<string[] | null>
  /** 文件夹选择对话框 / Directory picker dialog */
  openDirectoryDialog: () => Promise<string | null>
  saveFileDialog: (defaultName?: string) => Promise<string | null>
  showItemInFolder: (path: string) => void
  onPythonCrash: (callback: (info: unknown) => void) => void
  getAppLocale: () => Promise<string>
  getVersion: () => Promise<string>
}

/** window 全局扩展 / window global extension */
interface Window {
  api: ExposedAPI
}
