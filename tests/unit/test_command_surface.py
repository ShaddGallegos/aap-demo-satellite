"""The v2 command surface does not advertise unavailable commands."""

from __future__ import annotations

import re

import pytest

from aap_demo.cli.main import build_parser


def test_unavailable_commands_are_absent_and_parser_refuses_them(capsys) -> None:
    help_text = build_parser().format_help()
    for name in ("addon", "playbooks", "gui", "completion"):
        assert not re.search(rf"^\\s+{name}\\s+", help_text, flags=re.MULTILINE)
        with pytest.raises(SystemExit) as excinfo:
            build_parser().parse_args([name])
        assert excinfo.value.code == 2
        assert f"invalid choice: '{name}'" in capsys.readouterr().err


def test_help_points_to_the_supported_legacy_path() -> None:
    help_text = build_parser().format_help()
    assert "aap-demo-v1 --help" in help_text
    assert "docs/guides/older-command.md" in help_text
