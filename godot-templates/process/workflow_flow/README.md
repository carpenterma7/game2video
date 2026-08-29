# 流程图动效模板 / Workflow Flow Template

> 3D 流程图（节点 + 连线），双输出：视频（节点依次高亮 + 连线流动 + 旁白）+ 互动游戏（点击节点查看详情）。
> 3D flowchart (nodes + connections), dual-output: video (sequential node highlight + connection flow + narration) + interactive game (click node for details).

## 模板结构 / Template Structure

```
process/workflow_flow/
├── project.godot          # Godot 4.4 项目配置 / Godot 4.4 project config
├── scenes/main.tscn       # 主场景（预置容器节点）/ Main scene (preset container nodes)
├── scripts/
│   ├── main.gd            # 根脚本（双输出 + 流程图构建）/ Root script (dual-output + flowchart build)
│   ├── cinematic.gd       # 视频编排（节点高亮 + 连线流动）/ Video orchestration
│   └── gameplay.gd        # 交互逻辑（点击查看详情）/ Interactive logic
├── tests/test_main.gd     # GdUnit4 测试 / GdUnit4 tests
├── template.json          # 模板元数据 / Template metadata
└── README.md              # 本文件 / This file
```

## 填充点说明 / Fill Points

AI 仅需填充以下 `# AI_FILL: <key>` 标记处，`# BLOCK: <key>` 标记的代码块可整体替换。
AI only needs to fill `# AI_FILL: <key>` markers; `# BLOCK: <key>` code blocks can be replaced wholesale.

### 1. nodes（流程节点 / Flow nodes）

- **类型 / Type**: `list`
- **位置 / Location**: `scripts/main.gd` 的 `nodes` 变量，`_create_flowchart()` 方法
- **说明 / Description**: 流程节点列表，每个节点为字典，含 `id`/`name`/`desc`（可选 `icon`/`color`）。
  Flow node list, each node is a dict with `id`/`name`/`desc` (optional `icon`/`color`).
- **约束 / Constraints**: 最多 20 个节点 / Max 20 nodes
- **示例 / Example**:
  ```gdscript
  [
      {"id": "intake", "name": "需求收集 / Intake", "desc": "收集用户需求 / Gather user requirements", "color": Color(0.3, 0.7, 0.4)},
      {"id": "design", "name": "方案设计 / Design", "desc": "设计技术方案 / Design technical solution"},
      {"id": "build",  "name": "开发实现 / Build",  "desc": "编码与单元测试 / Coding & unit tests"},
      {"id": "ship",   "name": "发布上线 / Ship",   "desc": "部署到生产环境 / Deploy to production"}
  ]
  ```

### 2. connections（连线关系 / Connections）

- **类型 / Type**: `list`
- **位置 / Location**: `scripts/main.gd` 的 `connections` 变量，`_create_connections()` 方法
- **说明 / Description**: 连线列表，每条连线为字典，含 `from`/`to`（引用节点 `id`）。
  Connection list, each connection is a dict with `from`/`to` (referencing node `id`).
- **示例 / Example**:
  ```gdscript
  [
      {"from": "intake", "to": "design"},
      {"from": "design", "to": "build"},
      {"from": "build",  "to": "ship"}
  ]
  ```

### 3. narration（旁白文本 / Narration）

- **类型 / Type**: `text`
- **位置 / Location**: `scripts/cinematic.gd` 的 `narration` 变量
- **说明 / Description**: 视频模式旁白，按节点顺序分段（用 `\n\n` 分隔，每段对应一个节点）。
  Video mode narration, segmented per node (separated by `\n\n`, one segment per node).
- **示例 / Example**:
  ```
  首先收集用户需求，明确目标。
  First we gather user requirements and clarify goals.

  接着设计技术方案，确定架构。
  Then we design the technical solution and architecture.
  ```

### 4. layout（布局参数 / Layout parameters）

- **类型 / Type**: `dict`
- **位置 / Location**: `scripts/main.gd` 的 `layout` 变量，`_layout_nodes()` 方法
- **说明 / Description**: 节点布局参数。包含以下键：
  Layout parameters. Contains keys:
  - `direction` (String): `"horizontal"` 或 / or `"vertical"`
  - `spacing` (float): 节点间距 / Node spacing
  - `start_pos` (Vector3): 起始位置 / Start position
- **示例 / Example**:
  ```gdscript
  {"direction": "horizontal", "spacing": 3.5, "start_pos": Vector3(-6, 0, 0)}
  ```

## 双输出行为 / Dual-Output Behavior

| 模式 / Mode | 触发 / Trigger | 流程 / Flow |
|---|---|---|
| 视频 / Video | `godot --write-movie out.avi` | 节点依次高亮 → 连线流动动画 → 旁白同步 → 自动退出 |
| 游戏 / Game | `godot` 正常运行 | 点击任意节点 → 显示该节点详情（名称/描述）|

## 运行方式 / How to Run

```bash
# 游戏模式（可交互）/ Game mode (interactive)
godot --path process/workflow_flow

# 视频模式（录制 avi）/ Video mode (record avi)
godot --path process/workflow_flow --write-movie output.avi --fixed-fps 30

# 运行测试 / Run tests
gdunit4-cli -s res://tests/test_main.gd
```

## 约束 / Constraints

- 最多节点数 / Max nodes: 20
- 分辨率 / Resolution: 1080p (1920x1080)
- Godot 4.4 / GDScript 2.0
- 渲染器 / Renderer: gl_compatibility（兼容 headless 录制 / compatible with headless recording）
