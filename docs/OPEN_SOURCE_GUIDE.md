# game2video GitHub 开源手册 / Open Source Guide

> 完整的开源发布指南：哪些文件入库、哪些必须排除、发布前的安全审计清单。
>
> Complete guide for open-sourcing: what to commit, what to exclude, security audit checklist.

---

## 🚨 紧急安全提醒 / Critical Security Alert

### ⚠️ 提交前必须处理 / MUST Handle Before Committing

#### 1. `config.json` — 含真实 API Key

**当前状态**：`config.json` 第 10 行附近含有真实的 GLM API Key：
```json
"api_key": "8fa63ccb0850408aa42b023cf547d731.Lf1wkmfzSxKCezQG"
```

**处理方式**：
- ✅ **必须**：从 `config.json` 中**彻底清除** API Key（替换为空字符串）
- ✅ **必须**：立即在 GLM 控制台**吊销并重新生成**该 Key
- ✅ **必须**：把 `config.json` 加入 `.gitignore`（见下文）
- ✅ **必须**：提交一份 `config.example.json` 作为模板

**操作步骤 / Steps**：
```bash
# 1. 吊销旧 Key（在 GLM 控制台操作）
# 2. 创建模板 / Create template
cp config.json config.example.json
# 3. 编辑 config.example.json，清空所有 api_key 字段
# 4. 把 config.json 加入 .gitignore
echo "config.json" >> .gitignore
# 5. 提交 config.example.json
git add config.example.json
git commit -m "chore: add config.example.json template"
# 6. 如果 config.json 已被 git 跟踪，从历史中彻底清除
git rm --cached config.json
```

---

## 📋 目录 / Table of Contents

- [1. .gitignore 完整配置 / Complete .gitignore](#1-gitignore-完整配置--complete-gitignore)
- [2. 必须排除的文件 / Must Exclude](#2-必须排除的文件--must-exclude)
- [3. 必须入库的文件 / Must Include](#3-必须入库的文件--must-include)
- [4. 发布前安全审计清单 / Pre-Release Security Checklist](#4-发布前安全审计清单--pre-release-security-checklist)
- [5. Git 历史清理 / Git History Cleanup](#5-git-历史清理--git-history-cleanup)
- [6. 首次发布流程 / First Release Workflow](#6-首次发布流程--first-release-workflow)
- [7. 后续维护 / Ongoing Maintenance](#7-后续维护--ongoing-maintenance)

---

## 1. .gitignore 完整配置 / Complete .gitignore

以下是**推荐的完整 .gitignore**（基于现有 + 补充）：

```gitignore
# ============================================================================
# Python / Python
# ============================================================================
__pycache__/
*.py[cod]
*$py.class
*.so
.Python
.venv/
venv/
env/
.python-version

# 打包产出 / Build outputs
build/python-dist/
build/pyinstaller-work/
dist/
*.egg-info/
*.egg
.eggs/

# ============================================================================
# 敏感配置 / SENSITIVE CONFIG (★ 最重要 / Most Important)
# ============================================================================
# 中文：config.json 含 API Key，绝对不能提交！
# English: config.json contains API keys, NEVER commit!
config.json
config.local.json
config.*.local.json
config.production.json
config.staging.json

# 环境变量文件 / Env files
.env
.env.*
!.env.example
*.env

# 密钥与证书 / Keys & certs
*.key
*.pem
*.p12
*.pfx
*.crt
*secret*
*credential*
*password*

# ============================================================================
# 运行时二进制 / Runtime binaries (下载产物，不入库)
# ============================================================================
runtimes/

# ============================================================================
# 素材 / Assets（零素材架构：视觉素材为代码，随源码入库）
# ============================================================================
# 视觉素材全部为代码素材，.gd 源码与 JSON 清单直接入库：
# Visual assets are pure code — commit .gd sources + JSON manifests:
# assets/code_assets/
# BGM 二进制为下载产物，不入库 / BGM binaries are downloads:
assets/bgm/*.mp3
assets/bgm/*.ogg
assets/bgm/*.wav
assets/bgm/*.flac
# 自定义素材 / Custom assets (用户导入)
assets/custom/

# ============================================================================
# Ex_IDE 产物 / Ex_IDE artifacts（保留故事与手写代码源）
# Keep stories/ & handwritten/ sources; ignore generated artifacts
# ============================================================================
Ex_IDE/projects/
Ex_IDE/tts/
Ex_IDE/videos/
Ex_IDE/build/
Ex_IDE/manifest.json

# ============================================================================
# 用户数据 / User data
# ============================================================================
.data/
*.db
*.sqlite
*.sqlite3
*.db-shm
*.db-wal

# 输出产物 / Outputs (视频/游戏)
*.mp4
*.avi
*.mov
*.webm
*.mkv
# 保留示例输出 / Keep examples
!docs/**/*.mp4
!docs/assets/**/*.mp4

# ============================================================================
# IDE / 编辑器 / IDE & Editors
# ============================================================================
.vscode/
.idea/
*.swp
*.swo
*~
*.sublime-*
.project
.classpath
.settings/

# Trae IDE 临时文件 / Trae IDE temp files
.trae/

# ============================================================================
# 操作系统 / Operating System
# ============================================================================
.DS_Store
Thumbs.db
Desktop.ini
ehthumbs.db
$RECYCLEBIN/

# ============================================================================
# 测试 / Testing
# ============================================================================
.coverage
htmlcov/
.pytest_cache/
.mypy_cache/
.ruff_cache/
.tox/
coverage.xml

# ============================================================================
# Node.js / 前端 / Node.js / Frontend
# ============================================================================
node_modules/
frontend/out/
frontend/dist/
npm-debug.log*
yarn-debug.log*
yarn-error.log*
pnpm-debug.log*

# ============================================================================
# Electron 打包产物 / Electron build artifacts
# ============================================================================
*.dmg
*.exe
*.msi
*.AppImage
*.deb
*.snap
*.blockmap
*.nupkg

# ============================================================================
# 日志 / Logs
# ============================================================================
*.log
logs/

# ============================================================================
# 临时文件 / Temporary
# ============================================================================
*.tmp
*.bak
*.cache
tmp/
temp/

# ============================================================================
# 文档构建产物 / Doc build artifacts
# ============================================================================
docs/_build/
site/
```

---

## 2. 必须排除的文件 / Must Exclude

### 🔴 P0 - 绝对不能提交（安全敏感）

| 文件/目录 | 原因 | 体积 |
|---|---|---|
| `config.json` | ⚠️ **含真实 API Key**（GLM/DeepSeek/Claude 等）| ~10KB |
| `config.local.json` | 本地覆盖配置（可能含 Key）| - |
| `.env` / `.env.*` | 环境变量（含 Key）| - |
| `*.key` / `*.pem` | 密钥与证书 | - |
| `.data/*.db` | SQLite 数据库（含用户项目数据）| 可变 |

### 🟡 P1 - 不应提交（体积过大 / 平台特定）

| 文件/目录 | 原因 | 体积 |
|---|---|---|
| `.venv/` | Python 虚拟环境（用户本地）| **452MB** |
| `frontend/node_modules/` | npm 依赖（用 `npm install` 恢复）| **731MB** |
| `runtimes/` | Godot + FFmpeg 二进制（平台特定）| **440MB** |
| `assets/bgm/*.mp3` | BGM 音频二进制（下载产物）| 可变 |
| `assets/custom/` | 用户导入的自定义素材 | 可变 |
| `Ex_IDE/videos/` / `Ex_IDE/tts/` / `Ex_IDE/projects/` | Ex_IDE 生成产物（成片 / TTS / 自动生成项目）| 可变 |
| `dist/` | PyInstaller / electron-builder 产出 | 可变 |
| `build/python-dist/` | Python 打包产出 | ~60MB |

### 🟢 P2 - 建议排除（临时/缓存）

| 文件/目录 | 原因 |
|---|---|
| `__pycache__/` | Python 字节码缓存 |
| `.pytest_cache/` | pytest 缓存 |
| `.mypy_cache/` | mypy 类型检查缓存 |
| `.ruff_cache/` | ruff lint 缓存 |
| `.trae/` | Trae IDE 工作文档（开发笔记，非开源内容）|
| `.vscode/` / `.idea/` | IDE 配置（个人偏好）|
| `.DS_Store` / `Thumbs.db` | 操作系统临时文件 |
| `*.log` | 日志文件 |
| `*.mp4` / `*.avi` | 输出视频（保留 docs/ 下的示例）|
| `node_modules/` | npm 依赖 |

### 🔵 P3 - 需要决定的文件（开发内部文档）

> 根目录历史设计文档（`00_项目总览_README.md` 与 01~07 号文档）已删除，
> 不再列入开源清单；`OPERATIONS_MANUAL_ZH/EN.md` 为用户手册，保留。
> The legacy root design docs (00 & 01-07) have been removed and are no
> longer part of the open-source inventory; the 08 user manuals are kept.

| 文件 | 内容 | 建议 |
|---|---|---|
| `OPERATIONS_MANUAL_ZH.md` / `OPERATIONS_MANUAL_EN.md` | 用户手册 | ✅ 保留（可选移到 `docs/manual/`）|
| `dev.sh` | 交互式开发管理菜单脚本（无本地硬编码路径）| ✅ 可入库 |
| `.trae/documents/` | Trae AI 工作记录 | ❌ 排除（已在 .gitignore）|

**推荐做法 / Recommended**：
```bash
# 08 手册保留在根目录即可；如需收纳也可移入 docs/manual/（可选）
# Keeping the 08 manuals at the root is fine; optionally move them into docs/manual/
mkdir -p docs/manual
mv OPERATIONS_MANUAL_ZH.md docs/manual/manual_zh.md 2>/dev/null
mv OPERATIONS_MANUAL_EN.md docs/manual/manual_en.md 2>/dev/null
```

---

## 3. 必须入库的文件 / Must Include

### 📁 项目结构（公开部分）

```
game2video/
├── .github/                    ✅ CI/CD + Issue/PR 模板
│   ├── workflows/              ✅ ci.yml / release.yml / docker.yml / code-review.yml
│   ├── ISSUE_TEMPLATE/         ✅ bug_report.yml / feature_request.yml / config.yml
│   ├── PULL_REQUEST_TEMPLATE.md ✅
│   ├── dependabot.yml          ✅
│   └── Dockerfile              ✅ CI 用服务端镜像
├── .devcontainer/              ✅ 一键开发环境
│   ├── devcontainer.json
│   └── README.md
├── core_engine/                ✅ 后端核心源码
│   ├── api/                    ✅ 13 个 API router
│   ├── core/                   ✅ config / paths / i18n
│   ├── db/                     ✅ repositories
│   ├── prompts/                ✅ LLM 提示词
│   ├── schemas/                ✅ Pydantic 模型
│   ├── services/               ✅ 业务服务
│   ├── skills/                 ✅ Skill 定义
│   └── locales/                ✅ i18n 翻译
├── game2video/                 ✅ Python SDK + CLI
│   ├── cli/                    ✅ 18 个命令组（含 ex-ide）
│   ├── client.py               ✅ SDK
│   ├── models.py               ✅ 数据模型
│   └── exceptions.py           ✅ 异常体系
├── frontend/                   ✅ Electron + React
│   ├── electron/               ✅ 主进程
│   ├── src/                    ✅ React 渲染进程
│   ├── package.json            ✅
│   ├── package-lock.json       ✅ 锁定依赖版本
│   ├── tsconfig.json           ✅
│   ├── vite.config.ts          ✅
│   └── index.html              ✅
├── scripts/                    ✅ 脚本
│   ├── download_runtimes.py    ✅
│   ├── download_bgm.py         ✅
│   ├── build_code_assets.py    ✅ 代码素材构建
│   ├── gen_asset_docs.py       ✅ 素材文档生成
│   ├── build_portable.sh       ✅ 整合包构建
│   ├── start_macos.sh          ✅ macOS 启动
│   └── start_windows.bat       ✅ Windows 启动
├── godot-templates/            ✅ 场景模板
├── assets/                     ✅ 零素材架构（视觉素材为代码，无二进制）
│   ├── code_assets/            ✅ 代码素材库（165+ 个 .gd 源码 + JSON 清单）
│   └── bgm/
│       ├── bgm_manifest.json   ✅
│       └── bgm_sources.json    ✅
├── Ex_IDE/                     ✅ Ex_IDE 手写模式工作区（详见 docs/EX_IDE_GUIDE.md）
│   ├── stories/                ✅ 故事线（*.md，手写）
│   ├── handwritten/            ✅ 手写代码（main.gd + storyboard.json）
│   ├── ex_ide_config.json      ✅ 专属配置（仅 render/tts，无 LLM）
│   ├── projects/               ❌ 自动生成，不入库（.gitignore）
│   ├── tts/                    ❌ TTS 中间产物，不入库（.gitignore）
│   ├── videos/                 ❌ 成片二进制，不入库（.gitignore）
│   └── build/                  ❌ 管线工作区，不入库（.gitignore）
├── ReadMe-preview/             ✅ README 预览截图（1.png ~ 12.png）
├── build/                      ✅ 打包配置（不含产出）
│   ├── pyinstaller.spec        ✅
│   ├── electron-builder.yml    ✅
│   └── electron-builder.lite.yml ✅
├── tests/                      ✅ 测试
├── docs/                       ✅ 文档
│   ├── CLI_REFERENCE.md        ✅ CLI 完整文档
│   ├── EX_IDE_GUIDE.md         ✅ Ex_IDE 模式工作手册
│   ├── CODE_ASSETS.md          ✅ 代码素材库总览
│   ├── OPEN_SOURCE_GUIDE.md    ✅ 开源发布指南（本文件）
│   └── PORTABLE_BUNDLE.md      ✅ 整合包文档
├── .gitignore                  ✅
├── pyproject.toml              ✅ Python 项目配置
├── README.md                   ✅ 项目主页
├── CONTRIBUTING.md             ✅ 贡献指南
├── CODE_OF_CONDUCT.md          ✅ 社区准则
├── SECURITY.md                 ✅ 安全策略
├── CHANGELOG.md                ✅ 变更日志
├── CODEOWNERS                  ✅ 代码 owner
├── AGENTS.md                   ✅ AI Agent 指南
├── CITATION.cff                ✅ 学术引用
├── TROUBLESHOOTING.md          ✅ 故障排查
├── ATTRIBUTIONS.md             ✅ 资产署名
├── dev.sh                      ✅ 交互式开发管理菜单（开发用）
├── OPERATIONS_MANUAL_ZH.md        ✅ 用户手册（中文，保留）
├── OPERATIONS_MANUAL_EN.md        ✅ 用户手册（英文，保留）
├── wechat.png                  ✅ 微信社群二维码
├── LICENSE                     ✅ AGPL-3.0
├── config.example.json         ✅ 配置模板（不含真实 Key）
└── start_macos.command         ✅ macOS 双击启动
```

---

## 4. 发布前安全审计清单 / Pre-Release Security Checklist

### 🔍 第一步：扫描敏感信息 / Scan for Secrets

```bash
# 1. 安装 git-secrets 或 trufflehog
pip install trufflehog

# 2. 扫描全部文件（含 git 历史）
trufflehog filesystem .

# 3. 手动检查关键文件
grep -rE "(api_key|apikey|secret|password|token)\s*[:=]" \
  --include="*.json" --include="*.py" --include="*.ts" --include="*.tsx" \
  --include="*.yml" --include="*.yaml" --include="*.env*" \
  . | grep -v node_modules | grep -v .venv | grep -v ".example"
```

**必须确认 / Must verify**：
- [ ] `config.json` 中**所有** `api_key` 字段为空字符串
- [ ] `config.example.json` 已创建（作为模板）
- [ ] `.env` 文件不存在或已加入 .gitignore
- [ ] 没有 `*.key` / `*.pem` 文件
- [ ] 没有硬编码的密码或 token

### 🔍 第二步：扫描体积过大文件 / Scan for Large Files

```bash
# 列出 >10MB 的文件
find . -type f -size +10M \
  -not -path "./.venv/*" \
  -not -path "./frontend/node_modules/*" \
  -not -path "./runtimes/*" \
  -not -path "./.git/*" \
  -exec ls -lh {} \;

# 检查 git 仓库体积
du -sh .git
git count-objects -vH
```

**必须确认 / Must verify**：
- [ ] 没有提交 `.venv/`（452MB）
- [ ] 没有提交 `node_modules/`（731MB）
- [ ] 没有提交 `runtimes/`（440MB）
- [ ] 没有提交 `assets/bgm/*.mp3` 等 BGM 二进制与 `Ex_IDE/videos/` 成片
- [ ] `.git` 目录体积 < 100MB（GitHub 单文件限制 100MB）

### 🔍 第三步：扫描商业敏感文档 / Scan for Business-Sensitive Docs

```bash
# 检查是否有商业/财务文档
ls -la *商业* *财务* *营收* *利润* *薪资* *合同* 2>/dev/null

# 确认 00~07 号内部设计文档已删除（应只剩 08_*.md）
ls -la 0[0-9]_*.md
```

**必须确认 / Must verify**：
- [ ] `00_项目总览_README.md` 与 01~07 号设计文档已删除（仓库不再引用）
- [ ] 仅保留 `OPERATIONS_MANUAL_ZH/EN.md`（用户手册）
- [ ] 没有包含个人身份信息（PII）

### 🔍 第四步：验证 .gitignore 生效 / Verify .gitignore

```bash
# 列出所有将被提交的文件（排除 .gitignore 规则）
git ls-files --cached  # 已跟踪的文件
git status --ignored   # 查看被忽略的文件

# 模拟首次 git add
git add -n .  # dry-run，查看会添加什么
```

**必须确认 / Must verify**：
- [ ] `config.json` **不在** `git ls-files` 输出中
- [ ] `.venv/` / `node_modules/` / `runtimes/` **不在** 输出中
- [ ] `*.db` / `*.mp4`（非 docs/）**不在** 输出中

---

## 5. Git 历史清理 / Git History Cleanup

### ⚠️ 如果 config.json 已被提交过 / If config.json was committed before

**必须彻底清除 git 历史**，否则 API Key 仍可从历史中提取：

```bash
# 方法 1：用 git-filter-repo（推荐）/ Method 1: git-filter-repo (recommended)
pip install git-filter-repo
git filter-repo --path config.json --invert-paths
git filter-repo --path .env --invert-paths

# 方法 2：用 BFG Repo-Cleaner / Method 2: BFG Repo-Cleaner
brew install bfg
bfg --delete-files config.json
bfg --delete-files .env
git reflog expire --expire=now --all
git gc --prune=now --aggressive

# 方法 3：用 filter-branch（不推荐，慢）/ Method 3: filter-branch (not recommended)
git filter-branch --force --index-filter \
  'git rm --cached --ignore-unmatch config.json .env' \
  --prune-empty --tag-name-filter cat -- --all
```

**清理后必须 / After cleanup**：
- [ ] 强制推送：`git push origin --force --all`
- [ ] 通知所有 collaborators 重新 clone
- [ ] **立即吊销并重新生成所有 API Key**

---

## 6. 首次发布流程 / First Release Workflow

### Step 1: 安全准备 / Security Prep

```bash
# 1. 清理 config.json
cp config.json config.example.json
# 编辑 config.example.json，清空所有 api_key
sed -i '' 's/"api_key": "[^"]*"/"api_key": ""/g' config.example.json

# 2. 把 config.json 加入 .gitignore
echo "config.json" >> .gitignore

# 3. 内部设计文档（00_项目总览 与 01~07 号）已删除，无需处理
#    Legacy design docs (00 & 01-07) are removed; nothing to do.
#    OPERATIONS_MANUAL_ZH/EN.md 保留（可选移入 docs/manual/）
#    The 08 user manuals are kept (optionally move into docs/manual/).
```

### Step 2: LICENSE / License

> 已完成 / Done: 仓库根目录 LICENSE 为 **PolyForm Noncommercial 1.0.0**（非商业免费 +
> 商业需作者授权的双许可说明，与 pyproject.toml 声明一致）。GitHub 允许非 OSI 许可证，
> 仓库会被标记为 "source available"（非严格意义上的 open source）。
> Done: the root LICENSE is **PolyForm Noncommercial 1.0.0** (dual-licensing notice,
> consistent with pyproject.toml). GitHub accepts non-OSI licenses; the repo is
> flagged as "source available" rather than strictly "open source".

### Step 3: 初始化 Git 仓库 / Init Git Repo

```bash
git init
git add .gitignore
git commit -m "chore: initial .gitignore"

# 添加其余文件（先 dry-run 检查）
git add -n .
# 确认无误后
git add .
git commit -m "feat: initial public release"
```

### Step 4: 推送到 GitHub / Push to GitHub

```bash
# 创建 GitHub 仓库（假设名为 game2video）
gh repo create carpenterma7/game2video --public --source=. --push

# 或手动
git remote add origin git@github.com:carpenterma7/game2video.git
git branch -M main
git push -u origin main
```

### Step 5: 配置仓库设置 / Configure Repo Settings

在 GitHub 仓库 Settings 中：

- [ ] **General**:
  - 开启 Issues
  - 开启 Discussions（Q&A / 展示 / 反馈）
  - 关闭 Wiki（用 docs/ 替代）
  - 关闭 Projects（用 GitHub Projects 替代）
- [ ] **Pull requests**:
  - 允许自动删除 head branch
  - 限制 commit message 为 Conventional Commits
- [ ] **Branches**:
  - 保护 `main` 分支（require PR + review + status checks）
- [ ] **Actions**:
  - 允许 actions
  - 配置 `OPENAI_API_KEY` secret（用于 AI PR review，可选）
- [ ] **Secrets and variables**:
  - 配置 `PYPI_API_TOKEN`（或用 Trusted Publishing）
  - 配置 `CODECOV_TOKEN`（可选）

### Step 6: 首次 Release / First Release

```bash
# 创建 v0.1.0 tag
git tag -a v0.1.0 -m "Initial public release"
git push origin v0.1.0

# 或用 GitHub CLI
gh release create v0.1.0 \
  --title "v0.1.0 - Initial Release" \
  --notes-file CHANGELOG.md
```

---

## 7. 后续维护 / Ongoing Maintenance

### 📋 每次提交前的检查 / Pre-Commit Checklist

```bash
# 1. 确认没有意外提交敏感文件
git diff --cached --name-only | grep -E "config\.json|\.env|\.key|\.pem"
# 如果有输出，立即 git reset

# 2. 确认没有提交大二进制
git diff --cached --stat | awk '$3 ~ /[KMGT]$/ {print}'
# 如果有大文件，立即 git reset
```

### 🔒 推荐用 pre-commit hook / Recommended Pre-commit Hook

创建 `.pre-commit-config.yaml`：

```yaml
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v4.6.0
    hooks:
      - id: detect-private-key
      - id: check-added-large-files
        args: ['--maxkb=1024']
      - id: check-merge-conflict
      - id: end-of-file-fixer
      - id: trailing-whitespace
  - repo: https://github.com/Yelp/detect-secrets
    rev: v1.5.0
    hooks:
      - id: detect-secrets
        args: ['--baseline', '.secrets.baseline']
```

安装：

```bash
pip install pre-commit
pre-commit install
pre-commit run --all-files
```

### 📊 定期审计 / Regular Audit

```bash
# 每月一次：扫描 git 历史中的敏感信息
trufflehog git file://.

# 每季度一次：检查依赖漏洞
pip audit
npm audit --prefix frontend

# 每次发版前：完整安全审计
./scripts/security-audit.sh  # 可创建此脚本
```

---

## 附：常见错误与修复 / Common Mistakes & Fixes

### ❌ 错误 1：意外提交了 config.json

```bash
# 如果刚提交（未推送）/ If just committed (not pushed)
git reset HEAD~1
# 编辑 config.json，加入 .gitignore
git add .gitignore
git commit -m "fix: remove config.json from tracking"

# 如果已推送 / If already pushed
git rm --cached config.json
git commit -m "fix: stop tracking config.json"
git push
# ⚠️ 还需清理历史（见第 5 节）
# ⚠️ 还需吊销已泄露的 API Key
```

### ❌ 错误 2：提交了 node_modules

```bash
git rm -r --cached frontend/node_modules
echo "node_modules/" >> .gitignore
git commit -m "fix: stop tracking node_modules"
```

### ❌ 错误 3：提交了 .venv

```bash
git rm -r --cached .venv
echo ".venv/" >> .gitignore
git commit -m "fix: stop tracking .venv"
```

### ❌ 错误 4：提交了大视频文件

```bash
git rm --cached path/to/large.mp4
git commit -m "fix: remove large video from tracking"
# 如果历史中有，用 git-filter-repo 清理
```

---

## 一句话总结 / TL;DR

> **核心原则 / Core principle**：
> 1. **永远不要提交**：`config.json` / `.env` / API Key / 大二进制（.venv / node_modules / runtimes / *.mp4）
> 2. **必须提交**：源码 / 配置模板（.example）/ 文档 / CI/CD / Issue 模板
> 3. **发布前必做**：扫描敏感信息 + 清理 git 历史 + 吊销已泄露的 Key
> 4. **用 pre-commit hook** 自动拦截敏感文件

---

*本文档随项目演进持续更新。如有疑问请提 Issue。*
