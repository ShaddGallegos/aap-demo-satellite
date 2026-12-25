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


def test_fixture_records_one_local_synthetic_profile_only(app_ctx: AppContext) -> None:
    app_ctx.assume_yes = True

    rc = ops.scenario(
        app_ctx,
        argparse.Namespace(scenario_action="fixture", scenario="demo", record=True),
    )

    stored = scenarios.read_state(app_ctx)
    assert rc == 0
    assert stored is not None
    assert stored["phase"] == "synthetic-fixture"
    assert stored["fixture"]["external_actions"] is False
    assert "Synthetic scenario fixture is ready." in app_ctx.console.stdout
    assert "Next: run `aap-demo scenario test`" in app_ctx.console.stdout


def test_fixture_rejects_recording_all_profiles(app_ctx: AppContext) -> None:
    app_ctx.assume_yes = True

    with pytest.raises(UsageError, match="all fixtures"):
        ops.scenario(
            app_ctx,
            argparse.Namespace(scenario_action="fixture", scenario="all", record=True),
        )


def test_fixture_all_explains_how_to_select_one_profile(app_ctx: AppContext) -> None:
    rc = ops.scenario(
        app_ctx,
        argparse.Namespace(scenario_action="fixture", scenario="all", record=False),
    )

    assert rc == 0
    assert "Synthetic fixture set is ready." in app_ctx.console.stdout
    assert "--scenario rhis --record --yes" in app_ctx.console.stdout
