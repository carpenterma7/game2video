# 打包与分发 / Packaging & Distribution

> game2video 桌面应用打包配置与流程说明 / Desktop app packaging config & workflow
>
> 中文：本文档说明如何将 game2video 打包成跨平台桌面安装包（macOS dmg / Windows nsis / Linux AppImage）。
> English: Documents how to package game2video into cross-platform desktop installers.
>
> 中文：本流程面向**桌面 UI** 使用方式。`g2v` CLI 与 Ex_IDE 手写模式不依赖桌面安装包——
>      可从源码运行（`pip install -e .`），或使用 `scripts/build_portable.sh` 构建的便携整合包。
> English: This pipeline targets the **desktop UI** workflow. The `g2v` CLI and the Ex_IDE
>          hand-written mode do not require the desktop package — run from source
>          (`pip install -e .`) or use the portable bundle built by `scripts/build_portable.sh`.

---

## 1. 目录结构 / Directory Structure

```
build/
├── pyinstaller.spec          # Python 引擎打包配置 / Python engine spec
├── electron-builder.yml      # Electron 打包配置（完整版）/ Electron builder config (full)
├── electron-builder.lite.yml # Electron 轻量版打包配置 / Electron lite builder config
├── lite-build.marker         # 轻量版标记（python-manager.ts 检测）/ Lite-build marker
├── build.py                  # 交互式构建入口（完整版/轻量版菜单）/ Interactive build entry
├── entitlements.mac.plist    # macOS 签名权限 / macOS entitlements
├── README.md                 # 本文档 / This doc
├── python-dist/              # PyInstaller 产出（自动生成）/ PyInstaller output
└── pyinstaller-work/         # PyInstaller 中间文件（自动生成）/ PyInstaller work dir

runtimes/                     # 运行时二进制（由 download_runtimes.py 下载，gitignored）
├── godot/godot               # Godot 4.4.1（macOS/Linux；Windows 为 godot.exe）
└── ffmpeg/{ffmpeg,ffprobe}   # FFmpeg + ffprobe
```

---

## 2. 前置准备 / Prerequisites

### 2.1 开发环境 / Dev Environment

| 工具 / Tool | 版本 / Version | 用途 / Purpose |
|---|---|---|
| Python | ≥ 3.11 | 核心引擎 / Core engine |
| Node.js | ≥ 20 | 前端构建 / Frontend build |
| PyInstaller | ≥ 6.0 | Python 打包 / Python packaging |
| electron-builder | ≥ 24 | Electron 打包 / Electron packaging |

### 2.2 准备运行时 / Prepare Runtimes

```bash
# 中文：自动下载 Godot 4.4.1 与 FFmpeg 到 runtimes/（针对当前平台）
# English: Auto-download Godot 4.4.1 and FFmpeg into runtimes/ (for current platform)
python scripts/download_runtimes.py            # 下载缺失的运行时
python scripts/download_runtimes.py --force    # 强制重新下载
# 或通过构建脚本引导 / Or via the build script
python scripts/build.py --prepare
```

**Godot 4.4.1**（约 80MB）：自动从 GitHub Releases 下载并解压到 `runtimes/godot/godot`。
**FFmpeg**（约 80MB）：macOS 从 evermeet.cx、Windows 从 gyan.dev、Linux 从 johnvansickle.com 自动下载到 `runtimes/ffmpeg/`。

> 中文：运行时是平台特定的，`runtimes/` 只持有当前平台的二进制。
>      交叉构建（如 Mac 上打 Windows 包）需在目标平台运行下载脚本。
> English: Runtimes are platform-specific; `runtimes/` holds only the current
>          platform's binaries. Cross-builds require running the downloader on
>          the target platform.

---

## 3. 打包流程 / Build Pipeline

### 3.1 一键完整构建 / Full Build

```bash
# 中文：完整构建 macOS 安装包 / Full build for macOS
python scripts/build.py --all mac

# Windows / Linux
python scripts/build.py --all win
python scripts/build.py --all linux
```

完整流程 / Full pipeline:
1. **Python 引擎打包** / Python engine: PyInstaller → `build/python-dist/game2video-engine`
2. **前端构建** / Frontend: Vite → `frontend/out/`
3. **Electron 打包** / Electron: electron-builder → `dist/game2video-0.1.0-mac.dmg`

### 3.2 分步构建 / Step-by-step

```bash
# 仅打包 Python 引擎 / Python only
python scripts/build.py --python

# 仅构建前端 / Frontend only
python scripts/build.py --frontend

# 仅打包 Electron（需先完成上两步）/ Electron only
python scripts/build.py --electron mac
```

### 3.3 构建变体 / Build Variants

```bash
# 轻量版：不含 Godot/FFmpeg 运行时、资产与模板，安装后经资源管理页面自行下载（约 210MB）
# Lite: no runtimes/assets/templates; downloaded post-install via the Resources page (~210MB)
cd frontend && npm run build:mac:lite    # 或 / or: build:win:lite / build:linux:lite

# 便携整合包：不含 Electron，纯 Python + 运行时，解压即用（约 600MB-1GB）
# Portable bundle: no Electron, pure Python + runtimes, extract & run (~600MB-1GB)
bash scripts/build_portable.sh
```

---

## 4. 体积估算 / Size Estimate

| 组件 / Component | 体积 / Size |
|---|---|
| Electron runtime | ~150MB |
| Python 引擎 / Python engine | ~60MB |
| Godot 运行时 / Godot runtime | ~80MB |
| FFmpeg | ~80MB |
| 代码素材 / Code assets（`assets/code_assets/`，纯 GDScript/JSON） | ~5MB |
| 模板 / Templates | ~2MB |
| **合计 / Total** | **~380MB** |

> 中文：视觉素材已全部代码化（纯 GDScript/JSON，约 5MB），不再打包二进制素材库；
>      如需更小体积可使用轻量版（约 210MB，运行时安装后下载，见 3.3）。
> English: Visual assets are fully code-based (pure GDScript/JSON, ~5MB) — no binary asset
>          library is bundled. Use the lite build (~210MB, runtimes fetched post-install, see 3.3)
>          for a smaller package.

---

## 5. 代码签名（可选）/ Code Signing (Optional)

### macOS

```bash
# 中文：需 Apple Developer 证书 / Requires Apple Developer certificate
export CSC_LINK="DeveloperIDApplication.p12"
export CSC_KEY_PASSWORD="your-password"
python scripts/build.py --all mac
```

权限配置见 `entitlements.mac.plist`，包含：
- JIT 执行（Electron 需要）/ JIT execution (Electron)
- 未签名库加载（Python .so）/ Unsigned lib loading (Python .so)
- 网络客户端/服务端（LLM API + Python sidecar）/ Network client/server
- 用户文件读写 / User file read-write

### Windows

```bash
# 中文：需代码签名证书 / Requires code signing certificate
export CSC_LINK="cert.pfx"
export CSC_KEY_PASSWORD="your-password"
python scripts/build.py --all win
```

---

## 6. 发布 / Publishing

`electron-builder.yml` 配置了 GitHub Releases 自动发布：

```bash
# 中文：需 GH_TOKEN 环境变量；发布目标由 electron-builder.yml 的 publish 段决定
# English: Requires GH_TOKEN; the release target is defined by the publish section
#          in electron-builder.yml
export GH_TOKEN="ghp_xxxxxxxxxxxx"
cd frontend && npm run build:mac
```

---

## 7. 故障排查 / Troubleshooting

| 问题 / Issue | 原因 / Cause | 解决 / Solution |
|---|---|---|
| PyInstaller 缺少模块 / Missing module | 动态导入未检测 / Dynamic import not detected | 在 `pyinstaller.spec` 的 `hiddenimports` 添加 |
| Godot 子进程找不到 / Godot not found | 运行时未下载 / Runtimes not downloaded | 运行 `python scripts/download_runtimes.py` 检查 `runtimes/godot/` |
| macOS 无法打开 / macOS won't open | 未签名 / Unsigned | `xattr -cr /Applications/game2video.app` 临时绕过 |
| 体积过大 / Size too large | 运行时体积偏大 / Large runtimes | 改用轻量版构建（见 3.3）/ Use the lite build (see 3.3) |
| PyInstaller 打包后 SQLite 失败 | aiosqlite 路径问题 | 已在 `hiddenimports` 声明 `aiosqlite` |
