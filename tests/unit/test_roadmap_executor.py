"""Tests for the hidden local roadmap-executor control contract."""

from __future__ import annotations

import json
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


def test_parse_request_accepts_a_bounded_synthetic_demo_harness() -> None:
    request = roadmap_executor.parse_request(
        ["item=1", "development_fixture=demo", "demo_data=true", "demo_services=aap,ao,grafana"]
    )

    assert request.demo_data is True
    assert request.demo_services == ("aap", "ao", "grafana")
    assert request.synthetic_data is True
    assert request.service_adapters == ("aap", "ao", "grafana")


def test_parse_request_accepts_a_synthetic_harness_for_any_named_scenario() -> None:
    request = roadmap_executor.parse_request(
        ["item=1", "development_fixture=aas", "synthetic_data=true", "service_adapters=aap,ao"]
    )

    assert request.synthetic_data is True
    assert request.service_adapters == ("aap", "ao")


@pytest.mark.parametrize(
    "assignments",
    [
        ["demo_data=true"],
        ["development_fixture=poc", "demo_data=true"],
        ["development_fixture=demo", "demo_services=aap"],
        ["development_fixture=demo", "demo_data=true", "demo_services=unknown"],
        ["synthetic_data=true"],
        ["development_fixture=aas", "service_adapters=aap"],
        ["development_fixture=aas", "synthetic_data=true", "service_adapters=unknown"],
    ],
)
def test_parse_request_rejects_unbounded_or_unknown_demo_harness_requests(
    assignments: list[str],
) -> None:
    with pytest.raises(UsageError):
        roadmap_executor.parse_request(assignments)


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


def test_executor_demo_harness_writes_only_local_synthetic_artifacts(tmp_path: Path) -> None:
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
            ["item=1", "development_fixture=demo", "demo_data=true", "demo_services=aap,ao"]
        ),
        start=root,
    )

    harness = Path(record["demo_harness_path"])
    payload = (harness / "synthetic-demo-data.json").read_text(encoding="utf-8")
    playbook = (harness / "playbooks" / "validate-synthetic-scenario.yml").read_text(
        encoding="utf-8"
    )
    role = (harness / "roles" / "scenario_synthetic_validation" / "tasks" / "main.yml").read_text(
        encoding="utf-8"
    )
    assert record["demo_services"] == ["aap", "ao"]
    assert '"external_actions": false' in payload
    assert '"credential_materialized": false' in payload
    assert '"live_mutation_allowed": false' in payload
    assert "include_role" in playbook
    assert "No AAP, AO, Satellite, Gitea, Grafana, credential, or target changed." in role
    assert len(runner.calls) == 2


def test_executor_scenario_harness_has_explicit_service_adapter_contracts(tmp_path: Path) -> None:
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
            ["item=1", "development_fixture=aas", "synthetic_data=true"]
        ),
        start=root,
    )

    payload_path = Path(record["synthetic_harness_path"]) / "synthetic-aas-data.json"
    payload = json.loads(payload_path.read_text(encoding="utf-8"))
    contracts = {contract["service"]: contract for contract in payload["service_adapter_contracts"]}
    assert payload["scenario"] == "aas"
    assert set(contracts) == {"aap", "ao", "satellite", "gitea", "grafana"}
    for service, contract in contracts.items():
        assert contract["allowed_object_types"] == list(
            roadmap_executor._SERVICE_ADAPTER_CONTRACTS[service]
        )
        assert contract["required_live_gates"] == list(roadmap_executor._SERVICE_ADAPTER_GATES)
        assert contract["credential_materialized"] is False
        assert contract["live_mutation_allowed"] is False


@pytest.mark.parametrize("scenario", ("demo", "poc", "consulting", "aas", "rhis", "education"))
def test_synthetic_harness_renders_every_supported_scenario(tmp_path: Path, scenario: str) -> None:
    harness = roadmap_executor._write_synthetic_scenario_harness(
        tmp_path,
        {
            "request_id": scenario,
            "development_fixture": scenario,
            "demo_data": scenario == "demo",
            "service_adapters": ["aap"],
        },
    )

    payload = json.loads((harness / f"synthetic-{scenario}-data.json").read_text(encoding="utf-8"))
    assert payload["scenario"] == scenario
    assert payload["external_actions"] is False
    assert payload["service_adapter_contracts"][0]["live_mutation_allowed"] is False


def test_human_summary_names_the_generated_demo_harness_path() -> None:
    summary = roadmap_executor._human_summary(
        {
            "actor": "sgallego",
            "item_limit": 1,
            "git_note_ref": roadmap_executor.GIT_NOTE_REF,
            "development_fixture": "demo",
            "development_components": [],
            "demo_data": True,
            "demo_services": ["aap"],
            "synthetic_data": True,
            "service_adapters": ["aap"],
            "synthetic_harness_path": "/tmp/demo-harness",
        }
    )

    assert "Synthetic scenario harness path: /tmp/demo-harness" in summary


def test_find_repository_rejects_an_installed_or_unrelated_directory(tmp_path: Path) -> None:
    with pytest.raises(UsageError, match="source checkout"):
        roadmap_executor.find_repository(tmp_path)


def test_actor_rejects_a_multiline_value_before_writing_audit_text() -> None:
    with pytest.raises(UsageError, match="unsupported characters"):
        roadmap_executor._actor({"USER": "sgallego\nother"})
