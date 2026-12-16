#!/usr/bin/env python3
"""Generate a compact CycloneDX source SBOM for the Fleet Reporting pack."""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, default=Path(__file__).resolve().parents[1])
    parser.add_argument("--output", type=Path, required=True)
    args = parser.parse_args()
    files = sorted(path for path in args.root.rglob("*") if path.is_file() and "__pycache__" not in path.parts)
    components = [{"type": "file", "name": str(path.relative_to(args.root)), "hashes": [{"alg": "SHA-256", "content": digest(path)}]} for path in files]
    document = {"bomFormat": "CycloneDX", "specVersion": "1.5", "version": 1, "metadata": {"component": {"type": "application", "name": "aap-demo-fleet-reporting"}}, "components": components}
    args.output.write_text(json.dumps(document, indent=2) + "\n", encoding="utf-8")
    print(f"Wrote source SBOM with {len(components)} files: {args.output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
