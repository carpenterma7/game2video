"""
test_sdk_models - SDK 数据模型测试 / SDK data model tests

测试覆盖 / Test coverage:
    - GenerateRequest 默认值与自定义 / defaults & custom values
    - GenerateResult 构造 / construction
    - ProgressEvent / RenderStatus
    - Project / Asset / Template
    - 异常类层次与退出码 / Exception hierarchy & exit codes
"""

import pytest
from pydantic import ValidationError

from game2video.models import (
    GenerateRequest, GenerateResult, ProgressEvent,
)
from game2video.exceptions import (
    Game2VideoError, ConfigError, LLMError, GodotError, TimeoutError,
    NetworkError, AssetError, TemplateError, CancelledError, from_exception,
)


# ============================================================================
# GenerateRequest 测试 / GenerateRequest Tests
# ============================================================================

class TestGenerateRequest:
    """生成请求测试 / Generate request tests"""

    def test_minimal_request(self):
        """最小请求（仅 prompt）/ Minimal request (prompt only)"""
        req = GenerateRequest(prompt="太阳系")
        assert req.prompt == "太阳系"
        assert req.template_id is None
        assert req.output_modes == ["video", "game"]
        assert req.resolution == "1080p"
        assert req.fps == 30
        assert req.dry_run is False

    def test_custom_values(self):
        """自定义值 / Custom values"""
        req = GenerateRequest(
            prompt="solar system",
            template_id="education/solar_system",
            output_modes=["video"],
            resolution="4k",
            fps=60,
            duration=30,
            name="my-project",
            dry_run=True,
        )
        assert req.output_modes == ["video"]
        assert req.resolution == "4k"
        assert req.dry_run is True

    def test_invalid_resolution(self):
        """无效分辨率被拒绝 / Invalid resolution rejected"""
        with pytest.raises(ValidationError):
            GenerateRequest(prompt="x", resolution="8k")

    def test_invalid_output_mode(self):
        """无效输出模式被拒绝 / Invalid output mode rejected"""
        with pytest.raises(ValidationError):
            GenerateRequest(prompt="x", output_modes=["audio"])


# ============================================================================
# GenerateResult 测试 / GenerateResult Tests
# ============================================================================

class TestGenerateResult:
    """生成结果测试 / Generate result tests"""

    def test_minimal_result(self):
        """最小结果 / Minimal result"""
        r = GenerateResult(
            project_id="p1", render_id="r1",
            content_graph={"title": "test"},
        )
        assert r.project_id == "p1"
        assert r.video_path is None
        assert r.cost_cny == 0.0
        assert r.tokens == {"input": 0, "output": 0}

    def test_full_result(self):
        """完整结果 / Full result"""
        r = GenerateResult(
            project_id="p1", render_id="r1",
            video_path="/out/video.mp4",
            game_path="/out/game/",
            content_graph={"title": "test"},
            cost_cny=1.25,
            tokens={"input": 1000, "output": 500},
            duration_seconds=120.5,
        )
        assert r.video_path == "/out/video.mp4"
        assert r.cost_cny == 1.25


# ============================================================================
# ProgressEvent 测试 / ProgressEvent Tests
# ============================================================================

class TestProgressEvent:
    """进度事件测试 / Progress event tests"""

    def test_basic_event(self):
        """基础事件 / Basic event"""
        evt = ProgressEvent(stage="agent", progress=0.5, message="生成中")
        assert evt.stage == "agent"
        assert evt.progress == 0.5
        assert evt.detail is None

    def test_done_event(self):
        """完成事件 / Done event"""
        evt = ProgressEvent(stage="done", progress=1.0, message="完成")
        assert evt.stage == "done"

    def test_invalid_stage(self):
        """无效阶段被拒绝 / Invalid stage rejected"""
        with pytest.raises(ValidationError):
            ProgressEvent(stage="invalid", progress=0.5, message="x")


# ============================================================================
# 异常类测试 / Exception Tests
# ============================================================================

class TestExceptions:
    """异常体系测试 / Exception hierarchy tests"""

    def test_exit_codes(self):
        """各异常退出码正确 / Exit codes correct"""
        assert Game2VideoError().exit_code == 1
        assert ConfigError().exit_code == 2
        assert LLMError().exit_code == 3
        assert GodotError().exit_code == 4
        assert TimeoutError().exit_code == 5
        assert AssetError().exit_code == 6
        assert TemplateError().exit_code == 7
        assert NetworkError().exit_code == 8
        assert CancelledError().exit_code == 9

    def test_inheritance(self):
        """所有异常继承基类 / All inherit from base"""
        assert issubclass(ConfigError, Game2VideoError)
        assert issubclass(LLMError, Game2VideoError)
        assert issubclass(GodotError, Game2VideoError)

    def test_detail(self):
        """异常详情 / Exception detail"""
        e = LLMError(detail="API key invalid")
        assert "API key invalid" in str(e)

    def test_from_exception_passthrough(self):
        """已是 Game2VideoError 则直接返回 / Pass through if already Game2VideoError"""
        original = ConfigError(detail="test")
        result = from_exception(original)
        assert result is original

    def test_from_exception_network(self):
        """网络异常转换 / Network exception conversion"""
        # 使用内置 ConnectionError（类名匹配 from_exception 的判断）
        # Use built-in ConnectionError (class name matches from_exception logic)
        result = from_exception(ConnectionError("timeout"))
        assert isinstance(result, NetworkError)
        assert "timeout" in result.detail

    def test_from_exception_generic(self):
        """普通异常转通用错误 / Generic exception to generic error"""
        result = from_exception(RuntimeError("boom"))
        assert isinstance(result, Game2VideoError)
        assert "boom" in result.detail
