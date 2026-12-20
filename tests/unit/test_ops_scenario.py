"""Scenario CLI operations keep approval evidence local and redacted."""

from __future__ import annotations

import argparse

import pytest

from aap_demo import scenarios
from aap_demo.cli import ops
from aap_demo.core.context import AppContext
from aap_demo.core.errors import UsageError


def test_approval_status_renders_only_current_exact_scope_evidence(
    app_ctx: AppContext, monkeypatch: pytest.MonkeyPatch
) -> None:
    record = scenarios.create_approval("RM-AUTO-01", "esd", "local", "approved")
    monkeypatch.setattr(
        ops,
        "_read_vault_entries",
        lambda *_args: scenarios.approval_vault_entries(record),
    )

    rc = ops.scenario(
        app_ctx,
        argparse.Namespace(
            scenario_action="approval-status",
            roadmap_id="RM-AUTO-01",
            scenario="esd",
            boundary="local",
        ),
    )

    assert rc == 0
    assert "approved: true" in app_ctx.console.stdout
    assert "external_actions: false" in app_ctx.console.stdout


def test_approval_status_rejects_a_nonmatching_scope(
    app_ctx: AppContext, monkeypatch: pytest.MonkeyPatch
) -> None:
    record = scenarios.create_approval("RM-AUTO-01", "esd", "local", "approved")
    monkeypatch.setattr(
        ops,
        "_read_vault_entries",
        lambda *_args: scenarios.approval_vault_entries(record),
    )

    with pytest.raises(UsageError, match="no current matching"):
        ops.scenario(
            app_ctx,
            argparse.Namespace(
                scenario_action="approval-status",
                roadmap_id="RM-AUTO-01",
                scenario="poc",
                boundary="local",
            ),
        )
