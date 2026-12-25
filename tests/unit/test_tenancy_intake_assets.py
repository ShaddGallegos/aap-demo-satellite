"""The TENANCY intake remains a safe, importable planning boundary."""

from __future__ import annotations

import json
from pathlib import Path

import yaml

ROOT = Path(__file__).resolve().parents[2]
TENANCY = ROOT / "tenancy"


def test_tenancy_assets_are_present_and_parseable() -> None:
    survey = json.loads(
        (TENANCY / "aap" / "tenancy-intake-survey.json").read_text(encoding="utf-8")
    )
    workflow = json.loads((TENANCY / "ao" / "tenancy-intake.json").read_text(encoding="utf-8"))
    playbook = yaml.safe_load(
        (TENANCY / "ansible" / "playbooks" / "tenancy-intake.yml").read_text(encoding="utf-8")
    )
    defaults = yaml.safe_load(
        (TENANCY / "ansible" / "roles" / "tenancy_intake" / "defaults" / "main.yml").read_text(
            encoding="utf-8"
        )
    )

    assert survey["name"] == "TENANCY | Validate intake"
    assert survey["survey_enabled"] is True
    assert workflow["name"] == "TENANCY | Intake and contract review"
    assert playbook[0]["hosts"] == "localhost"
    assert defaults["tenancy_mode"] == "plan"
    assert defaults["tenancy_external_actions"] is False


def test_tenancy_survey_is_complete_and_does_not_collect_secrets() -> None:
    survey = json.loads(
        (TENANCY / "aap" / "tenancy-intake-survey.json").read_text(encoding="utf-8")
    )
    variables = {question["variable"] for question in survey["spec"]}

    assert variables == {
        "tenancy_request_kind",
        "tenancy_identifier",
        "tenancy_display_name",
        "tenancy_scenario",
        "tenancy_data_classification",
        "tenancy_retention_days",
        "tenancy_identity_source_reference",
        "tenancy_rbac_matrix_reference",
        "tenancy_data_lifecycle_reference",
        "tenancy_support_boundary_reference",
        "tenancy_administrator_identity_reference",
        "tenancy_administrator_role",
        "tenancy_change_reference",
        "tenancy_acknowledged",
    }
    forbidden = {"password", "token", "secret", "private_key", "ssh_key", "credential"}
    assert not forbidden.intersection(variables)
    acknowledgement = next(
        question for question in survey["spec"] if question["variable"] == "tenancy_acknowledged"
    )
    assert "do not create a tenant" in acknowledgement["choices"]


def test_tenancy_role_is_validation_only_and_redacts_identifier() -> None:
    tasks = (TENANCY / "ansible" / "roles" / "tenancy_intake" / "tasks" / "main.yml").read_text(
        encoding="utf-8"
    )

    assert "validated-plan-only" in tasks
    assert "request_fingerprint" in tasks
    assert "tenancy_identifier | hash('sha256')" in tasks
    assert "tenancy_display_name is not regex" in tasks
    assert "tenant_administrator_required: true" in tasks
    assert "tenancy_administrator_role in tenancy_allowed_administrator_roles" in tasks
    assert "tenancy_administrator_identity_reference is not search('@')" in tasks
    for unsafe_task in (
        "ansible.builtin.command",
        "ansible.builtin.shell",
        "ansible.builtin.uri",
        "ansible.builtin.user",
        "ansible.builtin.file",
    ):
        assert unsafe_task not in tasks
    assert "no_log: true" in tasks


def test_tenancy_ao_flow_requires_manual_trigger_and_review_without_provisioning() -> None:
    workflow = json.loads((TENANCY / "ao" / "tenancy-intake.json").read_text(encoding="utf-8"))
    nodes = {node["id"]: node for node in workflow["nodes"]}

    assert workflow["triggers"][0]["type"] == "manual_trigger"
    assert (
        nodes["validate_tenancy_intake"]["parameters"]["job_template_name"]
        == "TENANCY | Validate intake"
    )
    assert nodes["approve_tenancy_contract_review"]["type"] == "approval"
    assert (
        "No tenant or service was created"
        in nodes["record_approved_boundary"]["parameters"]["code"]
    )
