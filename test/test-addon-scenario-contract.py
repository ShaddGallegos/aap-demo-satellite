#!/usr/bin/env python3
"""Regression checks for machine-readable addon scenario contracts."""

from __future__ import annotations

import json
import subprocess
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
VALIDATOR = ROOT / "scripts" / "validate-addon-contract.py"
DASHBOARD_CATALOG = ROOT / "config" / "addons-dashboard.json"
SATELLITE = ROOT / "addons" / "product-demo-satellite" / "scenario.json"
DELIVERY = ROOT / "addons" / "openshift-delivery" / "scenario.json"
SECURITY = ROOT / "addons" / "openshift-security" / "scenario.json"
QUAY = ROOT / "addons" / "openshift-quay" / "scenario.json"
ACM = ROOT / "addons" / "openshift-acm" / "scenario.json"


def check(arguments: list[str], expected: int) -> subprocess.CompletedProcess[str]:
    result = subprocess.run(
        ["python3", str(VALIDATOR), *arguments], text=True, capture_output=True, check=False
    )
    if result.returncode != expected:
        raise AssertionError(f"expected {expected}, got {result.returncode}: {result.stderr}")
    return result


check([str(SATELLITE)], 0)
check([str(DELIVERY)], 0)
check([str(SECURITY)], 0)
check([str(QUAY)], 0)
check([str(ACM)], 0)
with tempfile.TemporaryDirectory() as directory:
    addon = Path(directory) / "product-demo-satellite"
    addon.mkdir()
    invalid = addon / "scenario.json"
    contract = json.loads(SATELLITE.read_text(encoding="utf-8"))
    contract["inputs"][2]["source"] = "environment:SATELLITE_PASSWORD"
    invalid.write_text(json.dumps(contract), encoding="utf-8")
    result = check([str(invalid)], 1)
    if "secret input" not in result.stderr:
        raise AssertionError(result.stderr)

source = (ROOT / "aap-demo.sh").read_text(encoding="utf-8")
if 'aap_demo_validate_addon_contract "$addon_dir" || return 1' not in source:
    raise AssertionError("enable must validate an addon scenario contract before deployment")

available = source.split('AVAILABLE_ADDONS="', 1)[1].split('"', 1)[0].split()
missing = [name for name in available if not (ROOT / "addons" / name / "scenario.json").is_file()]
if missing:
    raise AssertionError(f"public addons missing scenario contracts: {', '.join(missing)}")


def dependency_closure(name: str, seen: set[str] | None = None) -> set[str]:
    seen = set() if seen is None else seen
    if name in seen:
        return seen
    seen.add(name)
    contract_path = ROOT / "addons" / name / "scenario.json"
    if not contract_path.is_file():
        return seen
    contract = json.loads(contract_path.read_text(encoding="utf-8"))
    for dependency in contract["dependencies"]["addons"]:
        dependency_closure(dependency, seen)
    return seen


catalog = json.loads(DASHBOARD_CATALOG.read_text(encoding="utf-8"))["addons"]
catalog_ids = [entry["id"] for entry in catalog]
if len(catalog_ids) != len(set(catalog_ids)):
    raise AssertionError("dashboard catalog contains duplicate addon IDs")
if set(catalog_ids) != set(available):
    missing_catalog = sorted(set(available) - set(catalog_ids))
    stale_catalog = sorted(set(catalog_ids) - set(available))
    raise AssertionError(
        f"dashboard catalog drift: missing={missing_catalog}, stale={stale_catalog}"
    )
for entry in catalog:
    closure = dependency_closure(entry["id"])
    dashboard_dependencies = {dependency["id"] for dependency in entry.get("dependencies", [])}
    undeclared = sorted(dashboard_dependencies - closure)
    if undeclared:
        raise AssertionError(
            f"dashboard dependencies for {entry['id']} are not declared by its contract: {undeclared}"
        )

print("PASS: addon contracts validate structure, public coverage, and dashboard dependency alignment")
