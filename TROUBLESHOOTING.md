# 故障排除 / Troubleshooting

> 常见问题与解决方案。先运行 `g2v doctor` 查看环境状态，再按类别查找。
>
> Common issues and solutions. Run `g2v doctor` first to inspect your environment, then browse by category.

## 目录 / Table of Contents

- [安装问题 / Installation](#安装问题--installation)
- [LLM 问题 / LLM](#llm-问题--llm)
- [Godot 渲染问题 / Godot Rendering](#godot-渲染问题--godot-rendering)
- [Ex_IDE 模式问题 / Ex_IDE Mode](#ex_ide-模式问题--ex_ide-mode)
- [素材问题 / Assets](#素材问题--assets)
- [前端问题 / Frontend](#前端问题--frontend)

---

## 安装问题 / Installation

### Python 版本不满足 / Python version not satisfied

- **现象 / Symptom**: `pip install` 报 `requires-python '>=3.11'` 错误。
- **原因 / Cause**: 当前默认 Python 低于 3.11。
- **解决 / Fix**:

  ```bash
  python3.11 -m venv .venv          # 或 python3.12 / python3.13
  source .venv/bin/activate
  pip install -e ".[dev]"
  ```

### `g2v` 命令未找到 / `g2v` command not found

- **原因 / Cause**: 未激活虚拟环境，或未以开发模式安装。
- **解决 / Fix**:

  ```bash
  source .venv/bin/activate
  pip install -e ".[dev]"
  which g2v                          # 应指向 .venv/bin/g2v
  ```

### Godot / FFmpeg 下载失败 / Godot / FFmpeg download failed

- **现象 / Symptom**: `python scripts/download_runtimes.py` 超时或 404。
- **原因 / Cause**: 网络受限、GitHub Releases 访问慢、镜像未配置。
- **解决 / Fix**:

  ```bash
  # 1. 重试，并打开详细日志 / Retry with verbose log
  python scripts/download_runtimes.py --verbose

  # 2. 配置 GitHub 镜像（如 ghproxy）/ Configure a GitHub mirror
  #    然后通过环境变量覆盖下载基址（见 download_runtimes.py 头部说明）

  # 3. 手动下载并放到 runtimes/ 目录 / Manual download into runtimes/
  ```

  如果使用系统已安装的 Godot，可在 `config.json` 中指向其绝对路径。
  If Godot is installed system-wide, set its absolute path in `config.json`.

### macOS Gatekeeper 阻止 Godot 运行 / macOS Gatekeeper blocks Godot

- **现象 / Symptom**: "无法打开，因为无法验证开发者" / "cannot be opened because it cannot be checked for malicious software"。
- **原因 / Cause**: 下载的 Godot 未签名。
- **解决 / Fix**:

  ```bash
  xattr -dr com.apple.quarantine /path/to/Godot.app
  ```

  或在「系统设置 → 隐私与安全性」中允许打开 / Or allow it in *System Settings → Privacy & Security*.

### FFmpeg 权限不足 / FFmpeg permission denied

- **现象 / Symptom**: 视频后处理阶段 `PermissionError` 或 `command not found`。
- **解决 / Fix**:

  ```bash
  chmod +x $(which ffmpeg)            # 系统安装
  # 或 / or
  chmod +x runtimes/ffmpeg            # 项目内下载的 FFmpeg
  ```

---

## LLM 问题 / LLM

### API Key 无效 / Invalid API Key

- **现象 / Symptom**: `401 Unauthorized` 或 `AuthenticationError`。
- **原因 / Cause**: `config.json` 或环境变量中的 Key 错误 / 过期。
- **解决 / Fix**:

  ```bash
  # 重新设置 / Reconfigure
  g2v config set llm.api_key "sk-xxxx"

  # 或通过环境变量 / Or via env
  export OPENAI_API_KEY="sk-xxxx"
  export ANTHROPIC_API_KEY="sk-ant-xxxx"
  ```

### 网络超时 / Network timeout

- **现象 / Symptom**: `httpx.ConnectTimeout` / `ReadTimeout`。
- **原因 / Cause**: LLM 服务网络抖动或本地代理未生效。
- **解决 / Fix**:

  ```bash
  # 配置代理 / Configure proxy
  export HTTPS_PROXY=http://127.0.0.1:7890
  export HTTP_PROXY=http://127.0.0.1:7890

  # 或在 config.json 调大超时 / Or raise timeout in config.json
  ```

### LLM 输出为空 / Empty LLM response

- **现象 / Symptom**: `generate` 返回但 GDScript 为空字符串。
- **可能原因 / Causes**:
  1. 模型未正确选择 / wrong model id；
  2. 提示词触发安全策略被截断 / safety filter truncated；
  3. 响应被 reasoning 包裹未解析 / response wrapped in reasoning tags not parsed。
- **解决 / Fix**:
  - 切换到更稳健的模型（如 GLM / DeepSeek / Claude）。
  - 查看 `core_engine/prompts/system.md` 确认输出契约。
  - 在 `config.json` 打开调试日志查看原始响应。

### 成本异常 / Cost anomaly

- **现象 / Symptom**: 单次生成成本远高于预期。
- **原因 / Cause**: 选择了高价位模型或上下文过长。
- **解决 / Fix**: 查看 `g2v` 输出的成本明细，确认 token 用量与定价；必要时在 `services/llm/pricing.py` 校正价格表。

---

## Godot 渲染问题 / Godot Rendering

### exit code 137 / OOM

- **现象 / Symptom**: Godot 进程被系统杀死，退出码 137。
- **原因 / Cause**: 内存不足（OOM Killer）。
- **解决 / Fix**:
  - 降低渲染分辨率（`config.json` 中的 `render.resolution`）。
  - 关闭其他占内存进程。
  - 在容器中调高内存限制 / Raise container memory limit.

### Movie Writer 崩溃 / Movie Writer crash

- **现象 / Symptom**: `MovieWriter` 相关错误，输出 `.mp4` 损坏或缺失。
- **原因 / Cause**:
  1. Godot 版本低于 4.4 / older Godot；
  2. 输出路径无写权限；
  3. 磁盘空间不足。
- **解决 / Fix**:

  ```bash
  g2v doctor                           # 确认 Godot 版本 ≥ 4.4
  df -h ./outputs                      # 检查磁盘空间
  chmod -R u+w ./outputs               # 修复权限
  ```

### 场景找不到 / Scene not found

- **现象 / Symptom**: `Scene 'main.tscn' not found` / 加载失败。
- **原因 / Cause**: LLM 生成的代码未注册到默认场景，或路径大小写不一致。
- **解决 / Fix**:
  - 查看自动修复日志（`repair_loop` 默认最多 3 轮）。
  - 在生成的 Godot 项目目录中确认 `project.godot` 的 `run/main_scene`。
  - 大小写敏感：macOS/Linux 上 `Main.tscn` 与 `main.tscn` 不同。

### 渲染卡住不动 / Render hangs

- **原因 / Cause**: 死循环 GDScript 或未触发 `get_tree().quit()`。
- **解决 / Fix**:
  - 确认 `godot_runner.py` 设置的硬性超时（默认值见 `config.json`）。
  - 必要时调小 `render.timeout_seconds`。

---

## Ex_IDE 模式问题 / Ex_IDE Mode

### 成片拷贝报权限错误 / Permission denied when archiving the video

- **现象 / Symptom**: `g2v ex-ide run` 渲染成功，但拷贝到 `Ex_IDE/videos/` 时报 `[Errno 13] Permission denied`。
- **原因 / Cause**: 目标目录已存在同名旧视频且被占用/权限不符。
- **解决 / Fix**:

  ```bash
  rm -f "Ex_IDE/videos/<故事名>.mp4"
  # 再从构建产物手动归档 / Then archive from the build output manually
  cp "Ex_IDE/build/outputs/<render-id>/video.mp4" "Ex_IDE/videos/<故事名>.mp4"
  ```

### GDScript 脚本错误没有出现在流水线日志 / SCRIPT ERROR missing from pipeline logs

- **现象 / Symptom**: 视频时长异常、画面停在第一帧，但 `g2v ex-ide run` 无报错。
- **原因 / Cause**: 流水线日志默认不透传 Godot 的 stderr。
- **解决 / Fix**: 用 headless 模式直接跑 Godot 项目定位错误 / Run the project headless to surface the errors:

  ```bash
  HOME=/tmp/g2vhome runtimes/godot/Godot.app/Contents/MacOS/Godot \
    --headless --path "Ex_IDE/projects/<故事名>" --quit-after 100 > /tmp/godot.log 2>&1
  grep -c "SCRIPT ERROR" /tmp/godot.log
  ```

### 画面闪烁 / Flickering picture

- **现象 / Symptom**: 地面/角色表面颜色随帧闪烁。
- **原因 / Cause**: 球体拼接角色在离屏渲染下的自阴影闪烁（太阳光 `shadow_enabled=true`）。
- **解决 / Fix**: 在 `main.gd` 场景构建后关闭所有动态阴影（`_stable_lighting`，见 `docs/EX_IDE_GUIDE.md`）/ Disable all dynamic shadows after building the scene.

### 人物被截断 / 肢体出画 / Characters cut off

- **现象 / Symptom**: 人物只显示下半身、头部或兵器出画。
- **原因 / Cause**: 机位过近（fov=38 长焦下尤其明显）。
- **解决 / Fix**: 站立人物 3.6–4 m、骑马人物 4.5–5.2 m、兵器架 4.6 m 起步；详细相机距离法则见 `docs/EX_IDE_GUIDE.md` 制作规则清单 / Follow the camera-distance rules in the guide.

### 打斗动作一闪而过 / Fight swings vanish instantly

- **原因 / Cause**: 每帧重复调用 `play_action("attack")`，动画计时被不断重置。
- **解决 / Fix**: 回合制慢攻——`action != "attack"` 守卫 + 时间窗单次触发，速度 0.45–0.6 / Trigger once per round with a guard; speed 0.45–0.6.

---

## 素材问题 / Assets

### `manifest.json` 与实际文件不同步 / Manifest out of sync

- **现象 / Symptom**: 报告 `Missing asset: ...` 或文件存在却下载不到。
- **原因 / Cause**: 手动增删了 `assets/` 下文件但未更新清单。
- **解决 / Fix**:

  ```bash
  # 重新扫描并刷新清单 / Re-scan and refresh manifest
  python scripts/download_assets.py --refresh-manifest
  ```

### Quaternius / Google Drive 受限 / Quaternius / Google Drive blocked

- **现象 / Symptom**: 下载 Quaternius 素材时 HTTP 403 / 配额超限。
- **原因 / Cause**: Google Drive 对未登录用户有日配额；网络策略可能拦截 `drive.google.com`。
- **解决 / Fix**:
  - 在浏览器登录 Google 账户后下载，放到 `assets/custom/` 下。
  - 改用 `assets/asset_sources.json` 中的镜像 / CDN。
  - 切换到其他 CC0 来源（Kenney / Poly Haven / AmbientCG）。

### 模型格式不支持 / Unsupported model format

- **现象 / Symptom**: Godot 报 `Cannot import .fbx` 或贴图丢失。
- **解决 / Fix**: 使用 Godot 4.4 原生支持的 `.glb` / `.gltf`；如需 `.fbx`，先用 Blender 转换。

---

## 前端问题 / Frontend

### 前端能打开但数据为空 / UI loads but no data

- **原因 / Cause**: Python 后端未启动，或前端指向错误端口。
- **解决 / Fix**:

  ```bash
  # 启动后端 / Start backend
  g2v serve                            # 默认 http://localhost:8000

  # 启动前端 / Start frontend
  npm run dev --prefix frontend
  ```

### CORS 错误 / CORS error

- **现象 / Symptom**: 浏览器控制台 `blocked by CORS policy`。
- **原因 / Cause**: 前端开发端口与后端 CORS 配置不匹配。
- **解决 / Fix**: 检查 `core_engine/server.py` 的 CORS 中间件 `allow_origins` 是否包含 `http://localhost:5173`（Vite 默认）等开发来源。

### 端口被占用 / Port already in use

- **现象 / Symptom**: `Address already in use` / `EADDRINUSE`。
- **解决 / Fix**:

  ```bash
  # 后端 / Backend
  g2v serve --port 8010

  # 前端 / Frontend
  npm run dev --prefix frontend -- --port 5174

  # 查找占用进程 / Find the process
  lsof -i :8000
  ```

### Electron 桌面应用启动失败 / Electron app fails to start

- **原因 / Cause**: 打包的 Python 后端缺失、签名问题（macOS）、或 `python-manager.ts` 找不到解释器。
- **解决 / Fix**:

  ```bash
  g2v doctor                           # 自检
  # 重新构建 / Rebuild
  python scripts/build.py
  ```

### 类型检查失败 / Type check fails

- **现象 / Symptom**: `npm run typecheck` 报错。
- **解决 / Fix**:

  ```bash
  npm run lint --prefix frontend -- --fix
  npm run typecheck --prefix frontend
  ```

---

## 仍然无法解决？ / Still Stuck?

1. 运行 `g2v doctor` 并保存输出 / Run `g2v doctor` and save the output.
2. 在 [GitHub Issues](https://github.com/carpenterma7/game2video/issues) 搜索 / 搜索关键字。
3. 提交新 Issue，附上：操作系统、Python/Node/Godot 版本、`g2v doctor` 输出、最小复现步骤。
   Open a new issue with: OS, Python/Node/Godot versions, `g2v doctor` output, minimal repro steps.
