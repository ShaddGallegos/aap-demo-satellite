#!/usr/bin/env python3
"""Keep documented environment overrides and saved settings aligned with the schema."""

from __future__ import annotations

import re
import sys
from pathlib import Path

REPOSITORY = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(REPOSITORY / "src"))

from aap_demo.core import schema  # noqa: E402

DOCUMENT = REPOSITORY / "docs" / "reference" / "settings.md"
SECTION_START = "## Environment override reference"
SECTION_END = "## AAP version"
CONFIGURATION_SECTION_START = "## Saved setting reference"
ENVIRONMENT_NAME = re.compile(r"^[A-Z][A-Z0-9_]*$")


def documented_environment_section() -> str:
    text = DOCUMENT.read_text(encoding="utf-8")
    try:
        section = text.split(SECTION_START, 1)[1].split(SECTION_END, 1)[0]
    except IndexError as exc:
        raise AssertionError(
            "settings reference needs an Environment override reference section"
        ) from exc
    return section


def documented_configuration_section() -> str:
    text = DOCUMENT.read_text(encoding="utf-8")
    try:
        return text.split(CONFIGURATION_SECTION_START, 1)[1].split(SECTION_END, 1)[0]
    except IndexError as exc:
        raise AssertionError("settings reference needs a Saved setting reference section") from exc


def main() -> None:
    schema.check_documents()
    documented = documented_environment_section()
    documented_configuration = documented_configuration_section()
    environment_bindings: dict[str, tuple[str, str]] = {}
    config_paths: set[str] = set()
    checked = 0

    for section, key, prop in schema.iter_properties():
        config_path = prop.get("x-config")
        if config_path:
            if config_path in config_paths:
                raise AssertionError(f"duplicate x-config path: {config_path}")
            config_paths.add(config_path)
            if f"`{config_path}`" not in documented_configuration:
                raise AssertionError(
                    f"{config_path} is missing from {DOCUMENT.relative_to(REPOSITORY)}"
                )

        for annotation in ("x-env", "x-env-legacy"):
            environment = prop.get(annotation)
            if not environment:
                continue
            checked += 1
            if not ENVIRONMENT_NAME.fullmatch(environment):
                raise AssertionError(f"invalid {annotation} name: {environment}")
            if not config_path:
                raise AssertionError(f"{environment} has {annotation} but no x-config setting path")
            binding = (section, key)
            previous = environment_bindings.setdefault(environment, binding)
            if previous != binding:
                raise AssertionError(f"{environment} maps to both {previous} and {binding}")
            if f"`{environment}`" not in documented:
                raise AssertionError(
                    f"{environment} is missing from {DOCUMENT.relative_to(REPOSITORY)}"
                )

    if not checked:
        raise AssertionError("configuration schema exposes no environment variables")
    print(
        "PASS: settings reference documents "
        f"{len(environment_bindings)} environment variables and {len(config_paths)} setting keys"
    )


if __name__ == "__main__":
    main()
