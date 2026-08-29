/**
 * vite.config.ts - Vite 构建配置 / Vite Build Configuration
 *
 * 中文：配置 Vite 开发服务器与构建选项。
 *      Electron 渲染进程通过 Vite 加载，base 设为相对路径以兼容 file:// 协议。
 * English: Configures Vite dev server and build options.
 *          Electron renderer loads via Vite; base set to relative for file:// protocol.
 */
declare const _default: import("vite").UserConfig;
export default _default;
