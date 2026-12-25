"""CLI surface parity with the bash tool.

``BASH_COMMANDS`` is the bash command set this CLI owns. ``--help`` must name
those commands and keep the ENVIRONMENT / EXAMPLES / REQUIREMENTS trailer.
"""

from __future__ import annotations

import io
from typing import List

import pytest

from aap_demo.cli.main import _rewrite_hidden_executor, build_parser, run
from aap_demo.core.console import RecordingConsole

#: Command names from bash ``show_help`` that this CLI owns.
#: ``test`` was removed upstream (#184). ``fleet`` and ``wire`` stay bash-only
#: until the Python addon platform replaces them.
BASH_COMMANDS = [
    "deploy",
    "status",
    "clean",
    "watch",
    "redeploy",
    "idle",
    "diagnose",
    "must-gather",
    "enable",
    "disable",
    "redhat-status",
    "config",
    "update",
    "version",
    "help",
    "create",
    "destroy",
    "stop",
    "start",
    "ssh",
    "repair",
    "setup",
    "kubeconfig",
    "redeploy-all",
]

#: Aliases the bash dispatch case accepts.
BASH_ALIASES = {"rh-status": "redhat-status", "deploy-all": "deploy"}

#: New supported commands in the rewrite. Unimplemented placeholders are kept
#: out of this list and the parser's normal help until they have behavior.
NEW_COMMANDS = ["oc", "fleet", "dashboard", "contract"]


@pytest.fixture(scope="module")
def help_text() -> str:
    return build_parser().format_help()


@pytest.fixture(scope="module")
def subcommands() -> List[str]:
    import argparse

    parser = build_parser()
    for action in parser._actions:
        if isinstance(action, argparse._SubParsersAction):
            return list(action.choices)
    raise AssertionError("the root parser has no subparsers")


@pytest.mark.parametrize("command", BASH_COMMANDS)
def test_every_bash_command_exists(command: str, subcommands: List[str]) -> None:
    assert command in subcommands


@pytest.mark.parametrize("command", BASH_COMMANDS)
def test_every_bash_command_is_listed_in_help(command: str, help_text: str) -> None:
    assert command in help_text


@pytest.mark.parametrize("alias,target", sorted(BASH_ALIASES.items()))
def test_aliases_resolve(alias: str, target: str, subcommands: List[str]) -> None:
    assert alias in subcommands


@pytest.mark.parametrize("command", NEW_COMMANDS)
def test_new_commands_exist(command: str, subcommands: List[str]) -> None:
    assert command in subcommands


def test_help_carries_the_bash_trailer_sections(help_text: str) -> None:
    for block in ("ENVIRONMENT:", "EXAMPLES:", "REQUIREMENTS:"):
        assert block in help_text


def test_help_keeps_the_bash_examples(help_text: str) -> None:
    for example in (
        "aap-demo create",
        "aap-demo deploy",
        "aap-demo status",
        "aap-demo scenario list",
        "aap-demo stop",
        "aap-demo start",
        "aap-demo ssh",
        "aap-demo oc cluster-info",
    ):
        assert example in help_text


def test_help_keeps_the_bash_requirements(help_text: str) -> None:
    assert "OpenShift Local" in help_text
    assert "libvirt-daemon" in help_text
    assert "kubectl" in help_text
    assert "pull-secret" in help_text
    assert "~/.config/aap-demo/pull-secret.txt" in help_text
    assert "used automatically" in help_text


def test_help_title_matches_bash(help_text: str) -> None:
    assert "aap-demo - Deploy AAP 2.7 to OpenShift Local" in help_text


# -- global option parity -------------------------------------------


@pytest.mark.parametrize(
    "argv",
    [
        ["--context=foo", "version"],
        ["--context", "foo", "version"],
        ["--kubeconfig=/tmp/kc", "version"],
        ["--kubeconfig", "/tmp/kc", "version"],
        ["-n", "other", "version"],
        ["--namespace=other", "version"],
    ],
)
def test_both_equals_and_space_forms_parse(argv: List[str]) -> None:
    build_parser().parse_args(argv)


def test_branch_flag_is_gone() -> None:
    parser = build_parser()
    with pytest.raises(SystemExit):
        parser.parse_args(["--branch", "main", "version"])


def test_oc_forwards_its_flags_instead_of_treating_them_as_aap_demo_options() -> None:
    args = build_parser().parse_args(["oc", "get", "pods", "-n", "aap", "--context", "other"])
    assert args.command == "oc"
    assert args.oc_args == ["get", "pods", "-n", "aap", "--context", "other"]


def test_unknown_command_is_a_usage_error() -> None:
    with pytest.raises(SystemExit) as excinfo:
        build_parser().parse_args(["nonesuch"])
    assert excinfo.value.code == 2


def test_hidden_roadmap_executor_flag_is_accepted_but_absent_from_normal_help() -> None:
    args = build_parser().parse_args(_rewrite_hidden_executor(["--aap-roadmap-executor", "item=1"]))
    assert args.command == "_roadmap-executor"
    assert args.executor_options == ["item=1"]
    assert "aap-roadmap-executor" not in build_parser().format_help()


def test_hidden_roadmap_executor_accepts_the_admin_subcommand_and_long_options() -> None:
    args = build_parser().parse_args(
        _rewrite_hidden_executor(
            [
                "aap-roadmap-executor",
                "--items=all",
                "--continue_on_failure=true",
                "--stop_for_approval=false",
            ]
        )
    )
    assert args.command == "_roadmap-executor"
    assert args.executor_options == [
        "item=all",
        "continue_on_failure=true",
        "stop_for_approval=false",
    ]


def test_hidden_roadmap_executor_accepts_a_local_development_fixture() -> None:
    args = build_parser().parse_args(
        _rewrite_hidden_executor(
            ["aap-roadmap-executor", "--items=1", "--development_fixture=rhis"]
        )
    )

    assert args.executor_options == ["item=1", "development_fixture=rhis"]


def test_hidden_roadmap_executor_accepts_human_scenario_and_component_shortcuts() -> None:
    args = build_parser().parse_args(
        _rewrite_hidden_executor(
            ["aap-roadmap-executor", "--items=all", "--poc", "--lightwell", "--aap"]
        )
    )

    assert args.executor_options == [
        "item=all",
        "development_fixture=poc",
        "development_component=lightwell",
        "development_component=aap",
    ]


def test_hidden_roadmap_executor_accepts_the_synthetic_demo_harness_shortcuts() -> None:
    args = build_parser().parse_args(
        _rewrite_hidden_executor(
            ["aap-roadmap-executor", "--items=1", "--demo", "--demo-data", "--demo-services=aap,ao"]
        )
    )

    assert args.executor_options == [
        "item=1",
        "development_fixture=demo",
        "demo_data=true",
        "demo_services=aap,ao",
    ]


def test_hidden_roadmap_executor_accepts_a_generic_synthetic_scenario_harness() -> None:
    args = build_parser().parse_args(
        _rewrite_hidden_executor(
            [
                "aap-roadmap-executor",
                "--items=1",
                "--aas",
                "--synthetic-data",
                "--service-adapters=aap,ao",
            ]
        )
    )

    assert args.executor_options == [
        "item=1",
        "development_fixture=aas",
        "synthetic_data=true",
        "service_adapters=aap,ao",
    ]


def test_status_accepts_the_explicit_interactive_secret_opt_in() -> None:
    args = build_parser().parse_args(["status", "--show-secrets"])
    assert args.show_secrets is True


def test_dashboard_accepts_a_port_and_browser_opt_out() -> None:
    args = build_parser().parse_args(["dashboard", "--port", "9876", "--no-open"])

    assert args.port == 9876
    assert args.no_open is True


def test_contract_surface_requires_one_allowlisted_non_live_contract() -> None:
    parser = build_parser()
    args = parser.parse_args(["contract", "fixture", "--kind", "scenario-isolation"])

    assert args.contract_action == "fixture"
    assert args.kind == "scenario-isolation"
    with pytest.raises(SystemExit):
        parser.parse_args(
            ["contract", "validate", "--kind", "not-a-contract", "--file", "PLAN.yml"]
        )


def test_help_separates_current_installers_from_compatibility_profiles() -> None:
    parser = build_parser()

    root_help = parser.format_help()
    command_action = next(action for action in parser._actions if action.dest == "command")
    create_help = command_action.choices["create"].format_help()

    assert "CURRENT V2 INSTALL EXAMPLES:" in root_help
    assert "aap-demo-v1 create --rhis" in root_help
    assert "does not accept v1 product-profile flags" in create_help


def test_scenario_help_and_describe_expose_profile_selection_guidance() -> None:
    parser = build_parser()
    scenario_action = next(action for action in parser._actions if action.dest == "command")
    scenario_parser = scenario_action.choices["scenario"]
    help_text = scenario_parser.format_help()
    assert "scenario describe --scenario rhis" in help_text
    assert "All scenario commands are non-live" in help_text

    args = parser.parse_args(["scenario", "describe", "--scenario", "rhis", "--output", "json"])
    assert args.scenario_action == "describe"
    assert args.scenario == "rhis"
    assert args.output == "json"


def test_scenario_approve_requires_one_allowlisted_roadmap_id() -> None:
    parser = build_parser()
    args = parser.parse_args(["scenario", "approve", "--roadmap-id", "RM-AUTO-01"])
    assert args.scenario_action == "approve"
    assert args.roadmap_id == "RM-AUTO-01"
    with pytest.raises(SystemExit):
        parser.parse_args(["scenario", "approve", "--roadmap-id", "RM-UNKNOWN"])


def test_scenario_approval_status_requires_an_exact_scope() -> None:
    parser = build_parser()
    args = parser.parse_args(
        [
            "scenario",
            "approval-status",
            "--roadmap-id",
            "RM-AUTO-01",
            "--scenario",
            "rhis",
            "--boundary",
            "local",
        ]
    )
    assert args.scenario_action == "approval-status"
    assert args.scenario == "rhis"
    with pytest.raises(SystemExit):
        parser.parse_args(
            ["scenario", "approval-status", "--roadmap-id", "RM-AUTO-01", "--scenario", "rhis"]
        )


def test_scenario_fixture_requires_an_explicit_profile_and_can_be_recorded() -> None:
    parser = build_parser()
    args = parser.parse_args(["scenario", "fixture", "--scenario", "rhis", "--record", "--yes"])
    assert args.scenario_action == "fixture"
    assert args.scenario == "rhis"
    assert args.record is True
    with pytest.raises(SystemExit):
        parser.parse_args(["scenario", "fixture"])


# -- dispatch ---------------------------------------------------------------


def test_no_args_shows_the_welcome_banner(tmp_path, capsys) -> None:
    rc = run([], env={"AAP_DEMO_DIR": str(tmp_path), "QUIET": ""})
    out = capsys.readouterr().out
    assert rc == 0
    assert "aap-demo - Deploy AAP 2.7 to OpenShift Local" in out
    assert "aap-demo create" in out
    assert "pull-secret.txt" in out
    assert "config set pull-secret" in out


def test_welcome_names_the_xdg_pull_secret(tmp_path, capsys) -> None:
    home = tmp_path / "home"
    home.mkdir()
    rc = run([], env={"HOME": str(home), "QUIET": ""})
    out = capsys.readouterr().out
    assert rc == 0
    assert "~/.config/aap-demo/pull-secret.txt" in out
    assert "config set pull-secret" in out


def test_welcome_skips_the_pull_secret_hint_when_the_file_is_already_there(
    tmp_path, capsys
) -> None:
    (tmp_path / "pull-secret.txt").write_text("{}\n")
    rc = run([], env={"AAP_DEMO_DIR": str(tmp_path), "HOME": str(tmp_path), "QUIET": ""})
    out = capsys.readouterr().out
    assert rc == 0
    assert "Save it as" not in out


def test_quiet_silences_the_welcome_banner(tmp_path, capsys) -> None:
    rc = run([], env={"AAP_DEMO_DIR": str(tmp_path), "QUIET": "1"})
    captured = capsys.readouterr()
    assert rc == 0
    assert captured.out == ""
    assert captured.err == ""


def test_help_command_prints_help(tmp_path, capsys) -> None:
    rc = run(["help"], env={"AAP_DEMO_DIR": str(tmp_path)})
    assert rc == 0
    assert "<COMMAND>" in capsys.readouterr().out


def test_version_command_reports_the_package_version(tmp_path, capsys) -> None:
    from aap_demo import __version__

    rc = run(["version"], env={"AAP_DEMO_DIR": str(tmp_path)})
    assert rc == 0
    assert __version__ in capsys.readouterr().out


def test_version_command_supports_json(tmp_path, capsys) -> None:
    import json

    rc = run(["--output", "json", "version"], env={"AAP_DEMO_DIR": str(tmp_path)})
    assert rc == 0
    payload = json.loads(capsys.readouterr().out)
    assert payload["version"]


def test_set_requires_key_value(tmp_path, capsys) -> None:
    from aap_demo.cli.main import main

    rc = main(["--set", "BROKEN", "version"])
    assert rc == 2
    assert "KEY=VALUE" in capsys.readouterr().err


def test_console_ascii_fallback_when_the_stream_cannot_encode() -> None:
    from aap_demo.core.console import ASCII_GLYPHS, Console

    stream = io.TextIOWrapper(io.BytesIO(), encoding="ascii")
    console = Console(stdout=stream, env={})
    assert console.glyphs == ASCII_GLYPHS


def test_recording_console_captures_streams() -> None:
    console = RecordingConsole()
    console.success("done")
    console.warn("careful")
    assert "done" in console.stdout
    assert "careful" in console.stderr


def test_diagnose_has_no_ai_flag(capsys: pytest.CaptureFixture[str]) -> None:
    with pytest.raises(SystemExit) as caught:
        build_parser().parse_args(["diagnose", "--ai"])
    assert caught.value.code == 2
    assert "--ai" in capsys.readouterr().err
