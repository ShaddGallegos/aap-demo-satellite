#!/usr/bin/env python3
"""Regression checks for the non-live scenario-matrix harness."""

from __future__ import annotations

import contextlib
import importlib.util
import io
import json
import subprocess
import sys
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
HARNESS = ROOT / "scripts" / "scenario-harness.py"
LINT_MK = ROOT / "lint.mk"
TEST_WORKFLOW = ROOT / ".github" / "workflows" / "test.yaml"


def strict_mode_rejects_unresolved_dependencies() -> None:
    spec = importlib.util.spec_from_file_location("scenario_harness", HARNESS)
    assert spec and spec.loader
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    module.public_addons = lambda: ["fixture"]
    module.addon_directories = lambda: {"fixture"}
    module.contracts = lambda: ({"fixture": module.Scenario("fixture", ("missing",), ())}, [])
    with contextlib.redirect_stdout(io.StringIO()):
        assert module.main(["--strict"]) == 1


strict_mode_rejects_unresolved_dependencies()

lint_mk = LINT_MK.read_text(encoding="utf-8")
verify_rule = next((line for line in lint_mk.splitlines() if line.startswith("verify:")), "")
if "scenario-contracts" not in verify_rule:
    raise AssertionError("make verify must include strict addon scenario validation")
workflow = TEST_WORKFLOW.read_text(encoding="utf-8")
if "scenario-harness.py --strict --json" not in workflow:
    raise AssertionError("the pull-request unit workflow must validate strict addon contracts")

with tempfile.TemporaryDirectory() as directory:
    report = Path(directory) / "scenario-matrix.md"
    result = subprocess.run(
        ["python3", str(HARNESS), "--output", str(report)],
        text=True,
        capture_output=True,
        check=False,
    )
    if result.returncode:
        raise AssertionError(result.stderr)
    text = report.read_text(encoding="utf-8")
    assert "Full non-empty powerset: 4,294,967,295 combinations" in text
    assert "Contract coverage: 32/32 public addons" in text
    assert "product-demo-satellite, product-demos-base" in text
    assert "### Missing scenario contracts" not in text
    assert "### Declared incompatible combinations" in text
    assert "`portal` + `portal-operator`" in text
    assert "- `portal, portal-operator`" not in text
    assert report.stat().st_mode & 0o777 == 0o600
    strict = subprocess.run(
        ["python3", str(HARNESS), "--strict"], text=True, capture_output=True, check=False
    )
    assert strict.returncode == 0

    json_report = Path(directory) / "scenario-matrix.json"
    json_result = subprocess.run(
        ["python3", str(HARNESS), "--json", "--output", str(json_report)],
        text=True,
        capture_output=True,
        check=False,
    )
    assert json_result.returncode == 0, json_result.stderr
    payload = json.loads(json_report.read_text(encoding="utf-8"))
    assert payload["schema_version"] == 1
    assert payload["observation"] == {
        "collector": "aap-demo scenario-harness",
        "mode": "non-live planning",
        "installers_executed": False,
        "runtime_integration_checks_executed": False,
        "unit_suite_requested": False,
    }
    assert payload["coverage"]["public_addons"] == 32
    assert payload["coverage"]["contract_backed_addons"] == 32
    assert payload["gaps"]["missing_contracts"] == []
    assert payload["unit_verification"] == {"requested": False, "exit_code": None}
    assert "not install or runtime qualification" in payload["limitations"][0]
    assert json_report.stat().st_mode & 0o777 == 0o600

print("PASS: scenario harness reports bounded coverage and incomplete contracts safely")
