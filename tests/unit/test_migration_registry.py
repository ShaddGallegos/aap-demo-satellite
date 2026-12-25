"""Contract checks for incremental Bash-to-Python migration records."""

from __future__ import annotations

import pytest

from aap_demo import migration_registry


def test_migration_registry_has_one_complete_read_only_status_contract() -> None:
    migration_registry.validate()

    assert migration_registry.names() == ("status",)
    status = migration_registry.describe("status")
    assert status["schema_version"] == 1
    assert status["legacy_command"] == "aap-demo-v1 status"
    assert status["python_entrypoint"] == "aap_demo.cli.observe.status"
    assert "Read-only observation" in status["side_effect_boundary"]
    assert "Structured output never includes credentials" in status["secret_boundary"]
    assert "test_cluster_status.py" in " ".join(status["fixture_tests"])


def test_migration_registry_rejects_unknown_capabilities() -> None:
    with pytest.raises(ValueError, match="unknown migration capability"):
        migration_registry.describe("unknown")


def test_migration_registry_rejects_incomplete_static_records(
    monkeypatch: pytest.MonkeyPatch,
) -> None:
    monkeypatch.setattr(migration_registry, "CAPABILITIES", {"status": {"title": "Missing"}})

    with pytest.raises(ValueError, match="migration capability status is missing"):
        migration_registry.validate()
