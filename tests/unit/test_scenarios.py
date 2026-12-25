"""Scenario-profile planning remains local, explicit, and non-secret."""

import os
from datetime import datetime, timedelta, timezone
from pathlib import Path

import pytest

from aap_demo import scenarios
from aap_demo.core.errors import UsageError


def test_six_scenario_profiles_are_defined_and_distinct() -> None:
    assert set(scenarios.SCENARIOS) == {"demo", "poc", "consulting", "aas", "esd", "education"}
    purposes = {profile["purpose"] for profile in scenarios.SCENARIOS.values()}
    differentiators = {profile["differentiator"] for profile in scenarios.SCENARIOS.values()}
    assert len(purposes) == len(scenarios.SCENARIOS)
    assert len(differentiators) == len(scenarios.SCENARIOS)
    for profile in scenarios.SCENARIOS.values():
        assert len(profile["capabilities"]) == 3
        assert len(set(profile["capabilities"])) == 3
    assert "rhis" in scenarios.public_scenario_names()
    assert "esd" not in scenarios.public_scenario_names()


def test_rhis_public_name_resolves_to_the_stable_scenario_state_key() -> None:
    description = scenarios.describe("rhis")
    plan = scenarios.plan("rhis", [], "microshift", "auto")
    assert description["scenario"] == "rhis"
    assert description["profile"]["name"] == "RHIS — Red Hat Infrastructure Standard"
    assert plan["scenario"] == "esd"


def test_describe_returns_safe_profile_guidance_without_contacting_a_target() -> None:
    description = scenarios.describe("esd")
    assert description["scenario"] == "esd"
    assert "catalog-driven" in description["profile"]["purpose"]
    assert description["commands"]["plan"] == "aap-demo scenario plan --scenario esd"
    assert "do not create infrastructure" in description["boundary"]


def test_workspace_summary_is_local_only_and_blocks_operational_stages() -> None:
    workspace = scenarios.workspace_summary("poc")
    assert workspace["external_actions"] is False
    assert workspace["lifecycle"][0] == {"id": "plan", "label": "Plan", "state": "complete"}
    assert {item["id"] for item in workspace["readiness"]} == {
        "profile",
        "action-adapter",
        "evidence",
    }
    action_adapter = next(item for item in workspace["readiness"] if item["id"] == "action-adapter")
    assert action_adapter["state"] == "blocked"


def test_roadmap_approval_is_exact_scoped_and_expires() -> None:
    now = datetime.now(timezone.utc).replace(microsecond=0)
    expires_at = now + timedelta(hours=24)
    record = scenarios.create_approval("RM-AUTO-01", "esd", "local", "approved", now=now)
    assert record["expires_at"] == expires_at.isoformat().replace("+00:00", "Z")
    assert scenarios.approval_is_current(record, "RM-AUTO-01", "esd", "local", now=now)
    assert not scenarios.approval_is_current(record, "RM-AUTO-01", "poc", "local", now=now)
    assert not scenarios.approval_is_current(
        record, "RM-AUTO-01", "esd", "local", now=now + timedelta(hours=24)
    )
    entries = scenarios.approval_vault_entries(record)
    assert "aap_demo.approvals.rm_auto_01.expires_at" in entries
    restored = scenarios.approval_from_vault_entries("RM-AUTO-01", entries)
    evidence = scenarios.approval_evidence(restored, "RM-AUTO-01", "esd", "local", now=now)
    assert evidence == {
        "roadmap_id": "RM-AUTO-01",
        "scenario": "esd",
        "boundary": "local",
        "approved": True,
        "expires_at": expires_at.isoformat().replace("+00:00", "Z"),
        "external_actions": False,
    }


@pytest.mark.parametrize(
    ("roadmap_id", "scenario", "boundary", "decision"),
    [
        ("RM-UNKNOWN", "esd", "local", "approved"),
        ("RM-AUTO-01", "esd", "live", "approved"),
        ("RM-AUTO-01", "esd", "local", "all"),
        ("RM-AUTO-01", "esd", "local", "disapproved"),
    ],
)
def test_roadmap_approval_rejects_unknown_broad_or_nonaffirmative_values(
    roadmap_id: str, scenario: str, boundary: str, decision: str
) -> None:
    with pytest.raises(UsageError):
        scenarios.create_approval(roadmap_id, scenario, boundary, decision)


def test_roadmap_approval_rejects_missing_or_tampered_vault_entries() -> None:
    record = scenarios.create_approval("RM-AUTO-01", "esd", "local", "approved")
    entries = scenarios.approval_vault_entries(record)
    entries.pop("aap_demo.approvals.rm_auto_01.decision")
    with pytest.raises(UsageError, match="missing or malformed"):
        scenarios.approval_from_vault_entries("RM-AUTO-01", entries)


def test_plan_uses_profile_defaults_without_contacting_any_endpoint() -> None:
    plan = scenarios.plan("consulting", [], "sno", "libvirt")
    assert plan["products"] == ["aap", "satellite", "fleet-reporting"]
    assert plan["phase"] == "design"
    assert "credential" in " ".join(plan["limitations"]).lower()


def test_fixture_plan_is_deterministic_non_secret_and_cannot_run_an_action() -> None:
    fixture = scenarios.fixture_plan("rhis")
    assert fixture["scenario"] == "esd"
    assert fixture["phase"] == "synthetic-fixture"
    assert fixture["fixture"]["target_boundary"] == "local-simulated-only"
    assert fixture["fixture"]["data_classification"] == "synthetic-non-secret"
    assert fixture["fixture"]["external_actions"] is False
    assert "vault_key" not in str(fixture)


def test_fixture_plan_accepts_only_known_synthetic_component_choices() -> None:
    fixture = scenarios.fixture_plan("poc", ["lightwell", "aap"])

    assert fixture["products"] == ["aap", "lightwell"]
    assert fixture["fixture"]["external_actions"] is False


def test_fixture_plan_for_all_profiles_is_output_only() -> None:
    fixture = scenarios.fixture_plan("all")
    assert fixture["external_actions"] is False
    assert len(fixture["profiles"]) == len(scenarios.SCENARIOS)


def test_workspace_summary_makes_a_recorded_fixture_ready_for_local_validation() -> None:
    workspace = scenarios.workspace_summary("rhis", "synthetic-fixture")

    assert workspace["phase"] == "synthetic-fixture"
    assert workspace["lifecycle"][1]["state"] == "ready"
    assert "run scenario test" in workspace["readiness"][0]["detail"]
    assert workspace["external_actions"] is False


def test_each_public_scenario_has_a_stable_distinct_dashboard_port() -> None:
    ports = {name: scenarios.dashboard_port(name) for name in scenarios.public_scenario_names()}

    assert ports["poc"] == 8766
    assert ports["rhis"] == 8769
    assert len(set(ports.values())) == len(ports)


def test_plan_rejects_unknown_products() -> None:
    with pytest.raises(UsageError, match="unknown scenario product"):
        scenarios.plan("demo", ["aap,not-a-product"], "microshift", "auto")


def test_state_is_private_and_does_not_use_the_config_directory(tmp_path: Path) -> None:
    class Paths:
        state_dir = tmp_path / "state"

    class Context:
        paths = Paths()

    path = scenarios.write_state(Context(), scenarios.plan("demo", [], "microshift", "auto"))
    assert path == tmp_path / "state" / "scenario.yaml"
    if os.name != "nt":
        assert path.stat().st_mode & 0o777 == 0o600


def test_update_records_only_safe_requested_intent() -> None:
    updated = scenarios.update_plan(
        scenarios.plan("consulting", [], "sno", "libvirt"),
        add_products=["ao"],
        remove_products=[],
        add_nodes=["lab-node-1.example.test"],
        add_git=["https://git.example.test/platform/ops.git"],
        git_auth="ssh",
    )
    assert updated["phase"] == "automation-profile"
    assert updated["requested"]["external_actions"] is False
    assert updated["requested"]["git_repositories"] == [
        {"url": "https://git.example.test/platform/ops.git", "auth_reference": "ssh"}
    ]


@pytest.mark.parametrize(
    "reference",
    [
        "https://" + "invalid-user" + ":" + "invalid-credential" + "@git.example.test/ops.git",
        "https://git.example.test/ops.git?token=x",
    ],
)
def test_update_rejects_secret_bearing_git_references(reference: str) -> None:
    with pytest.raises(UsageError, match="must not embed"):
        scenarios.update_plan(
            scenarios.plan("consulting", [], "sno", "libvirt"),
            add_products=[],
            remove_products=[],
            add_nodes=[],
            add_git=[reference],
            git_auth="token",
        )


def test_interactive_intake_records_only_safe_references() -> None:
    answers = iter(
        [
            "consulting",
            "sno",
            "libvirt",
            "aap,satellite",
            "canary-1.example.test",
            "https://git.example.test/platform/ops.git",
            "ssh",
            "https://telemetry.example.test",
            "aap,ao",
            "slack,email",
            "yes",
            "CHG-123",
            "2026-12-15 19:00 MST",
            "snapshot-123",
        ]
    )
    intake = scenarios.interactive_plan(lambda _prompt: next(answers))
    assert intake["phase"] == "interactive-intake"
    assert intake["requested"]["external_actions"] is False
    assert intake["requested"]["vpn_requested"] is True
    assert intake["requested"]["credential_consumers"] == ["aap", "ao"]
    assert intake["intake_schema_version"] == 2
    assert intake["credential_requirements"][0]["vault_key"].startswith("aap_demo.scenario.")
    assert "token" not in str(intake).lower()


def test_interactive_intake_accepts_numbered_single_and_multi_select_answers() -> None:
    answers = iter(
        [
            "5",  # rhis
            "3",  # ocp
            "2",  # aws
            "1,4",  # aap, fleet-reporting
            "",
            "",
            "",
            "1,3",  # aap, satellite
            "2,4",  # mattermost, slack
            "1",  # yes
            "CHG-456",
            "2026-12-16 19:00 MST",
            "snapshot-456",
        ]
    )

    intake = scenarios.interactive_plan(lambda _prompt: next(answers))

    assert intake["scenario"] == "esd"
    assert intake["openshift"] == "ocp"
    assert intake["platform"] == "aws"
    assert intake["products"] == ["aap", "fleet-reporting"]
    assert intake["requested"]["credential_consumers"] == ["aap", "satellite"]
    assert intake["requested"]["notification_channels"] == ["mattermost", "slack"]
    assert intake["requested"]["vpn_requested"] is True


def test_multi_select_rejects_unrecognized_answer() -> None:
    with pytest.raises(UsageError, match="products must use"):
        scenarios._multi_select(lambda _prompt: "unapproved", "Products", ("aap",))


def test_vault_reference_state_keeps_prompted_values_out_of_local_state() -> None:
    data = scenarios.plan("demo", ["aap"], "microshift", "auto")
    data["requested"] = {"nodes": ["node.example.test"], "external_actions": False}
    data["approval"] = {
        "change_id": "CHG-1",
        "maintenance_window": "now",
        "rollback_reference": "snap",
    }
    state = scenarios.vault_reference_state(data)
    assert state["vault_keys"]
    assert "CHG-1" not in str(state)
    assert "node.example.test" not in str(state)


def test_binding_plan_is_redacted_and_requires_one_intake_namespace() -> None:
    state = {
        "vault_keys": [
            "aap_demo.scenario.consulting.intake.scenario",
            "aap_demo.scenario.consulting.intake.change_id",
        ]
    }
    plan = scenarios.binding_plan(state)
    assert plan["scenario"] == "consulting"
    assert plan["mode"] == "redacted-binding-plan"
    assert all("credential_references" in item for item in plan["bindings"])
