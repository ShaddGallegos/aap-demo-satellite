"""Regression checks for the ordered, open-only roadmap document."""

from __future__ import annotations

import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
ROADMAP = ROOT / "docs" / "ROADMAP.md"


def test_open_roadmap_rows_have_unique_identifiers() -> None:
    """One identifier must refer to one open outcome and its one evidence contract."""
    rows = re.findall(r"^\| (RM-[^ |]+) \|", ROADMAP.read_text(encoding="utf-8"), re.MULTILINE)
    duplicates = sorted(identifier for identifier, count in Counter(rows).items() if count > 1)

    assert rows
    assert not duplicates, f"duplicate roadmap identifiers: {', '.join(duplicates)}"
