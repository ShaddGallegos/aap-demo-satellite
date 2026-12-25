"""Tests for non-secret, non-executing AI/MCP integration status metadata."""

from __future__ import annotations

import copy

import pytest

from aap_demo import ai_integration_status as status
from aap_demo.core.errors import UsageError


def test_fixture_is_disabled_local_only_and_non_secret() -> None:
    fixture = status.fixture()

    assert fixture["external_actions"] is False
    assert fixture["state"] == "disabled"
    assert fixture["tool_class"] == "none"
    assert fixture["tool_count"] == 0
    assert status.validate(fixture) == fixture


@pytest.mark.parametrize(
    ("field", "value", "message"),
    [
        ("model_or_provider", "https://model.example.test", "must not contain"),
        ("authorization_scope", "token=unsafe", "must not contain"),
        ("state", "ready", "state is unsupported"),
        ("tool_count", -1, "non-negative"),
    ],
)
def test_status_rejects_unsafe_or_unsupported_values(
    field: str,
    value: object,
    message: str,
) -> None:
    data = status.fixture()
    data[field] = value

    with pytest.raises(UsageError, match=message):
        status.validate(data)


def test_status_rejects_tools_without_a_tool_class_or_external_actions() -> None:
    data = status.fixture()
    data["tool_count"] = 1
    with pytest.raises(UsageError, match="tool_count must be zero"):
        status.validate(data)

    data = copy.deepcopy(status.fixture())
    data["external_actions"] = True
    with pytest.raises(UsageError, match="external_actions: false"):
        status.validate(data)
