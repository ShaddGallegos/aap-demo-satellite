"""The v2 dashboard launcher delegates only to the bundled local server."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import pytest

from aap_demo import scenarios
from aap_demo.cli import ops
from aap_demo.core.context import AppContext
from aap_demo.core.errors import AapDemoError
from aap_demo.exec.runner import FakeRunner


def test_dashboard_starts_the_bundled_local_server(
    app_ctx: AppContext, fake_runner: FakeRunner
) -> None:
    root = Path(ops.__file__).resolve().parents[3]
    server = root / "dashboard" / "server.py"
    fake_runner.ok([sys.executable, str(server)], stdout="aap-demo dashboard running")

    rc = ops.dashboard(app_ctx, argparse.Namespace(port=9876, no_open=True))

    assert rc == 0
    assert "aap-demo dashboard running" in app_ctx.console.stdout
    call = fake_runner.calls[0]
    assert call.argv[-2:] == ("--background", "--no-open")
    assert call.cwd == str(root)


def test_dashboard_surfaces_a_local_server_failure(
    app_ctx: AppContext, fake_runner: FakeRunner
) -> None:
    root = Path(ops.__file__).resolve().parents[3]
    server = root / "dashboard" / "server.py"
    fake_runner.fail([sys.executable, str(server)], stderr="Port 8765 is occupied")

    with pytest.raises(AapDemoError, match="unable to start") as error:
        ops.dashboard(app_ctx, argparse.Namespace(port=8765, no_open=True))

    assert error.value.hint == "Port 8765 is occupied"


def test_dashboard_uses_the_recorded_scenario_port_when_no_port_is_requested(
    app_ctx: AppContext, fake_runner: FakeRunner
) -> None:
    scenarios.write_state(app_ctx, scenarios.fixture_plan("poc", ["lightwell"]))
    root = Path(ops.__file__).resolve().parents[3]
    server = root / "dashboard" / "server.py"
    fake_runner.ok([sys.executable, str(server)], stdout="aap-demo dashboard running")

    rc = ops.dashboard(app_ctx, argparse.Namespace(port=None, no_open=True))

    assert rc == 0
    assert "8766" in fake_runner.calls[0].argv
    assert "Proof of concept" in app_ctx.console.stdout


@pytest.mark.parametrize("port", (0, 65536))
def test_dashboard_rejects_an_invalid_port(app_ctx: AppContext, port: int) -> None:
    with pytest.raises(AapDemoError, match="between 1 and 65535"):
        ops.dashboard(app_ctx, argparse.Namespace(port=port, no_open=True))
