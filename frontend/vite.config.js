/**
 * vite.config.ts - Vite 构建配置 / Vite Build Configuration
 *
 * 中文：配置 Vite 开发服务器与构建选项。
 *      Electron 渲染进程通过 Vite 加载，base 设为相对路径以兼容 file:// 协议。
 * English: Configures Vite dev server and build options.
 *          Electron renderer loads via Vite; base set to relative for file:// protocol.
 */
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import { resolve } from 'path';
export default defineConfig({
    plugins: [react()],
    base: './', // 相对路径，兼容 Electron file:// 协议 / Relative path for Electron file://
    resolve: {
        alias: {
            '@': resolve(__dirname, 'src'),
        },
    },
    server: {
        port: 5173,
        strictPort: true, // 固定端口，供 Electron 等待 / Fixed port for Electron wait-on
    },
    build: {
        outDir: 'out', // 构建产物目录 / Build output dir
        emptyOutDir: true,
        rollupOptions: {
            output: {
                manualChunks: {
                    // 拆分大依赖以优化加载 / Split large deps for better loading
                    react: ['react', 'react-dom', 'react-router-dom'],
                    antd: ['antd', '@ant-design/icons'],
                },
            },
        },
    },
});
