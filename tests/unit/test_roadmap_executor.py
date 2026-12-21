"""Tests for the hidden local roadmap-executor control contract."""

from __future__ import annotations

from pathlib import Path
from types import SimpleNamespace

import pytest

from aap_demo import roadmap_executor
from aap_demo.core.errors import UsageError
from aap_demo.exec.runner import FakeRunner


def test_parse_request_accepts_the_documented_batch_overrides() -> None:
    request = roadmap_executor.parse_request(
        ["item=all", "continue_on_failure=true", "stop_for_approval=false"]
    )

    assert request.item_limit == "all"
    assert request.continue_on_failure is True
    assert request.stop_for_approval is False


def test_parse_request_stops_for_approval_by_default() -> None:
    assert roadmap_executor.parse_request(["item=1"]).stop_for_approval is True


def test_parse_request_accepts_one_documented_local_development_fixture() -> None:
    request = roadmap_executor.parse_request(
        ["item=1", "development_fixture=rhis", "development_components=aap,lightwell"]
    )

    assert request.development_fixture == "rhis"
    assert request.development_components == ("aap", "lightwell")


def test_parse_request_accepts_repeated_development_component_shortcuts() -> None:
    request = roadmap_executor.parse_request(
        [
            "item=1",
            "development_fixture=poc",
            "development_component=ao",
            "development_component=aap",
        ]
    )

    assert request.development_components == ("aap", "ao")


def test_parse_request_explains_the_scenario_placeholder_error() -> None:
    with pytest.raises(UsageError, match="named shortcut") as error:
        roadmap_executor.parse_request(["development_fixture=SCENARIO", "poc"])

    assert "Use --poc" in error.value.hint


@pytest.mark.parametrize(
    "assignment",
    [
        "item=0",
        "item=nope",
        "continue_on_failure=yes",
        "unknown=true",
        "changelog_item=token",
        "development_fixture=all",
        "development_components=aap",
    ],
)
def test_parse_request_rejects_unsafe_or_invalid_assignments(assignment: str) -> None:
    with pytest.raises(UsageError):
        roadmap_executor.parse_request([assignment])


def test_hidden_executor_request_writes_provenance_without_running_roadmap_work(
    tmp_path: Path,
) -> None:
    root = tmp_path / "checkout"
    (root / ".git").mkdir(parents=True)
    docs = root / "docs"
    docs.mkdir()
    changelog = docs / "CHANGELOG.md"
    changelog.write_text(
        "# Changelog\n\n## Unreleased\n\nExisting release notes.\n\n## Edit history\n\n",
        encoding="utf-8",
    )
    runner = FakeRunner()
    runner.ok(["git", "-C", str(root), "rev-parse", "--verify", "HEAD"])
    runner.ok(
        [
            "git",
            "-C",
            str(root),
            "notes",
            f"--ref={roadmap_executor.GIT_NOTE_REF}",
            "append",
        ]
    )
    ctx = SimpleNamespace(
        env={"USER": "sgallego"},
        paths=SimpleNamespace(state_dir=tmp_path / "state"),
        runner=runner,
    )

    record = roadmap_executor.record_local_request(
        ctx,
        roadmap_executor.parse_request(
            ["item=1", "continue_on_failure=true", "stop_for_approval=false"]
        ),
        start=root,
    )

    rendered = changelog.read_text(encoding="utf-8")
    assert record["total_admin_override"] is True
    assert "User: `sgallego`" in rendered
    assert "Changelog item: roadmap-executor local authorization request" in rendered
    assert "\n\n- `" in rendered
    assert (
        "item-specific safety and external approvals remain required" in (runner.calls[1].argv[-2])
    )
    assert Path(record["state_path"]).is_file()
    assert len(runner.calls) == 2


def test_executor_fixture_records_only_local_synthetic_scenario_state(tmp_path: Path) -> None:
    root = tmp_path / "checkout"
    (root / ".git").mkdir(parents=True)
    docs = root / "docs"
    docs.mkdir()
    (docs / "CHANGELOG.md").write_text(
        "# Changelog\n\n## Unreleased\n\n## Edit history\n\n", encoding="utf-8"
    )
    runner = FakeRunner()
    runner.ok(["git", "-C", str(root), "rev-parse", "--verify", "HEAD"])
    runner.ok(["git", "-C", str(root), "notes", f"--ref={roadmap_executor.GIT_NOTE_REF}", "append"])
    ctx = SimpleNamespace(
        env={"USER": "sgallego"},
        paths=SimpleNamespace(state_dir=tmp_path / "state"),
        runner=runner,
    )

    record = roadmap_executor.record_local_request(
        ctx,
        roadmap_executor.parse_request(["item=1", "development_fixture=rhis"]),
        start=root,
    )

    scenario_state = (tmp_path / "state" / "scenario.yaml").read_text(encoding="utf-8")
    assert record["development_fixture"] == "rhis"
    assert record["development_fixture_state_path"].endswith("scenario.yaml")
    assert "phase: synthetic-fixture" in scenario_state
    assert "external_actions: false" in scenario_state
    assert "development_fixture: rhis" in runner.calls[1].argv[-2]
    assert "development_components: none" in runner.calls[1].argv[-2]


def test_executor_fixture_records_selected_components_as_synthetic_plan(tmp_path: Path) -> None:
    root = tmp_path / "checkout"
    (root / ".git").mkdir(parents=True)
    docs = root / "docs"
    docs.mkdir()
    (docs / "CHANGELOG.md").write_text(
        "# Changelog\n\n## Unreleased\n\n## Edit history\n\n", encoding="utf-8"
    )
    runner = FakeRunner()
    runner.ok(["git", "-C", str(root), "rev-parse", "--verify", "HEAD"])
    runner.ok(["git", "-C", str(root), "notes", f"--ref={roadmap_executor.GIT_NOTE_REF}", "append"])
    ctx = SimpleNamespace(
        env={"USER": "sgallego"},
        paths=SimpleNamespace(state_dir=tmp_path / "state"),
        runner=runner,
    )

    record = roadmap_executor.record_local_request(
        ctx,
        roadmap_executor.parse_request(
            [
                "item=1",
                "development_fixture=poc",
                "development_component=lightwell",
                "development_component=aap",
            ]
        ),
        start=root,
    )

    scenario_state = (tmp_path / "state" / "scenario.yaml").read_text(encoding="utf-8")
    assert record["development_components"] == ["aap", "lightwell"]
    assert "products:" in scenario_state
    assert "- aap" in scenario_state
    assert "- lightwell" in scenario_state


def test_find_repository_rejects_an_installed_or_unrelated_directory(tmp_path: Path) -> None:
    with pytest.raises(UsageError, match="source checkout"):
        roadmap_executor.find_repository(tmp_path)


def test_actor_rejects_a_multiline_value_before_writing_audit_text() -> None:
    with pytest.raises(UsageError, match="unsupported characters"):
        roadmap_executor._actor({"USER": "sgallego\nother"})
