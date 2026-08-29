"""
game2video.cli - 命令行接口 / Command Line Interface

基于 Typer 框架实现的 g2v 命令行工具。
The g2v command line tool built with Typer framework.

模块结构 / Module structure:
    - main.py:     Typer 应用入口 + 全局回调 + 命令注册 / App entry + global callback
    - utils.py:    共享工具（输出格式化、错误处理）/ Shared utilities
    - generate.py: generate / batch 命令（核心）/ generate & batch commands
    - config.py:   config 命令（配置管理）/ config commands
    - llm.py:      llm 命令（Provider 管理）/ llm commands
    - project.py:  project 命令（项目管理）/ project commands
    - render.py:   render 命令（渲染任务）/ render commands
    - asset.py:    asset 命令（资产库）/ asset commands
    - template.py: template 命令（模板）/ template commands
    - serve.py:    serve 命令（启动 HTTP 服务）/ serve command
    - doctor.py:   doctor / version 命令（诊断）/ doctor & version commands
"""

from .main import app

__all__ = ["app"]
