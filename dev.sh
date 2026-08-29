#!/usr/bin/env bash
# ============================================================================
# dev.sh - game2video 交互式管理脚本 / Interactive Management Script
# ============================================================================
# 中文：以交互式数字菜单驱动，集中管理 game2video 所有模块的开发调试与发布命令，
#      覆盖开发环境与生产环境。直接运行 ./dev.sh 即可进入菜单，输入序号执行功能。
# English: Driven by an interactive numbered menu. Centralizes all dev/debug/release
#          commands for every module, covering both dev and prod environments.
#          Just run ./dev.sh to enter the menu, type a number to run a feature.
#
# 用法 / Usage:
#   ./dev.sh                       # 进入交互式菜单（默认中文）/ Enter menu (Chinese)
#   G2V_LANG=en ./dev.sh           # 英文提示信息 / English messages
#   ./dev.sh --lang en             # 英文提示信息 / English messages
#
# 交互说明 / Interaction:
#   - 输入序号执行对应功能 / Type a number to run the matching feature
#   - 长时间运行的服务（如 dev）按 Ctrl+C 停止并返回菜单 / Ctrl+C stops long-running
#     services and returns to the menu
#   - 输入 0 退出 / Type 0 to quit
# ============================================================================

# 不启用 errexit(-e)：交互式菜单中命令失败不应退出整个脚本 /
# errexit(-e) disabled: a failing command must not kill the interactive menu.
set -uo pipefail

# 交互式菜单：忽略 SIGINT，使 Ctrl+C 仅停止当前前台服务而不退出菜单 /
# Interactive menu: ignore SIGINT so Ctrl+C only stops the current foreground service
# （前台子进程仍以默认处置接收 SIGINT 而终止）而不退出脚本 / without exiting the script.
trap '' INT

# ----------------------------------------------------------------------------
# 路径常量 / Path constants
# ----------------------------------------------------------------------------
# 项目根目录（脚本所在目录）/ Project root (dir of this script)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FRONTEND_DIR="${PROJECT_ROOT}/frontend"
VENV_DIR="${PROJECT_ROOT}/.venv"
LOG_DIR="${PROJECT_ROOT}/logs"
BUILD_DIR="${PROJECT_ROOT}/build"

# 端口常量 / Port constants
BACKEND_PORT="${G2V_BACKEND_PORT:-7878}"     # 核心引擎 / Core engine
VITE_PORT="${G2V_VITE_PORT:-5173}"           # Vite 开发服务器 / Vite dev server

mkdir -p "${LOG_DIR}"

# ----------------------------------------------------------------------------
# 语言选择 / Language selection
#   优先级 / Priority: --lang 选项 > G2V_LANG 环境变量 > 默认 zh
# ----------------------------------------------------------------------------
G2V_LANG="${G2V_LANG:-zh}"

# 预解析全局 --lang / Pre-parse global --lang (may appear before entering menu)
while [[ $# -gt 0 ]]; do
  case "$1" in
    --lang)      G2V_LANG="$2"; shift 2 ;;
    --lang=*)    G2V_LANG="${1#*=}"; shift ;;
    *)           shift ;;  # 菜单模式忽略其他参数 / Menu mode ignores other args
  esac
done

# ----------------------------------------------------------------------------
# 颜色常量 / Color constants
#   使用 ANSI-C 引用 $'...' 使变量含真实 ESC 字节，从而在 heredoc 中也能着色 /
#   Use ANSI-C quoting $'...' so vars hold real ESC bytes (colors work in heredocs too).
# ----------------------------------------------------------------------------
C_BOLD=$'\033[1m'; C_BLUE=$'\033[34m'; C_GREEN=$'\033[32m'; C_YELLOW=$'\033[33m'
C_RED=$'\033[31m'; C_CYAN=$'\033[36m'; C_DIM=$'\033[2m'; C_RESET=$'\033[0m'

# ----------------------------------------------------------------------------
# 输出函数 / Output functions
# ----------------------------------------------------------------------------
# 中文 / English 双语信息（一行内以 " / " 分隔）/ Bilingual message on one line
# 第二个参数可选：缺省时只显示一次 / 2nd arg optional, shown once if absent
msg()    { if [[ -n "${2:-}" ]]; then printf "${C_CYAN}▶ %s / %s${C_RESET}\n" "$1" "$2"; else printf "${C_CYAN}▶ %s${C_RESET}\n" "$1"; fi; }
ok()     { if [[ -n "${2:-}" ]]; then printf "${C_GREEN}✓ %s / %s${C_RESET}\n" "$1" "$2"; else printf "${C_GREEN}✓ %s${C_RESET}\n" "$1"; fi; }
warn()   { if [[ -n "${2:-}" ]]; then printf "${C_YELLOW}⚠ %s / %s${C_RESET}\n" "$1" "$2"; else printf "${C_YELLOW}⚠ %s${C_RESET}\n" "$1"; fi; }
err()    { if [[ -n "${2:-}" ]]; then printf "${C_RED}✗ %s / %s${C_RESET}\n" "$1" "$2" >&2; else printf "${C_RED}✗ %s${C_RESET}\n" "$1" >&2; fi; }
header() { if [[ -n "${2:-}" ]]; then printf "\n${C_BOLD}${C_BLUE}═══ %s / %s ═══${C_RESET}\n" "$1" "$2"; else printf "\n${C_BOLD}${C_BLUE}═══ %s ═══${C_RESET}\n" "$1"; fi; }

# 单语文本（命令回显）/ Monolingual echo (for command lines)
run() {
  printf "${C_CYAN}\$ %s${C_RESET}\n" "$*"
  "$@"
}

# 按任意键继续 / Press any key to continue
pause() {
  echo
  local p
  if [[ "${G2V_LANG}" == "en" ]]; then p="Press any key to return to menu..."; else p="按任意键返回菜单..."; fi
  read -rn1 -p "${p}" 2>/dev/null || true
  echo
}

# ----------------------------------------------------------------------------
# 工具函数 / Utility functions
# ----------------------------------------------------------------------------

# 在指定目录运行命令（子 shell 隔离 cwd）/ Run command in a dir (subshell isolates cwd)
in_dir() {
  local d="$1"; shift
  ( cd "$d" && "$@" )
}

# 解析 Python 解释器 / Resolve Python interpreter (prefer .venv)
resolve_python() {
  if [[ -x "${VENV_DIR}/bin/python" ]]; then
    echo "${VENV_DIR}/bin/python"
  else
    echo "python3"
  fi
}

# 检查命令是否存在 / Check if a command exists
have() { command -v "$1" >/dev/null 2>&1; }

# 按端口杀进程 / Kill processes listening on a given TCP port
kill_port() {
  local port="$1"
  if have lsof; then
    local pids; pids="$(lsof -ti "tcp:${port}" 2>/dev/null || true)"
    if [[ -n "${pids}" ]]; then
      printf "${C_YELLOW}  kill port %s → pids: %s${C_RESET}\n" "${port}" "${pids//$'\n'/ }"
      echo "${pids}" | xargs kill -TERM 2>/dev/null || true
      sleep 1
      # 仍未退出则强制杀 / Force kill if still alive
      local still; still="$(lsof -ti "tcp:${port}" 2>/dev/null || true)"
      [[ -n "${still}" ]] && echo "${still}" | xargs kill -KILL 2>/dev/null || true
    fi
  else
    warn "未找到 lsof，跳过端口清理" "lsof not found, skip port cleanup"
  fi
}

# 按进程名杀 / Kill by process name pattern
kill_pname() {
  local pattern="$1"
  if have pgrep; then
    local pids; pids="$(pgrep -f "${pattern}" 2>/dev/null || true)"
    if [[ -n "${pids}" ]]; then
      printf "${C_YELLOW}  kill pattern '%s' → pids: %s${C_RESET}\n" "${pattern}" "${pids//$'\n'/ }"
      echo "${pids}" | xargs kill -TERM 2>/dev/null || true
    fi
  fi
}

# ============================================================================
# 命令实现 / Command implementations
#   注意：均不使用 exec，以便命令结束后控制权返回菜单 /
#   Note: no exec, so control returns to the menu after a command exits.
# ============================================================================

# ---- 开发环境 / Development ----

cmd_dev() {
  header "全栈开发模式" "Full-stack dev mode"
  if [[ ! -d "${FRONTEND_DIR}/node_modules" ]]; then
    warn "前端依赖未安装，先执行安装" "Frontend deps missing, installing first"
    cmd_install_frontend
  fi
  msg "启动 Vite + Electron（Electron 托管 Python 引擎）" \
      "Starting Vite + Electron (Python engine managed by Electron)"
  in_dir "${FRONTEND_DIR}" npm run dev
}

cmd_dev_backend() {
  header "后端开发模式（热重载）" "Backend dev mode (reload)"
  local py; py="$(resolve_python)"
  if [[ ! -x "${VENV_DIR}/bin/python" ]]; then
    warn "未检测到 .venv，使用系统 python3（建议先安装 Python 依赖）" \
         "No .venv, using system python3 (install Python deps first)"
  fi
  msg "启动 uvicorn 热重载" "Starting uvicorn with reload"
  in_dir "${PROJECT_ROOT}" "${py}" -m uvicorn core_engine.server:app \
    --host 127.0.0.1 --port "${BACKEND_PORT}" --reload
}

cmd_dev_frontend() {
  header "前端开发模式（仅 Vite）" "Frontend dev mode (Vite only)"
  if [[ ! -d "${FRONTEND_DIR}/node_modules" ]]; then
    cmd_install_frontend
  fi
  warn "此模式不启动 Electron；请确保后端已运行" \
       "No Electron in this mode; ensure backend is running"
  in_dir "${FRONTEND_DIR}" npm run dev:vite
}

cmd_dev_cli() {
  header "CLI 调试模式" "CLI debug mode"
  local py; py="$(resolve_python)"
  msg "进入 g2v CLI（--help 查看子命令）" "Enter g2v CLI (--help for subcommands)"
  in_dir "${PROJECT_ROOT}" "${py}" -m game2video.cli.main --help
}

# ---- 生产环境 / Production ----

cmd_prod_backend() {
  header "后端生产模式（多 worker）" "Backend prod mode (multi-worker)"
  local py; py="$(resolve_python)"
  local workers="${G2V_WORKERS:-2}"
  msg "启动 uvicorn，workers=${workers}" "Starting uvicorn, workers=${workers}"
  in_dir "${PROJECT_ROOT}" "${py}" -m uvicorn core_engine.server:app \
    --host 127.0.0.1 --port "${BACKEND_PORT}" \
    --workers "${workers}" --no-access-log --log-level warning
}

cmd_prod_build() {
  header "前端生产构建" "Frontend production build"
  if [[ ! -d "${FRONTEND_DIR}/node_modules" ]]; then
    cmd_install_frontend
  fi
  in_dir "${FRONTEND_DIR}" npm run build
  ok "前端构建完成" "Frontend build complete"
}

cmd_prod_serve() {
  header "生产本地联调" "Production local integration"
  cmd_prod_build
  msg "启动后端（生产模式）" "Starting backend (prod mode)"
  cmd_prod_backend
}

# ---- 停止 / Stop ----

cmd_stop() {
  header "停止全部服务" "Stop all services"
  kill_port "${VITE_PORT}"
  kill_pname "[Ee]lectron"
  kill_pname "[Vv]ite"
  kill_port "${BACKEND_PORT}"
  kill_pname "uvicorn"
  kill_pname "core_engine.server"
  ok "已停止全部服务" "All services stopped"
}

cmd_stop_backend() {
  header "停止后端" "Stop backend"
  kill_port "${BACKEND_PORT}"
  kill_pname "uvicorn"
  kill_pname "core_engine.server"
  ok "后端已停止" "Backend stopped"
}

cmd_stop_frontend() {
  header "停止前端" "Stop frontend"
  kill_port "${VITE_PORT}"
  kill_pname "[Ee]lectron"
  kill_pname "[Vv]ite"
  ok "前端已停止" "Frontend stopped"
}

# ---- 打包 / Package ----

cmd_build_python() {
  header "打包 Python 核心引擎" "Package Python core engine"
  local py; py="$(resolve_python)"
  in_dir "${PROJECT_ROOT}" "${py}" scripts/build.py --python
  ok "Python 引擎打包完成" "Python engine packaged"
}

cmd_build_frontend() {
  header "构建前端" "Build frontend"
  if [[ ! -d "${FRONTEND_DIR}/node_modules" ]]; then
    cmd_install_frontend
  fi
  in_dir "${FRONTEND_DIR}" npm run build
  in_dir "${FRONTEND_DIR}" npm run build:electron
  ok "前端构建完成" "Frontend built"
}

cmd_build_electron() {
  # 参数：mac|win|linux / Arg: mac|win|linux
  local plat="${1:-mac}"
  header "打包 Electron（${plat}）" "Package Electron (${plat})"
  if [[ ! -d "${FRONTEND_DIR}/node_modules" ]]; then
    cmd_install_frontend
  fi
  local script
  case "${plat}" in
    mac)   script="build:mac" ;;
    win)   script="build:win" ;;
    linux) script="build:linux" ;;
    *) err "未知平台：${plat}" "Unknown platform: ${plat}"; return 2 ;;
  esac
  in_dir "${FRONTEND_DIR}" npm run "${script}"
  ok "Electron 打包完成（${plat}）" "Electron packaged (${plat})"
}

cmd_build_all() {
  # 完整构建：Python + 前端 + Electron / Full build: Python + frontend + Electron
  local plat="${1:-mac}"
  header "完整构建（${plat}）" "Full build (${plat})"
  local py; py="$(resolve_python)"
  in_dir "${PROJECT_ROOT}" "${py}" scripts/build.py --all "${plat}"
  ok "完整构建完成，产物见 dist/" "Full build complete, artifacts in dist/"
}

# ---- 测试与检查 / Test & Lint ----

cmd_test() {
  header "Python 单元测试" "Python unit tests"
  local py; py="$(resolve_python)"
  in_dir "${PROJECT_ROOT}" "${py}" -m pytest tests/ -q --tb=short "$@"
  ok "测试完成" "Tests done"
}

cmd_test_frontend() {
  header "前端 lint 与类型检查" "Frontend lint & type check"
  in_dir "${FRONTEND_DIR}" npm run lint || warn "lint 存在告警" "lint has warnings"
  in_dir "${FRONTEND_DIR}" npx tsc -b --noEmit || warn "类型检查存在告警" "type check has warnings"
  ok "前端检查完成" "Frontend check done"
}

cmd_lint() {
  header "Python 代码检查（ruff + mypy）" "Python lint (ruff + mypy)"
  local py; py="$(resolve_python)"
  in_dir "${PROJECT_ROOT}" "${py}" -m ruff check core_engine game2video scripts tests || warn "ruff 存在告警" "ruff has warnings"
  in_dir "${PROJECT_ROOT}" "${py}" -m mypy core_engine game2video || warn "mypy 存在告警" "mypy has warnings"
  ok "Python 检查完成" "Python lint done"
}

cmd_format() {
  header "代码格式化（ruff）" "Code format (ruff)"
  local py; py="$(resolve_python)"
  in_dir "${PROJECT_ROOT}" "${py}" -m ruff format core_engine game2video scripts tests
  in_dir "${PROJECT_ROOT}" "${py}" -m ruff check --fix core_engine game2video scripts tests || true
  ok "格式化完成" "Formatting done"
}

# ---- 资产与运行时 / Assets & Runtimes ----

cmd_assets() {
  header "下载 BGM 音乐（零素材架构，视觉素材均为代码）" "Download BGM music (zero-material: visual assets are code)"
  local py; py="$(resolve_python)"
  in_dir "${PROJECT_ROOT}" "${py}" scripts/download_bgm.py
  ok "BGM 处理完成" "BGM processed"
}

cmd_prepare() {
  header "准备 Godot / FFmpeg 运行时" "Prepare Godot / FFmpeg runtimes"
  local py; py="$(resolve_python)"
  in_dir "${PROJECT_ROOT}" "${py}" scripts/build.py --prepare
  ok "运行时准备完成" "Runtimes prepared"
}

# ---- 清理 / Clean ----

cmd_clean() {
  header "清理构建产物" "Clean build artifacts"
  rm -rf "${BUILD_DIR}/python-dist" "${BUILD_DIR}/pyinstaller-work" 2>/dev/null || true
  rm -rf "${PROJECT_ROOT}/dist" 2>/dev/null || true
  rm -rf "${FRONTEND_DIR}/out" "${FRONTEND_DIR}/dist-electron" 2>/dev/null || true
  rm -rf "${FRONTEND_DIR}/.vite" 2>/dev/null || true
  find "${PROJECT_ROOT}" -type d -name "__pycache__" -prune -exec rm -rf {} + 2>/dev/null || true
  find "${PROJECT_ROOT}" -type d -name ".pytest_cache" -prune -exec rm -rf {} + 2>/dev/null || true
  find "${PROJECT_ROOT}" -type d -name ".mypy_cache" -prune -exec rm -rf {} + 2>/dev/null || true
  find "${PROJECT_ROOT}" -type d -name ".ruff_cache" -prune -exec rm -rf {} + 2>/dev/null || true
  ok "清理完成（已保留 node_modules / .venv）" "Cleaned (node_modules / .venv kept)"
}

cmd_clean_all() {
  header "深度清理（含依赖）" "Deep clean (incl. deps)"
  cmd_clean
  rm -rf "${FRONTEND_DIR}/node_modules" 2>/dev/null || true
  rm -rf "${VENV_DIR}" 2>/dev/null || true
  ok "深度清理完成" "Deep clean done"
}

# ---- 诊断 / Diagnostics ----

cmd_health() {
  header "健康检查" "Health check"
  if ! have curl; then err "未找到 curl" "curl not found"; return 2; fi
  local pretty="cat"
  if have python3; then pretty="python3 -m json.tool"; fi
  msg "简易健康 /health" "Simple health /health"
  curl -fsS "http://127.0.0.1:${BACKEND_PORT}/api/health" | ${pretty} 2>/dev/null \
    || curl -sS "http://127.0.0.1:${BACKEND_PORT}/api/health" 2>/dev/null \
    || warn "后端未响应 / Backend not responding (port ${BACKEND_PORT})"
  echo
  msg "详细健康 /settings/health" "Detailed health /settings/health"
  curl -fsS "http://127.0.0.1:${BACKEND_PORT}/api/settings/health" | ${pretty} 2>/dev/null \
    || curl -sS "http://127.0.0.1:${BACKEND_PORT}/api/settings/health" 2>/dev/null || true
  echo
}

cmd_status() {
  header "运行状态" "Running status"
  if have lsof; then
    msg "端口占用 / Port listeners"
    local p info
    for p in "${BACKEND_PORT}" "${VITE_PORT}"; do
      info="$(lsof -i ":${p}" 2>/dev/null | tail -n +2 || true)"
      if [[ -n "${info}" ]]; then
        printf "${C_GREEN}  :%s → 占用 / in use${C_RESET}\n" "${p}"
        echo "${info}" | sed 's/^/    /'
      else
        printf "${C_YELLOW}  :%s → 空闲 / free${C_RESET}\n" "${p}"
      fi
    done
  else
    warn "未找到 lsof" "lsof not found"
  fi
  msg "相关进程 / Related processes"
  pgrep -fl "uvicorn|core_engine.server|vite|electron" 2>/dev/null | sed 's/^/  /' \
    || printf "  ${C_YELLOW}无相关进程 / none${C_RESET}\n"
}

cmd_env() {
  header "环境诊断" "Environment diagnostics"
  local py; py="$(resolve_python)"
  printf "${C_BOLD}[%s]${C_RESET}\n" "Python 解释器 / Python interpreter"
  printf "  路径 / path: %s\n" "${py}"
  "${py}" --version 2>&1 | sed 's/^/  /'
  printf "  虚拟环境 / venv: %s\n" "$([[ -x "${VENV_DIR}/bin/python" ]] && echo "✓ 存在 / exists" || echo "✗ 缺失 / missing")"

  printf "\n${C_BOLD}[%s]${C_RESET}\n" "Node / npm"
  have node && node --version 2>&1 | sed 's/^/  node: /' || warn "node 未安装" "node not installed"
  have npm  && npm --version 2>&1  | sed 's/^/  npm:  /' || warn "npm 未安装" "npm not installed"
  printf "  前端依赖 / node_modules: %s\n" "$([[ -d "${FRONTEND_DIR}/node_modules" ]] && echo "✓ 已安装 / installed" || echo "✗ 未安装 / missing")"

  printf "\n${C_BOLD}[%s]${C_RESET}\n" "Godot / FFmpeg"
  have godot && godot --version 2>&1 | head -1 | sed 's/^/  godot:  /' || printf "  godot:  ✗ 未在 PATH / not in PATH\n"
  have ffmpeg && ffmpeg -version 2>&1 | head -1 | sed 's/^/  ffmpeg: /' || printf "  ffmpeg: ✗ 未在 PATH / not in PATH\n"

  printf "\n${C_BOLD}[%s]${C_RESET}\n" "配置 / Config"
  printf "  config.json: %s\n" "$([[ -f "${PROJECT_ROOT}/config.json" ]] && echo "✓ 存在 / exists" || echo "✗ 缺失 / missing")"
  printf "  后端端口 / backend port: %s\n" "${BACKEND_PORT}"
  printf "  Vite 端口 / vite port:   %s\n" "${VITE_PORT}"
  printf "  输出语言 / lang:         %s\n" "${G2V_LANG}"

  printf "\n${C_BOLD}[%s]${C_RESET}\n" "目录 / Dirs"
  local d
  for d in "core_engine" "game2video" "frontend" "godot-templates" "scripts" "tests" "assets"; do
    printf "  %-18s %s\n" "${d}" "$([[ -d "${PROJECT_ROOT}/${d}" ]] && echo "✓" || echo "✗")"
  done
}

cmd_logs() {
  header "查看日志" "Tail logs"
  local f="${1:-}"
  if [[ -z "${f}" ]]; then
    local logs=()
    while IFS= read -r line; do logs+=("$line"); done \
      < <(find "${LOG_DIR}" -type f -name "*.log" 2>/dev/null)
    if [[ ${#logs[@]} -eq 0 ]]; then
      warn "未找到日志文件（开发模式日志直接输出到终端）" \
           "No log files found (dev mode logs to terminal directly)"
      msg "提示：./dev.sh dev:backend 2>&1 | tee logs/backend.log 可保存日志" \
          "Tip: pipe through tee to save logs"
      return
    fi
    printf "${C_BOLD}可用日志 / Available logs:${C_RESET}\n"
    for l in "${logs[@]}"; do printf "  %s\n" "${l}"; done
    return
  fi
  [[ -f "${f}" ]] || { err "文件不存在 / File not found: ${f}"; return 2; }
  run tail -n 200 -f "${f}"
}

# ---- 安装 / Install ----

cmd_install_python() {
  header "安装 Python 依赖（.venv + 可编辑安装）" "Install Python deps (.venv + editable)"
  if [[ ! -x "${VENV_DIR}/bin/python" ]]; then
    msg "创建虚拟环境 .venv" "Create virtualenv .venv"
    run python3 -m venv "${VENV_DIR}"
  fi
  run "${VENV_DIR}/bin/python" -m pip install --upgrade pip
  run "${VENV_DIR}/bin/python" -m pip install -e ".[dev]"
  ok "Python 依赖安装完成" "Python deps installed"
}

cmd_install_frontend() {
  header "安装前端依赖" "Install frontend deps"
  if ! have npm; then err "未找到 npm" "npm not found"; return 2; fi
  in_dir "${FRONTEND_DIR}" npm install
  ok "前端依赖安装完成" "Frontend deps installed"
}

cmd_install() {
  header "安装全部依赖" "Install all deps"
  cmd_install_python
  cmd_install_frontend
  ok "全部依赖安装完成" "All deps installed"
}

# ============================================================================
# 子菜单：选择平台 / Sub-menu: pick platform
# ============================================================================
pick_platform() {
  local p
  echo "  1) macOS (dmg)   2) Windows (nsis)   3) Linux (AppImage)"
  if [[ "${G2V_LANG}" == "en" ]]; then
    read -rp "  Select platform [1-3, default mac]: " p
  else
    read -rp "  选择平台 [1-3，默认 mac]: " p
  fi
  case "${p:-1}" in
    2) echo "win" ;;
    3) echo "linux" ;;
    *) echo "mac" ;;
  esac
}

# ============================================================================
# 交互式菜单 / Interactive menu
# ============================================================================

print_menu() {
  clear 2>/dev/null || true
  printf "${C_BOLD}${C_BLUE}"
  cat <<'EOF'
╔══════════════════════════════════════════════════════════════════╗
║          game2video  交互式管理菜单 / Management Menu            ║
╚══════════════════════════════════════════════════════════════════╝
EOF
  printf "${C_RESET}"
  cat <<EOF
${C_DIM}开发环境 / Development${C_RESET}
  ${C_BOLD}1)${C_RESET} 全栈开发 / Full-stack dev (Vite+Electron+Python)
  ${C_BOLD}2)${C_RESET} 后端开发（热重载）/ Backend dev (reload)
  ${C_BOLD}3)${C_RESET} 前端开发（仅 Vite）/ Frontend dev (vite only)
  ${C_BOLD}4)${C_RESET} CLI 调试 / CLI debug

${C_DIM}生产环境 / Production${C_RESET}
  ${C_BOLD}5)${C_RESET} 后端生产（多 worker）/ Backend prod
  ${C_BOLD}6)${C_RESET} 前端生产构建 / Frontend build
  ${C_BOLD}7)${C_RESET} 生产联调（构建+后端）/ Prod serve

${C_DIM}停止 / Stop${C_RESET}
  ${C_BOLD}8)${C_RESET} 停止全部 / Stop all
  ${C_BOLD}9)${C_RESET} 停止后端 / Stop backend
 ${C_BOLD}10)${C_RESET} 停止前端 / Stop frontend

${C_DIM}打包 / Package${C_RESET}
 ${C_BOLD}11)${C_RESET} 打包 Python 引擎 / Package Python engine
 ${C_BOLD}12)${C_RESET} 构建前端 / Build frontend
 ${C_BOLD}13)${C_RESET} 打包 Electron（选平台）/ Package Electron (pick platform)
 ${C_BOLD}14)${C_RESET} 完整构建（选平台）/ Full build (pick platform)

${C_DIM}测试与检查 / Test & Lint${C_RESET}
 ${C_BOLD}15)${C_RESET} Python 测试 / Python tests
 ${C_BOLD}16)${C_RESET} 前端检查 / Frontend lint
 ${C_BOLD}17)${C_RESET} Python lint (ruff + mypy)
 ${C_BOLD}18)${C_RESET} 代码格式化 / Format

${C_DIM}资产与运行时 / Assets & Runtimes${C_RESET}
 ${C_BOLD}19)${C_RESET} 下载 CC0 资产 / Download assets
 ${C_BOLD}20)${C_RESET} 准备 Godot/FFmpeg / Prepare runtimes

${C_DIM}清理 / Clean${C_RESET}
 ${C_BOLD}21)${C_RESET} 清理构建产物 / Clean artifacts
 ${C_BOLD}22)${C_RESET} 深度清理（含依赖）/ Deep clean

${C_DIM}诊断 / Diagnostics${C_RESET}
 ${C_BOLD}23)${C_RESET} 健康检查 / Health check
 ${C_BOLD}24)${C_RESET} 运行状态 / Status
 ${C_BOLD}25)${C_RESET} 环境诊断 / Env diagnostics
 ${C_BOLD}26)${C_RESET} 查看日志 / Logs

${C_DIM}安装 / Install${C_RESET}
 ${C_BOLD}27)${C_RESET} 安装全部依赖 / Install all deps
 ${C_BOLD}28)${C_RESET} 安装 Python 依赖 / Install Python deps
 ${C_BOLD}29)${C_RESET} 安装前端依赖 / Install frontend deps

 ${C_BOLD} 0)${C_RESET} 退出 / Quit
EOF
}

# 执行选定项 / Run the selected item
run_choice() {
  local c="$1"
  case "${c}" in
    1)  cmd_dev ;;
    2)  cmd_dev_backend ;;
    3)  cmd_dev_frontend ;;
    4)  cmd_dev_cli ;;
    5)  cmd_prod_backend ;;
    6)  cmd_prod_build ;;
    7)  cmd_prod_serve ;;
    8)  cmd_stop ;;
    9)  cmd_stop_backend ;;
    10) cmd_stop_frontend ;;
    11) cmd_build_python ;;
    12) cmd_build_frontend ;;
    13) local plat; plat="$(pick_platform)"; cmd_build_electron "${plat}" ;;
    14) local plat; plat="$(pick_platform)"; cmd_build_all "${plat}" ;;
    15) local args
        if [[ "${G2V_LANG}" == "en" ]]; then
          read -rp "  Extra pytest args (optional, Enter to skip): " args
        else
          read -rp "  额外 pytest 参数（可选，回车跳过）: " args
        fi
        # shellcheck disable=SC2086
        cmd_test ${args:-} ;;
    16) cmd_test_frontend ;;
    17) cmd_lint ;;
    18) cmd_format ;;
    19) local src
        if [[ "${G2V_LANG}" == "en" ]]; then
          read -rp "  Source [all|polyhaven|ambientcg|quaternius] (Enter=default): " src
        else
          read -rp "  来源 [all|polyhaven|ambientcg|quaternius]（回车=默认）: " src
        fi
        cmd_assets "${src:-}" ;;
    20) cmd_prepare ;;
    21) cmd_clean ;;
    22) cmd_clean_all ;;
    23) cmd_health ;;
    24) cmd_status ;;
    25) cmd_env ;;
    26) cmd_logs ;;
    27) cmd_install ;;
    28) cmd_install_python ;;
    29) cmd_install_frontend ;;
    *)  warn "无效选择 / Invalid choice: ${c}" ;;
  esac
}

main() {
  local choice
  while true; do
    print_menu
    echo
    if [[ "${G2V_LANG}" == "en" ]]; then
      read -rp "Select [0-29]: " choice
    else
      read -rp "请选择 [0-29]: " choice
    fi
    # EOF（非交互）则退出 / Exit on EOF (non-interactive)
    if [[ -z "${choice:-}" ]]; then
      echo
      break
    fi
    case "${choice}" in
      0|q|Q|quit|exit)
        msg "再见 / Bye!"
        break ;;
      *)
        run_choice "${choice}"
        # 长时间运行命令结束后暂停再回菜单 / Pause before returning to menu
        pause ;;
    esac
  done
}

main
