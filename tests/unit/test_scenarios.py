"""Scenario-profile planning remains local, explicit, and non-secret."""

from pathlib import Path

import pytest

from aap_demo import scenarios
from aap_demo.core.errors import UsageError


def test_six_scenario_profiles_are_defined() -> None:
    assert set(scenarios.SCENARIOS) == {"demo", "poc", "consulting", "aas", "esd", "education"}


def test_plan_uses_profile_defaults_without_contacting_any_endpoint() -> None:
    plan = scenarios.plan("consulting", [], "sno", "libvirt")
    assert plan["products"] == ["aap", "satellite", "fleet-reporting"]
    assert plan["phase"] == "design"
    assert "credential" in " ".join(plan["limitations"]).lower()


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
    assert intake["credential_requirements"][0]["vault_key"].startswith("aap_demo.scenario.")
    assert "token" not in str(intake).lower()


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
