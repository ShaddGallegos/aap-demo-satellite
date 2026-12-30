"""Focused no-network tests for the emergency Ansible collection lock."""

from __future__ import annotations

import hashlib
import importlib.util
import json
from pathlib import Path

import pytest


ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location(
    "collection_lock", ROOT / "scripts" / "verify-collection-lock.py"
)
assert SPEC and SPEC.loader
collection_lock = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(collection_lock)


def _digest(path: Path) -> str:
    return collection_lock.collection_digest(path)


def _lock(path: Path, digest: str) -> Path:
    lock = path / "lock.json"
    lock.write_text(
        json.dumps(
            {
                "schema_version": 1,
                "policy": {"public_galaxy": "disabled"},
                "collections": [
                    {
                        "name": "example.collection",
                        "version": "1.2.3",
                        "content_sha256": digest,
                        "provenance": "reviewed local fixture",
                    }
                ],
            }
        ),
        encoding="utf-8",
    )
    return lock


def test_lock_accepts_the_reviewed_local_content(tmp_path: Path) -> None:
    collection = tmp_path / "ansible_collections" / "example" / "collection"
    collection.mkdir(parents=True)
    (collection / "plugin.py").write_text("safe\n", encoding="utf-8")
    records = collection_lock.load_lock(_lock(tmp_path, _digest(collection)))

    assert collection_lock.verify(records, [tmp_path / "ansible_collections"], set()) == []


def test_lock_rejects_changed_or_missing_content(tmp_path: Path) -> None:
    root = tmp_path / "ansible_collections"
    collection = root / "example" / "collection"
    collection.mkdir(parents=True)
    payload = collection / "plugin.py"
    payload.write_text("reviewed\n", encoding="utf-8")
    records = collection_lock.load_lock(_lock(tmp_path, _digest(collection)))
    payload.write_text("changed\n", encoding="utf-8")

    failures = collection_lock.verify(records, [root], set())
    assert len(failures) == 1
    assert "digest mismatch" in failures[0]

    assert collection_lock.verify(records, [tmp_path / "absent"], set()) == [
        "example.collection 1.2.3 is not installed from an approved local baseline"
    ]


def test_lock_rejects_a_symbolic_link_that_escapes_the_collection(tmp_path: Path) -> None:
    collection = tmp_path / "ansible_collections" / "example" / "collection"
    collection.mkdir(parents=True)
    (collection / "outside").symlink_to("/etc/passwd")

    with pytest.raises(ValueError, match="escaping symbolic link"):
        _digest(collection)


@pytest.mark.parametrize("version", [">=1.2.3", "1.2.*", "", "1.2.3,2.0.0"])
def test_lock_rejects_mutable_or_range_versions(tmp_path: Path, version: str) -> None:
    lock = _lock(tmp_path, "0" * 64)
    document = json.loads(lock.read_text(encoding="utf-8"))
    document["collections"][0]["version"] = version
    lock.write_text(json.dumps(document), encoding="utf-8")

    with pytest.raises(ValueError, match="exact, non-range version"):
        collection_lock.load_lock(lock)


def test_repository_lock_is_well_formed() -> None:
    records = collection_lock.load_lock(ROOT / "collections" / "requirements.lock.json")
    assert {record["name"] for record in records} == {
        "ansible.posix",
        "community.general",
        "community.okd",
        "kubernetes.core",
    }
