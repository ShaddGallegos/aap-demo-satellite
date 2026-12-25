"""Local-only schema for truthful AI and MCP integration status fixtures.

This module deliberately models evidence metadata, not model configuration or
tool execution.  It cannot contact a provider, start an MCP server, or retain a
credential.
"""

from __future__ import annotations

import re
from copy import deepcopy
from typing import Any, Mapping

from aap_demo.core.errors import UsageError

SCHEMA_VERSION = 1
STATES = frozenset({"unavailable", "configured", "verified", "degraded", "disabled", "unsupported"})
MATURITY = frozenset({"supported", "technology-preview", "experimental", "community", "unknown"})
TOOL_CLASSES = frozenset({"none", "diagnostic-read-only", "approved-changing"})
_IDENTIFIER = re.compile(r"^[a-z][a-z0-9-]{1,63}$")
_SECRET_LIKE = re.compile(
    r"(?:password|secret|token|credential|private[ _-]?key|authorization|://|@[A-Za-z0-9._-]+:)",
    re.IGNORECASE,
)

_REQUIRED_FIELDS = {
    "schema_version",
    "id",
    "product",
    "maturity",
    "state",
    "model_or_provider",
    "tool_class",
    "tool_count",
    "authorization_scope",
    "evidence_state",
    "next_safe_check",
    "external_actions",
}


def fixture() -> dict[str, Any]:
    """Return deterministic non-secret local-only AI integration evidence."""
    record = {
        "schema_version": SCHEMA_VERSION,
        "id": "local-ai-diagnostics",
        "product": "aap-demo local diagnostics",
        "maturity": "experimental",
        "state": "disabled",
        "model_or_provider": "not-configured",
        "tool_class": "none",
        "tool_count": 0,
        "authorization_scope": "local-advisory-only",
        "evidence_state": "not-tested",
        "next_safe_check": "aap-demo check-integrations --json",
        "external_actions": False,
    }
    return validate(record)


def validate(data: Any) -> dict[str, Any]:
    """Validate bounded metadata without storing or acting on it."""
    if not isinstance(data, Mapping):
        raise UsageError("AI integration status must be a mapping")
    supplied = set(data)
    missing = sorted(_REQUIRED_FIELDS - supplied)
    unknown = sorted(supplied - _REQUIRED_FIELDS)
    if missing:
        raise UsageError(
            f"AI integration status is missing required field(s): {', '.join(missing)}"
        )
    if unknown:
        raise UsageError(f"AI integration status has unsupported field(s): {', '.join(unknown)}")
    if data.get("schema_version") != SCHEMA_VERSION:
        raise UsageError("AI integration status schema version is unsupported")
    if data.get("external_actions") is not False:
        raise UsageError("AI integration status requires external_actions: false")
    if not isinstance(data["id"], str) or not _IDENTIFIER.fullmatch(data["id"]):
        raise UsageError("id must be a lowercase non-secret identifier")
    text_fields = (
        "product",
        "model_or_provider",
        "authorization_scope",
        "evidence_state",
        "next_safe_check",
    )
    for field in text_fields:
        if not isinstance(data[field], str) or not data[field].strip():
            raise UsageError(f"{field} must be a non-empty string")
        if _SECRET_LIKE.search(data[field]):
            raise UsageError(f"{field} must not contain a secret, credential, or endpoint")
    if data["maturity"] not in MATURITY:
        raise UsageError("maturity is unsupported")
    if data["state"] not in STATES:
        raise UsageError("state is unsupported")
    if data["tool_class"] not in TOOL_CLASSES:
        raise UsageError("tool_class is unsupported")
    if type(data["tool_count"]) is not int or data["tool_count"] < 0:
        raise UsageError("tool_count must be a non-negative integer")
    if data["tool_class"] == "none" and data["tool_count"] != 0:
        raise UsageError("tool_count must be zero when tool_class is none")
    return deepcopy(dict(data))
