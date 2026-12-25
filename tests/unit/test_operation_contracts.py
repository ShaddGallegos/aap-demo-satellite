"""Non-live decision-contract validation boundaries."""

from __future__ import annotations

import copy
import json
from pathlib import Path

import pytest

from aap_demo import operation_contracts as contracts
from aap_demo.core.errors import UsageError


def test_every_fixture_is_complete_non_secret_and_non_executing() -> None:
    for kind in contracts.names():
        fixture = contracts.fixture(kind)
        definition = contracts.describe(kind)

        assert contracts.validate(fixture, kind) == fixture
        assert fixture["external_actions"] is False
        assert fixture["kind"] == kind
        assert definition["renderers"] == ["cli"]
        assert set(definition["renderers"]).issubset(contracts.SUPPORTED_RENDERERS)


@pytest.mark.parametrize(
    ("kind", "field", "value"),
    [
        ("scenario-isolation", "owner_reference", "password=do-not-store"),
        ("poc-education-lab", "component_matrix_reference", "https://private.example.test"),
        ("aas-operations", "runbook_reference", "token=do-not-store"),
        ("cross-product-rbac", "role_catalog_reference", "password=do-not-store"),
        ("rhis-artifact-evidence", "signature_reference", "private-key=do-not-store"),
        ("rhokp-content-intake", "content_set_reference", "token=do-not-store"),
        ("education-workflow", "grading_policy_reference", "secret=do-not-store"),
    ],
)
def test_contracts_reject_secret_like_or_endpoint_values(kind: str, field: str, value: str) -> None:
    data = contracts.fixture(kind)
    data[field] = value

    with pytest.raises(UsageError, match="must not contain"):
        contracts.validate(data, kind)


def test_contracts_reject_external_actions_and_unknown_fields() -> None:
    data = contracts.fixture("scenario-isolation")
    data["external_actions"] = True
    with pytest.raises(UsageError, match="external_actions: false"):
        contracts.validate(data, "scenario-isolation")

    data = copy.deepcopy(contracts.fixture("scenario-isolation"))
    data["unexpected"] = "DECISION-001"
    with pytest.raises(UsageError, match="unsupported field"):
        contracts.validate(data, "scenario-isolation")


def test_contract_description_exposes_only_schema_and_safe_commands() -> None:
    data = contracts.describe("rhis-artifact-evidence")

    assert data["external_actions"] is False
    assert "pull" in data["boundary"]
    assert "fixture" in data["commands"]
    assert "image_digest" in data["fields"]
    assert data["renderers"] == ["cli"]


def test_cross_product_rbac_contract_requires_lifecycle_and_audit_decisions() -> None:
    data = contracts.describe("cross-product-rbac")

    assert data["external_actions"] is False
    assert data["roadmap_ids"] == ["RM-RBAC-01", "RM-RBAC-02", "RM-TENANCY-01"]
    assert data["fields"]["break_glass_mode"]["choices"] == (
        "not-permitted",
        "approved-time-bound",
    )
    assert "permission assignment" in data["boundary"]


def test_rhokp_content_intake_uses_only_a_vault_profile_name() -> None:
    data = contracts.describe("rhokp-content-intake")

    assert data["roadmap_ids"] == ["RM-RHOKP-01"]
    assert data["external_actions"] is False
    assert data["fields"]["authentication_profile"]["choices"] == (
        "redhat-cdn-basic-auth",
        "redhat-offline-token",
        "automation-hub-token",
    )
    assert "fetch" in data["boundary"]


def test_rhokp_content_intake_rejects_unapproved_profile_and_mutable_artifact() -> None:
    data = contracts.fixture("rhokp-content-intake")
    data["authentication_profile"] = "unreviewed-profile"

    with pytest.raises(UsageError, match="authentication_profile must be one of"):
        contracts.validate(data, "rhokp-content-intake")

    data = contracts.fixture("rhokp-content-intake")
    data["artifact_digest"] = "latest"

    with pytest.raises(UsageError, match="artifact_digest must be an immutable sha256 digest"):
        contracts.validate(data, "rhokp-content-intake")


def test_load_and_validate_accepts_a_local_json_decision_record(tmp_path: Path) -> None:
    path = tmp_path / "rhis-plan.json"
    path.write_text(json.dumps(contracts.fixture("rhis-artifact-evidence")), encoding="utf-8")

    data = contracts.load_and_validate(path, "rhis-artifact-evidence")

    assert data["kind"] == "rhis-artifact-evidence"
    assert data["external_actions"] is False
