"""Small locked JSON-document store shared by collector and advisory triage."""

from __future__ import annotations

try:
    import fcntl
except ImportError:  # pragma: no cover - exercised by the Windows CI matrix.
    fcntl = None
import json
import os
import tempfile
import threading
from collections.abc import Callable
from pathlib import Path
from typing import Any

Document = dict[str, Any]
_IN_PROCESS_LOCK = threading.Lock()


def read_document(path: Path) -> Document:
    if not path.exists():
        return {}
    document = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(document, dict):
        raise ValueError(f"{path} must contain a JSON object")
    return document


def write_document(path: Path, document: Document) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile(
        mode="w", dir=path.parent, delete=False, encoding="utf-8"
    ) as temporary:
        json.dump(document, temporary, indent=2)
        temporary.write("\n")
        temporary.flush()
        os.fsync(temporary.fileno())
        temporary_path = Path(temporary.name)
    temporary_path.replace(path)


def update_document(path: Path, update: Callable[[Document], Document]) -> Document:
    """Read, transform, and atomically replace one document under an advisory lock."""
    path.parent.mkdir(parents=True, exist_ok=True)
    lock_path = path.with_name(f"{path.name}.lock")
    # The local service runs on Linux and uses flock across processes. The
    # in-process lock also serializes Windows test or tooling threads, where
    # fcntl is unavailable and replacing an open file is forbidden.
    with _IN_PROCESS_LOCK, lock_path.open("a+", encoding="utf-8") as lock:
        if fcntl is not None:
            fcntl.flock(lock.fileno(), fcntl.LOCK_EX)
        try:
            updated = update(read_document(path))
            if not isinstance(updated, dict):
                raise ValueError("document update must return a JSON object")
            write_document(path, updated)
            return updated
        finally:
            if fcntl is not None:
                fcntl.flock(lock.fileno(), fcntl.LOCK_UN)
