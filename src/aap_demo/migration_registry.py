"""Versioned capability contracts for the incremental Bash-to-Python migration.

The registry documents a compatibility boundary.  It does not dispatch a
command, alter the legacy launcher, persist state, or authorize an operation.
"""

from __future__ import annotations

from copy import deepcopy
from typing import Any

SCHEMA_VERSION = 1


CAPABILITIES: dict[str, dict[str, Any]] = {
    "status": {
        "title": "Read-only cluster and AAP status",
        "legacy_command": "aap-demo-v1 status",
        "python_command": "aap-demo status",
        "python_entrypoint": "aap_demo.cli.observe.status",
        "migration_state": "python-default; legacy-compatible",
        "inputs": (
            "global kubeconfig, context, namespace, and output settings",
            "interactive --show-secrets only for local text output",
        ),
        "outputs": (
            "human-readable local status",
            "redacted JSON or YAML status evidence",
        ),
        "state_boundary": "Reads local configuration and current cluster observations only.",
        "side_effect_boundary": (
            "Read-only observation. It must not start, stop, deploy, clean, configure, "
            "or contact an external service."
        ),
        "secret_boundary": (
            "Structured output never includes credentials; --show-secrets requires an "
            "interactive local text terminal."
        ),
        "known_difference": (
            "The legacy command's update check is intentionally excluded from Python until "
            "a reviewed release-manifest contract exists."
        ),
        "fixture_tests": (
            "tests/unit/test_cli_observe.py",
            "tests/unit/test_cluster_status.py",
            "tests/unit/test_bash_v1.py",
        ),
        "remaining_exit_criteria": (
            "Side-by-side non-live output/state comparison against a versioned shared fixture.",
            "Approved supported-host matrix and legacy-removal decision.",
        ),
    },
}


def names() -> tuple[str, ...]:
    """Return stable capability identifiers in review order."""
    return tuple(sorted(CAPABILITIES))


def describe(name: str) -> dict[str, Any]:
    """Return one immutable migration contract for documentation or tests."""
    try:
        definition = CAPABILITIES[name]
    except KeyError as error:
        raise ValueError(f"unknown migration capability: {name}") from error
    return {
        "schema_version": SCHEMA_VERSION,
        "capability": name,
        **deepcopy(definition),
    }


def validate() -> None:
    """Fail closed if a static migration record omits a review boundary."""
    required = {
        "title",
        "legacy_command",
        "python_command",
        "python_entrypoint",
        "migration_state",
        "inputs",
        "outputs",
        "state_boundary",
        "side_effect_boundary",
        "secret_boundary",
        "known_difference",
        "fixture_tests",
        "remaining_exit_criteria",
    }
    for name, definition in CAPABILITIES.items():
        missing = sorted(required - set(definition))
        if missing:
            raise ValueError(f"migration capability {name} is missing: {', '.join(missing)}")
        for field in ("inputs", "outputs", "fixture_tests", "remaining_exit_criteria"):
            if not definition[field]:
                raise ValueError(f"migration capability {name} requires {field}")
