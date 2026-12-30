"""Shared no-network helpers for reviewed Ansible collection content."""

from __future__ import annotations

import hashlib
import os
from pathlib import Path


def collection_digest(path: Path) -> str:
    """Return an unambiguous hash of contained collection files and links."""
    root = path.resolve()
    digest = hashlib.sha256()
    for entry in sorted(path.rglob("*")):
        if entry.is_dir():
            continue
        relative = entry.relative_to(path).as_posix().encode("utf-8")
        if entry.is_symlink():
            target = os.readlink(entry)
            target_path = (entry.parent / target).resolve()
            if os.path.isabs(target) or not target_path.is_relative_to(root):
                raise ValueError(f"collection contains an escaping symbolic link: {entry}")
            digest.update(relative + b"\0L" + target.encode("utf-8") + b"\0")
            continue
        if not entry.is_file():
            raise ValueError(f"collection contains an unsupported non-regular file: {entry}")
        digest.update(relative + b"\0F" + entry.read_bytes())
    return digest.hexdigest()
