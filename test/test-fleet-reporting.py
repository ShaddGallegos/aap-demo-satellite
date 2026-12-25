#!/usr/bin/env python3
"""Non-live regression checks for the Fleet Reporting reference pack."""

from __future__ import annotations

import importlib.util
import json
import os
import subprocess
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPORTING = ROOT / "fleet-reporting" / "reporting" / "fleet_reporting.py"
TRIAGE = ROOT / "fleet-reporting" / "triage" / "fleet_triage.py"
STORE = ROOT / "fleet-reporting" / "common" / "evidence_store.py"
CATALOG = ROOT / "config" / "addons-dashboard.json"
TELEMETRY_PROFILE = ROOT / "fleet-reporting" / "observability" / "telemetry-profile.example.json"
TELEMETRY_VALIDATOR = ROOT / "fleet-reporting" / "observability" / "validate_telemetry_profile.py"
SBOM_GENERATOR = ROOT / "fleet-reporting" / "supply-chain" / "generate-sbom.py"


def bash_command() -> str | None:
    """Avoid the Windows WSL launcher when this Linux shell fixture is tested."""
    if os.name != "nt":
        return "bash"
    candidate = (
        Path(os.environ.get("ProgramFiles", r"C:\Program Files")) / "Git" / "bin" / "bash.exe"
    )
    return str(candidate) if candidate.is_file() else None


def load_module(name: str, path: Path):
    specification = importlib.util.spec_from_file_location(name, path)
    assert specification is not None and specification.loader is not None
    module = importlib.util.module_from_spec(specification)
    specification.loader.exec_module(module)
    return module


reporting = load_module("fleet_reporting_test", REPORTING)
triage = load_module("fleet_triage_test", TRIAGE)
store = load_module("evidence_store_test", STORE)

snapshot = reporting.collect_snapshot({})
assert snapshot["source_status"]["prometheus"] == "not configured"

event = triage.validate_event({
    "event_type": "fleet.resource_degradation",
    "correlation_id": "unit-fleet-reporting",
    "node": "report-fleet.lab",
    "observed_at": "2026-12-14T00:00:00Z",
    "affected_nodes": ["app-01.lab"],
})
updated = triage.apply_event(snapshot, event, "Review capacity evidence.", "deterministic advisory")
assert updated["fleet"]["active_incidents"] == 1
assert updated["recommendations"][0]["approval_required"] is True

with tempfile.TemporaryDirectory() as directory:
    snapshot_path = Path(directory) / "snapshot.json"

    def increment(document: dict[str, int]) -> dict[str, int]:
        document["count"] = document.get("count", 0) + 1
        return document

    with ThreadPoolExecutor(max_workers=8) as executor:
        list(executor.map(lambda _unused: store.update_document(snapshot_path, increment), range(32)))
    assert store.read_document(snapshot_path)["count"] == 32

catalog_ids = {entry["id"] for entry in json.loads(CATALOG.read_text(encoding="utf-8"))["addons"]}
assert "fleet-reporting" in catalog_ids

for dashboard in ("fleet-overview.json", "fleet-node-drilldown.json"):
    json.loads((ROOT / "fleet-reporting" / "grafana" / "dashboards" / dashboard).read_text(encoding="utf-8"))

with tempfile.TemporaryDirectory() as directory:
    invalid_profile = Path(directory) / "invalid-profile.json"
    profile = json.loads(TELEMETRY_PROFILE.read_text(encoding="utf-8"))
    profile["metrics"]["authentication"]["vault_key"] = "plaintext-token"
    invalid_profile.write_text(json.dumps(profile), encoding="utf-8")
    result = subprocess.run(["python3", str(TELEMETRY_VALIDATOR), str(invalid_profile)], capture_output=True, check=False, text=True)
    assert result.returncode != 0
    assert "namespace" in result.stderr
    sbom = Path(directory) / "fleet-reporting.cdx.json"
    result = subprocess.run(["python3", str(SBOM_GENERATOR), "--output", str(sbom)], capture_output=True, check=False, text=True)
    assert result.returncode == 0, result.stderr
    assert json.loads(sbom.read_text(encoding="utf-8"))["bomFormat"] == "CycloneDX"

bash = bash_command()
if bash is None:
    print("SKIP: Git Bash is unavailable for the Linux Fleet Reporting shell fixture")
else:
    result = subprocess.run(
        [bash, str(ROOT / "addons" / "fleet-reporting" / "deploy.sh")],
        capture_output=True,
        check=False,
        text=True,
    )
    assert result.returncode == 0, result.stderr
    assert "No RHEL node" in result.stdout

print("PASS: Fleet Reporting assets remain local-only, contract-backed, and parseable")
