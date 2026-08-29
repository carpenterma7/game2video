"""
test_content_graph - 内容图谱数据模型测试 / Content Graph schema tests

测试覆盖 / Test coverage:
    - 有效图谱创建与字段 / valid graph creation & fields
    - 校验逻辑：空场景、零时长 / validation: empty scenes, zero duration
    - JSON 序列化往返 / JSON round-trip
    - 辅助方法：get_all_actions / get_narration_texts
"""

import pytest
from pydantic import ValidationError

from core_engine.schemas.content_graph import (
    ContentGraph, Scene, Vec3, CameraSpec, Action,
)


# ============================================================================
# 测试夹具 / Test Fixtures
# ============================================================================

@pytest.fixture
def sample_scene():
    """示例场景 / Sample scene"""
    return Scene(
        id="s1",
        name="内行星 / Inner Planets",
        duration=15.0,
        camera=CameraSpec(mode="orbit", target="sun"),
        actions=[
            Action(skill="camera_orbit", params={"target": "sun"}, start_time=0, duration=15),
            Action(skill="show_subtitle", params={"text": "Mercury"}, start_time=2),
        ],
        narration="水星和金星 / Mercury and Venus",
    )


@pytest.fixture
def sample_graph(sample_scene):
    """示例内容图谱 / Sample content graph"""
    return ContentGraph(
        title="太阳系 / Solar System",
        description="行星运行科普 / Planet motion",
        template="education/solar_system",
        scenes=[sample_scene],
        total_duration=15.0,
        output_modes=["video", "game"],
    )


# ============================================================================
# 基础类型测试 / Basic Types Tests
# ============================================================================

class TestVec3:
    """Vec3 测试 / Vec3 tests"""

    def test_default_values(self):
        """默认值为 0 / Default values are 0"""
        v = Vec3()
        assert v.x == 0.0 and v.y == 0.0 and v.z == 0.0

    def test_custom_values(self):
        """自定义值 / Custom values"""
        v = Vec3(x=1.5, y=2.5, z=3.5)
        assert v.x == 1.5 and v.y == 2.5 and v.z == 3.5


class TestAction:
    """Action 测试 / Action tests"""

    def test_minimal_action(self):
        """最小动作（仅 skill）/ Minimal action (skill only)"""
        a = Action(skill="wait")
        assert a.skill == "wait"
        assert a.params == {}
        assert a.start_time == 0.0
        assert a.duration == 0.0

    def test_full_action(self):
        """完整动作 / Full action"""
        a = Action(
            skill="spawn_character",
            params={"id": "hero", "pos": [0, 0, 0]},
            start_time=5.0,
            duration=2.0,
        )
        assert a.params["id"] == "hero"
        assert a.start_time == 5.0


# ============================================================================
# Scene 测试 / Scene Tests
# ============================================================================

class TestScene:
    """场景测试 / Scene tests"""

    def test_valid_scene(self, sample_scene):
        """有效场景 / Valid scene"""
        assert sample_scene.id == "s1"
        assert sample_scene.duration == 15.0
        assert len(sample_scene.actions) == 2

    def test_zero_duration_rejected(self):
        """零时长被拒绝 / Zero duration rejected"""
        with pytest.raises(ValidationError):
            Scene(id="s1", name="s1", duration=0, camera=CameraSpec(mode="follow"))

    def test_negative_duration_rejected(self):
        """负时长被拒绝 / Negative duration rejected"""
        with pytest.raises(ValidationError):
            Scene(id="s1", name="s1", duration=-5, camera=CameraSpec(mode="follow"))


# ============================================================================
# ContentGraph 测试 / ContentGraph Tests
# ============================================================================

class TestContentGraph:
    """内容图谱测试 / Content graph tests"""

    def test_valid_graph(self, sample_graph):
        """有效图谱 / Valid graph"""
        assert sample_graph.title == "太阳系 / Solar System"
        assert len(sample_graph.scenes) == 1
        assert sample_graph.total_duration == 15.0

    def test_empty_scenes_rejected(self):
        """空场景列表被拒绝 / Empty scenes rejected"""
        with pytest.raises(ValidationError):
            ContentGraph(title="t", scenes=[], total_duration=10)

    def test_zero_total_duration_rejected(self, sample_scene):
        """零总时长被拒绝 / Zero total duration rejected"""
        with pytest.raises(ValidationError):
            ContentGraph(title="t", scenes=[sample_scene], total_duration=0)

    def test_default_output_modes(self, sample_scene):
        """默认输出模式为 video+game / Default output modes"""
        graph = ContentGraph(title="t", scenes=[sample_scene], total_duration=10)
        assert graph.output_modes == ["video", "game"]

    def test_json_round_trip(self, sample_graph):
        """JSON 序列化往返 / JSON round-trip"""
        json_str = sample_graph.model_dump_json()
        graph2 = ContentGraph.model_validate_json(json_str)
        assert graph2.title == sample_graph.title
        assert len(graph2.scenes) == len(sample_graph.scenes)
        assert graph2.scenes[0].actions[0].skill == "camera_orbit"


# ============================================================================
# 辅助方法测试 / Helper Methods Tests
# ============================================================================

class TestContentGraphHelpers:
    """内容图谱辅助方法测试 / Content graph helper methods tests"""

    def test_get_all_actions(self):
        """获取所有动作（展平+排序）/ Get all actions (flattened & sorted)"""
        graph = ContentGraph(
            title="t",
            scenes=[
                Scene(
                    id="s1", name="s1", duration=10,
                    camera=CameraSpec(mode="follow"),
                    actions=[
                        Action(skill="a2", start_time=5),
                        Action(skill="a1", start_time=0),
                    ],
                ),
                Scene(
                    id="s2", name="s2", duration=10,
                    camera=CameraSpec(mode="follow"),
                    actions=[Action(skill="a3", start_time=3)],
                ),
            ],
            total_duration=20,
        )
        actions = graph.get_all_actions()
        assert len(actions) == 3
        # 按开始时间排序 / sorted by start_time
        assert actions[0].skill == "a1"  # start_time=0
        assert actions[1].skill == "a3"  # start_time=3
        assert actions[2].skill == "a2"  # start_time=5

    def test_get_narration_texts(self):
        """获取旁白文本 / Get narration texts"""
        graph = ContentGraph(
            title="t",
            scenes=[
                Scene(id="s1", name="s1", duration=5, camera=CameraSpec(mode="follow"),
                      narration="旁白1 / narration 1"),
                Scene(id="s2", name="s2", duration=5, camera=CameraSpec(mode="follow"),
                      narration=None),  # 无旁白 / no narration
                Scene(id="s3", name="s3", duration=5, camera=CameraSpec(mode="follow"),
                      narration="旁白3 / narration 3"),
            ],
            total_duration=15,
        )
        narrations = graph.get_narration_texts()
        assert len(narrations) == 2  # 跳过无旁白的场景 / skips scene without narration
        assert narrations[0] == ("s1", "旁白1 / narration 1")
        assert narrations[1] == ("s3", "旁白3 / narration 3")
