#!/usr/bin/env python3
"""Verify an approved local Ansible collection baseline without network access.

The verifier deliberately does not call ``ansible-galaxy``.  It proves that a
locally installed collection matches a reviewed content tree recorded in the
repository lock; intake, mirroring, and execution remain separate decisions.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import sys
from pathlib import Path
from typing import Any

sys.path.insert(0, str(Path(__file__).resolve().parent))
from collection_provenance import collection_digest


_DIGEST = re.compile(r"^[0-9a-f]{64}$")
_NAME = re.compile(r"^[a-z][a-z0-9_]*\.[a-z][a-z0-9_]*$")


def load_lock(path: Path) -> list[dict[str, str]]:
    try:
        document: Any = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        raise ValueError(f"cannot read collection lock {path}: {error}") from error
    if not isinstance(document, dict) or document.get("schema_version") != 1:
        raise ValueError("collection lock must use schema_version 1")
    policy = document.get("policy")
    if not isinstance(policy, dict) or policy.get("public_galaxy") != "disabled":
        raise ValueError("collection lock must explicitly disable public Galaxy")
    records = document.get("collections")
    if not isinstance(records, list) or not records:
        raise ValueError("collection lock must contain at least one collection")
    seen: set[str] = set()
    validated: list[dict[str, str]] = []
    for record in records:
        if not isinstance(record, dict):
            raise ValueError("collection lock records must be objects")
        name = record.get("name")
        version = record.get("version")
        content_sha256 = record.get("content_sha256")
        provenance = record.get("provenance")
        if not isinstance(name, str) or not _NAME.fullmatch(name) or name in seen:
            raise ValueError("collection lock contains an invalid or duplicate collection name")
        if not isinstance(version, str) or not version.strip() or any(
            marker in version for marker in ("<", ">", "=", "*", ",")
        ):
            raise ValueError(f"{name} must use one exact, non-range version")
        if not isinstance(content_sha256, str) or not _DIGEST.fullmatch(content_sha256):
            raise ValueError(f"{name} must include a SHA-256 content digest")
        if not isinstance(provenance, str) or not provenance.strip():
            raise ValueError(f"{name} must include provenance evidence")
        seen.add(name)
        validated.append({"name": name, "version": version, "content_sha256": content_sha256})
    return validated


def collection_roots(values: list[str]) -> list[Path]:
    if values:
        return [Path(value).expanduser().resolve() for value in values]
    configured = os.environ.get("ANSIBLE_COLLECTIONS_PATH", "")
    if configured:
        return [Path(value).expanduser().resolve() for value in configured.split(os.pathsep) if value]
    return [Path.home() / ".ansible/collections/ansible_collections", Path("/usr/share/ansible/collections/ansible_collections")]


def verify(records: list[dict[str, str]], roots: list[Path], requested: set[str]) -> list[str]:
    failures: list[str] = []
    for record in records:
        name = record["name"]
        if requested and name not in requested:
            continue
        namespace, collection = name.split(".", 1)
        expected = record["content_sha256"]
        candidates = [root / namespace / collection for root in roots]
        installed = next((path for path in candidates if path.is_dir()), None)
        if installed is None:
            failures.append(f"{name} {record['version']} is not installed from an approved local baseline")
            continue
        try:
            actual = collection_digest(installed)
        except ValueError as error:
            failures.append(str(error))
            continue
        if actual != expected:
            failures.append(
                f"{name} content digest mismatch at {installed}; do not replace or refresh it automatically"
            )
    unknown = requested - {record["name"] for record in records}
    failures.extend(f"{name} is not present in the approved collection lock" for name in sorted(unknown))
    return failures


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lock", type=Path, default=Path("collections/requirements.lock.json"))
    parser.add_argument("--collection-root", action="append", default=[])
    parser.add_argument("--collection", action="append", default=[])
    args = parser.parse_args()
    try:
        requested = set(args.collection)
        if any(not _NAME.fullmatch(name) for name in requested):
            raise ValueError("--collection must use namespace.collection")
        failures = verify(load_lock(args.lock), collection_roots(args.collection_root), requested)
    except ValueError as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 2
    if failures:
        for failure in failures:
            print(f"ERROR: {failure}", file=sys.stderr)
        return 1
    print("Approved local collection baseline verified; no collection was downloaded.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
