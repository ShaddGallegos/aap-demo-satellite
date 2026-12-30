"""Regression tests for the no-network collection inventory."""

from __future__ import annotations

import importlib.util
import os
from datetime import UTC, datetime
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location(
    "collection_inventory", ROOT / "scripts" / "inventory-collections.py"
)
assert SPEC and SPEC.loader
collection_inventory = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(collection_inventory)


def test_inventory_reports_content_source_and_incident_window(tmp_path: Path) -> None:
    root = tmp_path / "ansible_collections"
    content = root / "example" / "collection"
    metadata = root / "example.collection-1.2.3.info" / "GALAXY.yml"
    content.mkdir(parents=True)
    metadata.parent.mkdir(parents=True)
    (content / "plugin.py").write_text("safe\n", encoding="utf-8")
    metadata.write_text(
        "namespace: example\nname: collection\nversion: 1.2.3\nserver: https://reviewed.example/\n",
        encoding="utf-8",
    )
    incident_window_time = datetime(2026, 12, 10, tzinfo=UTC).timestamp()
    os.utime(metadata, (incident_window_time, incident_window_time))

    records = collection_inventory.inventory([root], collection_inventory.dt.date(2026, 12, 7))

    assert len(records) == 1
    assert records[0]["name"] == "example.collection"
    assert records[0]["source"] == "https://reviewed.example/"
    assert records[0]["content_sha256"]
    assert records[0]["on_or_after_incident_start"] is True
