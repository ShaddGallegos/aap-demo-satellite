#!/usr/bin/env python3
"""Inventory local Ansible collection provenance without contacting a registry."""

from __future__ import annotations

import argparse
import datetime as dt
import json
import os
import sys
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))
from collection_provenance import collection_digest


def _metadata(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    for line in path.read_text(encoding="utf-8", errors="replace").splitlines():
        key, separator, value = line.partition(":")
        if separator and key in {"name", "namespace", "server", "version"}:
            values[key] = value.strip().strip('"\'')
    return values


def _roots(values: list[str]) -> list[Path]:
    if values:
        return [Path(value).expanduser().resolve() for value in values]
    configured = os.environ.get("ANSIBLE_COLLECTIONS_PATH", "")
    if configured:
        return [Path(value).expanduser().resolve() for value in configured.split(os.pathsep) if value]
    return [
        Path.home() / ".ansible/collections/ansible_collections",
        Path("/usr/share/ansible/collections/ansible_collections"),
    ]


def inventory(roots: list[Path], incident_start: dt.date) -> list[dict[str, Any]]:
    """Return source metadata and content digests for local collection artifacts."""
    records: list[dict[str, Any]] = []
    for root in roots:
        if not root.is_dir():
            continue
        for metadata_path in sorted(root.glob("*.*/**/GALAXY.yml")):
            if metadata_path.parent.suffix != ".info":
                continue
            metadata = _metadata(metadata_path)
            namespace = metadata.get("namespace")
            name = metadata.get("name")
            version = metadata.get("version")
            if not namespace or not name or not version:
                continue
            content_path = root / namespace / name
            if not content_path.is_dir():
                continue
            changed = dt.datetime.fromtimestamp(metadata_path.stat().st_mtime, tz=dt.UTC).date()
            try:
                digest = collection_digest(content_path)
                digest_error = None
            except ValueError as error:
                digest = None
                digest_error = str(error)
            records.append(
                {
                    "name": f"{namespace}.{name}",
                    "version": version,
                    "source": metadata.get("server", "unknown"),
                    "metadata_modified_utc": changed.isoformat(),
                    "on_or_after_incident_start": changed >= incident_start,
                    "content_sha256": digest,
                    "digest_error": digest_error,
                    "path": str(content_path),
                }
            )
    return sorted(records, key=lambda record: (record["name"], record["version"], record["path"]))


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--collection-root", action="append", default=[])
    parser.add_argument("--incident-start", default="2026-12-07")
    parser.add_argument("--format", choices=("json", "text"), default="json")
    args = parser.parse_args()
    try:
        incident_start = dt.date.fromisoformat(args.incident_start)
    except ValueError:
        parser.error("--incident-start must use YYYY-MM-DD")
    records = inventory(_roots(args.collection_root), incident_start)
    if args.format == "json":
        print(json.dumps({"incident_start": incident_start.isoformat(), "collections": records}, indent=2))
    else:
        print(f"Incident start: {incident_start.isoformat()}")
        print("Collection | Version | Source | Metadata date | Needs review")
        for record in records:
            print(
                f"{record['name']} | {record['version']} | {record['source']} | "
                f"{record['metadata_modified_utc']} | {record['on_or_after_incident_start']}"
            )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
