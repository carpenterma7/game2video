"""
test_cli - CLI 命令测试 / CLI command tests

测试覆盖 / Test coverage:
    - g2v --help 显示所有命令 / shows all commands
    - g2v version 版本信息 / version info
    - g2v llm list Provider 列表 / provider list
    - g2v config get/set 配置读写 / config read/write
    - g2v doctor 环境诊断 / environment diagnosis
    - --format json JSON 输出 / JSON output
    - --lang en 英文输出 / English output
"""

from typer.testing import CliRunner

from game2video.cli.main import app

runner = CliRunner()


# ============================================================================
# 基础命令测试 / Basic Command Tests
# ============================================================================

class TestCLIHelp:
    """CLI 帮助测试 / CLI help tests"""

    def test_help_shows_all_commands(self):
        """--help 显示所有命令 / --help shows all commands"""
        result = runner.invoke(app, ["--help"])
        assert result.exit_code == 0
        # 检查所有命令都在 / Check all commands present
        for cmd in ["generate", "batch", "config", "llm", "project",
                     "render", "asset", "template", "serve", "doctor", "version"]:
            assert cmd in result.stdout, f"命令 / command '{cmd}' not in help output"

    def test_no_args_shows_help(self):
        """无参数显示帮助 / No args shows help"""
        result = runner.invoke(app, [])
        # no_args_is_help=True 时退出码非 0 / non-zero exit when no_args_is_help
        assert result.exit_code != 0


class TestVersion:
    """版本命令测试 / Version command tests"""

    def test_version_text(self):
        """version 命令（text 模式）/ version command (text mode)"""
        result = runner.invoke(app, ["version"])
        assert result.exit_code == 0
        assert "game2video" in result.stdout
        assert "0.1.0" in result.stdout

    def test_version_json(self):
        """version 命令（JSON 模式）/ version command (JSON mode)"""
        result = runner.invoke(app, ["--format", "json", "version"])
        assert result.exit_code == 0
        import json
        data = json.loads(result.stdout)
        assert data["game2video"] == "0.1.0"


# ============================================================================
# LLM 命令测试 / LLM Command Tests
# ============================================================================

class TestLLMCommands:
    """LLM 命令测试 / LLM command tests"""

    def test_llm_list(self):
        """llm list 显示 Provider 表格 / llm list shows provider table"""
        result = runner.invoke(app, ["llm", "list"])
        assert result.exit_code == 0
        # 应包含 4 个 Provider / Should contain 4 providers
        for p in ["glm", "deepseek", "claude", "ollama"]:
            assert p in result.stdout

    def test_llm_list_json(self):
        """llm list JSON 输出 / llm list JSON output"""
        result = runner.invoke(app, ["--format", "json", "llm", "list"])
        assert result.exit_code == 0
        import json
        data = json.loads(result.stdout)
        assert isinstance(data, list)
        # 中文：Provider 数量已扩展到 16+，用 >= 4 容忍增长
        # English: Provider count expanded to 16+, use >= 4 to tolerate growth
        assert len(data) >= 4
        # glm 应是激活的 / glm should be active
        glm = [p for p in data if p["name"] == "glm"][0]
        assert glm["is_active"] is True


# ============================================================================
# Config 命令测试 / Config Command Tests
# ============================================================================

class TestConfigCommands:
    """配置命令测试 / Config command tests"""

    def test_config_path(self):
        """config path 显示路径 / config path shows path"""
        result = runner.invoke(app, ["config", "path"])
        assert result.exit_code == 0
        assert "config" in result.stdout.lower()

    def test_config_list(self):
        """config list 列出配置 / config list shows config"""
        result = runner.invoke(app, ["config", "list"])
        assert result.exit_code == 0
        assert "llm" in result.stdout

    def test_config_list_json(self):
        """config list JSON 输出 / config list JSON output"""
        result = runner.invoke(app, ["--format", "json", "config", "list"])
        assert result.exit_code == 0
        import json
        data = json.loads(result.stdout)
        assert "llm" in data
        assert "providers" in data["llm"]

    def test_config_get(self):
        """config get 读取值 / config get reads value"""
        result = runner.invoke(app, ["config", "get", "llm.provider"])
        assert result.exit_code == 0
        assert "glm" in result.stdout


# ============================================================================
# Doctor 命令测试 / Doctor Command Tests
# ============================================================================

class TestDoctor:
    """诊断命令测试 / Doctor command tests"""

    def test_doctor_runs(self):
        """doctor 命令可运行 / doctor command runs"""
        result = runner.invoke(app, ["doctor"])
        # 部分检查可能失败（无 Godot/Key），但命令本身应完成
        # Some checks may fail (no Godot/Key), but command should complete
        assert "Python" in result.stdout or "Python" in result.output

    def test_doctor_json(self):
        """doctor JSON 输出 / doctor JSON output"""
        result = runner.invoke(app, ["--format", "json", "doctor"])
        assert result.exit_code == 0
        import json
        # JSON 输出在 stdout / JSON output in stdout
        data = json.loads(result.stdout)
        assert isinstance(data, list)
        assert len(data) > 0


# ============================================================================
# 国际化测试 / i18n Tests
# ============================================================================

class TestI18n:
    """国际化输出测试 / i18n output tests"""

    def test_lang_option_accepted(self):
        """--lang 选项被接受 / --lang option accepted"""
        result = runner.invoke(app, ["--lang", "en", "version"])
        assert result.exit_code == 0
