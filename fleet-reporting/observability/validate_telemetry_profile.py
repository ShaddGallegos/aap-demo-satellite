#!/usr/bin/env python3
"""Validate the non-secret Fleet Reporting telemetry contract offline."""
from __future__ import annotations

import argparse
import json
from pathlib import Path
from urllib.parse import urlsplit


def https_endpoint(value: object, name: str) -> None:
    if not isinstance(value, str):
        raise ValueError(f"{name} must be a string")
    parsed = urlsplit(value)
    if parsed.scheme != "https" or not parsed.hostname or parsed.username or parsed.password or parsed.query or parsed.fragment:
        raise ValueError(f"{name} must be an HTTPS endpoint without credentials, query, or fragment")


def vault_reference(value: object, name: str) -> None:
    if not isinstance(value, dict) or value.get("mode") != "vault_reference":
        raise ValueError(f"{name} must reference an encrypted Vault key")
    key = value.get("vault_key")
    if not isinstance(key, str) or not key.startswith("aap_demo.fleet_reporting."):
        raise ValueError(f"{name}.vault_key must use the aap_demo.fleet_reporting namespace")


def validate(profile: object) -> None:
    if not isinstance(profile, dict) or profile.get("schema_version") != "1.0":
        raise ValueError("schema_version must be 1.0")
    retention = profile.get("retention_days")
    if not isinstance(retention, int) or not 1 <= retention <= 90:
        raise ValueError("retention_days must be an integer between 1 and 90")
    metrics = profile.get("metrics")
    if not isinstance(metrics, dict):
        raise ValueError("metrics must be an object")
    https_endpoint(metrics.get("endpoint"), "metrics.endpoint")
    if not isinstance(metrics.get("ca_file"), str) or not metrics["ca_file"].startswith("/"):
        raise ValueError("metrics.ca_file must be an absolute path")
    vault_reference(metrics.get("authentication"), "metrics.authentication")
    labels = metrics.get("required_labels")
    if labels != ["platform_type", "cluster_role", "node_tier"]:
        raise ValueError("metrics.required_labels must declare normalized platform labels exactly")
    logs = profile.get("logs")
    if not isinstance(logs, dict) or not isinstance(logs.get("enabled"), bool) or logs.get("retain_raw_lines") is not False:
        raise ValueError("logs must declare enabled and retain_raw_lines: false")
    https_endpoint(logs.get("endpoint"), "logs.endpoint")
    if not isinstance(logs.get("ca_file"), str) or not logs["ca_file"].startswith("/"):
        raise ValueError("logs.ca_file must be an absolute path")
    vault_reference(logs.get("authentication"), "logs.authentication")
    if logs["enabled"] and (not isinstance(logs.get("activity_query"), str) or not logs["activity_query"]):
        raise ValueError("enabled logs require an activity_query")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("profile", type=Path)
    args = parser.parse_args()
    validate(json.loads(args.profile.read_text(encoding="utf-8")))
    print("PASS: telemetry profile is non-secret, TLS-bound, and retention-bounded")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
