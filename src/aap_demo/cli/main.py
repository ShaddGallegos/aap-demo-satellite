"""Root command group, global options, and dispatch.

``--help`` is framework-generated. It keeps the bash command set and the
ENVIRONMENT / EXAMPLES / REQUIREMENTS trailer. Bash ``show_help`` groups
that command set by task.
"""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path
from typing import Any, Dict, List, Mapping, Optional, Sequence, Tuple

from aap_demo import operation_contracts as contracts_mod
from aap_demo import scenarios as scenarios_mod
from aap_demo.cli import addons as addons_cli
from aap_demo.cli import lifecycle, observe, ops
from aap_demo.cli._schema_args import add_schema_arguments, collect_overrides
from aap_demo.cluster import preflight
from aap_demo.cluster import pull_secret as pull_secret_mod
from aap_demo.core import bash_v1, migration, schema
from aap_demo.core import config as config_mod
from aap_demo.core import output as output_mod
from aap_demo.core import version as version_mod
from aap_demo.core.console import Console
from aap_demo.core.context import AppContext
from aap_demo.core.errors import AapDemoError, ConfigError, UsageError
from aap_demo.core.events import ConsoleSink, EventEmitter
from aap_demo.core.paths import Paths, resolve_paths
from aap_demo.core.secrets import SecretStore
from aap_demo.exec.runner import SubprocessRunner

PROG = "aap-demo"

DESCRIPTION = "aap-demo - Deploy AAP 2.7 to OpenShift Local"

EPILOG = """\
ENVIRONMENT:
    AAP_DEMO_DIR            Collapse config/state/cache back under one directory
    AAP_DEMO_CONFIG         Explicit config file (same as --config)
    AAP_DEMO_KUBECONFIG     Kubeconfig path override
    AAP_DEMO_SKIP_MIGRATION Skip the one-time legacy-config migration
    NAMESPACE, QUIET, FORCE Legacy equivalents of --namespace, --quiet, --force

CURRENT V2 INSTALL EXAMPLES:
    aap-demo create --preset microshift
        Create the local cluster. `create --help` lists CPU, memory, disk,
        pull-secret, and AAP deployment settings.
    aap-demo deploy --cr controller --channel stable-2.7
        Install the controller-only AAP topology after the cluster is ready.
    aap-demo enable fleet
        Install the supported practice-node capability.
    aap-demo enable product-demos
        Install the supported Ansible product demo capability.
    aap-demo status && aap-demo dashboard --no-open
        Verify local status, then start the localhost dashboard without opening a browser.

NON-LIVE SCENARIO EXAMPLES:
    aap-demo scenario list
    aap-demo scenario describe --scenario rhis
    aap-demo scenario plan --scenario poc --product aap,satellite --openshift sno
    aap-demo scenario fixture --scenario rhis --record --yes
    aap-demo scenario test
        Scenario commands render, record, or validate local planning state only.
        They do not install products or connect to a target.

COMMON OPERATIONS:
    aap-demo status
    aap-demo stop
    aap-demo start
    aap-demo ssh
    aap-demo oc cluster-info

COMPATIBILITY PROFILE EXAMPLES:
    aap-demo-v1 create --satellite
    aap-demo-v1 create --ansible --satellite --sno
    aap-demo-v1 create --rhis
    aap-demo-v1 create --lightwell --sno
        These wider profile switches are not implemented by v2 yet. Run
        `aap-demo-v1 --help` first to review its supported flags and prerequisites.

REQUIREMENTS:
    - OpenShift Local - https://console.redhat.com/openshift/create/local
    - On Linux: libvirt-daemon, libvirt-daemon-driver-storage, qemu-kvm

    For all deployments:
    - kubectl
    - Pull secret from https://console.redhat.com/openshift/install/pull-secret
      Save it as ~/.config/aap-demo/pull-secret.txt and it is used automatically.
      pull-secret.json there, or either name in ~/.local/state/aap-demo, also works.
      Or pass --pull-secret PATH, or: aap-demo config set pull-secret PATH
      One command can override that with AAP_DEMO_PULL_SECRET.
      XDG_CONFIG_HOME, XDG_STATE_HOME, or AAP_DEMO_DIR moves those directories.

COMPATIBILITY:
    Features not shown above are not available in this command yet. Use
    aap-demo-v1 --help when it is installed; see docs/guides/older-command.md.
"""

WELCOME = """\
aap-demo - Deploy AAP 2.7 to OpenShift Local

Run 'aap-demo help' for the full command reference, or start with:
    aap-demo create      Create the OpenShift Local cluster
    aap-demo deploy      Deploy AAP 2.7
    aap-demo status      Show cluster and AAP status
"""

DISCLAIMER = (
    "aap-demo is a community demo tool. It is not supported by Red Hat and is "
    "not intended for production use."
)


class _VersionAction(argparse.Action):
    """``-V``: the same version line as ``aap-demo version``.

    Built only when ``-V`` is given, so a checkout's ``git`` call does not run
    on every command.
    """

    def __init__(self, option_strings: Sequence[str], dest: str, **kwargs: Any) -> None:
        kwargs.setdefault("nargs", 0)
        kwargs.setdefault("default", argparse.SUPPRESS)
        super().__init__(option_strings, dest, **kwargs)

    def __call__(self, parser: argparse.ArgumentParser, *_args: Any, **_kwargs: Any) -> None:
        info = version_mod.version_info()
        # stdout, like argparse's own version action.
        sys.stdout.write(f"aap-demo {info.full_version or info.version}\n")
        sys.stdout.flush()
        parser.exit()


class _Formatter(argparse.RawDescriptionHelpFormatter):
    def __init__(self, prog: str) -> None:
        super().__init__(prog, max_help_position=28, width=100)


def _add_global_options(
    parser: argparse.ArgumentParser, resolved: Mapping[str, Any], suppress: bool
) -> None:
    """Global options: the schema-derived ones plus the CLI-only allowlist."""
    add_schema_arguments(parser, "core", resolved=resolved.get("core", {}), suppress=suppress)
    default = argparse.SUPPRESS if suppress else None
    parser.add_argument(
        "--kubeconfig", metavar="PATH", default=default, help="Path to a kubeconfig file"
    )
    parser.add_argument("--context", metavar="NAME", default=default, help="kubectl context to use")
    parser.add_argument("--config", metavar="PATH", default=default, help="Explicit config file")
    parser.add_argument(
        "--output",
        choices=("rich", "basic", "json", "yaml"),
        default=argparse.SUPPRESS if suppress else resolved.get("core", {}).get("output", "rich"),
        help="Presentation: rich (live, default), basic (plain log), json, or yaml",
    )
    parser.add_argument(
        "-q", "--quiet", action="store_true", default=default, help="Silence all output"
    )
    parser.add_argument(
        "--force",
        action="store_true",
        default=default,
        help="Force the action even if it already exists",
    )
    parser.add_argument(
        "-y", "--yes", action="store_true", default=default, help="Assume yes for confirmations"
    )
    parser.add_argument(
        "-v", "--verbose", action="store_true", default=default, help="Show command output"
    )
    parser.add_argument(
        "--set",
        metavar="KEY=VALUE",
        action="append",
        default=argparse.SUPPRESS if suppress else [],
        help="Set an environment variable for this run (repeatable)",
    )


def build_parser(
    resolved: Optional[Mapping[str, Any]] = None, *, suppress: bool = False
) -> argparse.ArgumentParser:
    values: Mapping[str, Any] = resolved or schema.defaults()

    globals_parser = argparse.ArgumentParser(add_help=False)
    _add_global_options(globals_parser, values, suppress)

    parser = argparse.ArgumentParser(
        prog=PROG,
        description=DESCRIPTION,
        epilog=EPILOG,
        formatter_class=_Formatter,
        parents=[globals_parser],
    )
    parser.add_argument(
        "-V",
        "--version",
        action=_VersionAction,
        help="Show aap-demo version and exit",
    )

    sub = parser.add_subparsers(dest="command", metavar="<COMMAND>")

    def add(name: str, help_text: str, **kwargs: Any) -> argparse.ArgumentParser:
        return sub.add_parser(
            name,
            help=help_text,
            description=help_text,
            parents=[globals_parser],
            formatter_class=_Formatter,
            **kwargs,
        )

    # -- cluster lifecycle --------------------------------------------------
    p = add("create", "Create OpenShift Local cluster")
    add_schema_arguments(p, "crc", resolved=values.get("crc", {}), suppress=suppress)
    add_schema_arguments(p, "deploy", resolved=values.get("deploy", {}), suppress=suppress)
    add_schema_arguments(p, "trust", resolved=values.get("trust", {}), suppress=suppress)
    p.epilog = """\
CREATE EXAMPLES:
    aap-demo create --preset microshift
    aap-demo create --cpus 8 --memory 24576 --disk 120 --pv-size 80
    aap-demo create --pull-secret ~/.config/aap-demo/pull-secret.txt

`create` creates the local cluster. It does not accept v1 product-profile flags
such as --rhis, --satellite, or --lightwell. Use `aap-demo-v1 --help` for those
compatibility profiles, or use `aap-demo scenario plan` for a non-live plan.
"""
    p.set_defaults(func=lifecycle.create)

    p = add("destroy", "Delete local cluster (--reset also clears config)")
    p.add_argument("--reset", action="store_true", help="Also clear aap-demo configuration")
    p.set_defaults(func=lifecycle.destroy)

    add("stop", "Stop local cluster gracefully").set_defaults(func=lifecycle.stop)
    add("start", "Start stopped cluster (re-applies CoreDNS config)").set_defaults(
        func=lifecycle.start
    )
    add("repair", "Repair cluster after crash").set_defaults(func=lifecycle.repair)
    add("setup", "Run setup only (storage, coredns)").set_defaults(func=lifecycle.setup)
    add("redeploy-all", "Destroy cluster and redeploy fresh").set_defaults(
        func=lifecycle.redeploy_all
    )

    # -- AAP lifecycle ------------------------------------------------------
    p = add("deploy", "Deploy AAP 2.7 (operator + CR)", aliases=["deploy-all"])
    add_schema_arguments(p, "deploy", resolved=values.get("deploy", {}), suppress=suppress)
    p.epilog = """\
DEPLOY EXAMPLES:
    aap-demo deploy --cr controller --channel stable-2.7
    aap-demo deploy --pull-secret ~/.config/aap-demo/pull-secret.txt
    aap-demo deploy --manifest ~/Downloads/manifest.zip --auto-license

`--auto-license` uses subscription capacity and is off by default. Review the
manifest and subscription authority before using it. `deploy --help` lists each
supported AAP topology; it does not install a scenario profile.
"""
    p.set_defaults(func=lifecycle.deploy)

    add("clean", "Remove AAP deployment").set_defaults(func=lifecycle.clean)
    add("redeploy", "Clean AAP and redeploy").set_defaults(func=lifecycle.redeploy)

    # -- observation --------------------------------------------------------
    p = add("status", "Show cluster and AAP status")
    p.add_argument(
        "--show-secrets",
        action="store_true",
        help="Reveal credentials only to an interactive terminal",
    )
    p.set_defaults(func=observe.status)
    add("watch", "Watch AAP deployment status").set_defaults(func=observe.watch)

    add("diagnose", "Check environment health and identify common issues").set_defaults(
        func=observe.diagnose
    )

    p = add("must-gather", "Collect AAP and cluster diagnostics")
    p.add_argument("dest", nargs="?", metavar="DIR", help="Output directory")
    p.set_defaults(func=observe.must_gather)

    # -- operations ---------------------------------------------------------
    p = add("idle", "Scale down/up AAP to save resources")
    p.add_argument(
        "state", nargs="?", choices=("true", "false"), help="No arg shows the current state"
    )
    p.set_defaults(func=ops.idle)

    add("ssh", "SSH into cluster node").set_defaults(func=ops.ssh)
    add("kubeconfig", "Extract and merge kubeconfig").set_defaults(func=ops.kubeconfig)
    # No shared global options: every argument after ``oc``, including ones
    # that look like aap-demo flags, is passed through to the OpenShift CLI.
    oc_parser = sub.add_parser(
        "oc",
        help="Run oc with the aap-demo kubeconfig",
        description=(
            "Run oc with KUBECONFIG set to the aap-demo kubeconfig "
            "(~/.local/state/aap-demo/kubeconfig.microshift by default)."
        ),
        add_help=False,
        formatter_class=_Formatter,
    )
    oc_parser.add_argument("oc_args", nargs=argparse.REMAINDER, help=argparse.SUPPRESS)
    oc_parser.set_defaults(func=ops.oc)
    add("update", "Update aap-demo to the latest release").set_defaults(func=ops.update)
    add("version", "Show aap-demo version and build metadata").set_defaults(func=ops.version)
    p = add("dashboard", "Start or reuse the local aap-demo dashboard")
    p.add_argument(
        "--port",
        metavar="PORT",
        type=int,
        help="Local dashboard port (default: AAP_DEMO_DASHBOARD_PORT or 8765)",
    )
    p.add_argument("--no-open", action="store_true", help="Start without opening a browser")
    p.set_defaults(func=ops.dashboard)
    add("redhat-status", "Check Red Hat registry status", aliases=["rh-status"]).set_defaults(
        func=ops.redhat_status
    )

    # This control surface is intentionally absent from ordinary help. It is a
    # source-checkout-only local provenance command, not a supported deployment
    # workflow or a way to bypass individual roadmap safety decisions.
    executor = sub.add_parser(
        "_roadmap-executor",
        help=argparse.SUPPRESS,
        description=(
            "Record a local roadmap-executor request and Git-note provenance. "
            "Use --items=NUMBER|all, --continue_on_failure=true|false, and "
            "--stop_for_approval=true|false. Add --development_fixture=SCENARIO "
            "or a scenario shortcut such as --poc to save one synthetic, local-only test fixture. "
            "Use --synthetic-data with a scenario to generate a local-only test harness."
        ),
        parents=[globals_parser],
        formatter_class=_Formatter,
    )
    executor.add_argument("executor_options", nargs="*", metavar="KEY=VALUE")
    executor.set_defaults(func=ops.roadmap_executor)

    # -- scenario design ---------------------------------------------------
    p = add("scenario", "Plan, record, and verify a non-live scenario profile")
    p.epilog = """\
SCENARIO QUICK START:
    aap-demo scenario list
    aap-demo scenario describe --scenario rhis
    aap-demo scenario plan --scenario poc --product aap,satellite --openshift sno
    aap-demo scenario fixture --scenario rhis --record --yes
    aap-demo scenario test
    aap-demo scenario configure

All scenario commands are non-live: they do not contact a target, create
infrastructure, or materialize credentials. Use `describe` before selecting a
profile and `plan` before `record --yes`.
"""
    scenario_sub = p.add_subparsers(dest="scenario_action", metavar="<ACTION>")
    scenario_names = scenarios_mod.public_scenario_names()
    scenario_sub.add_parser(
        "list",
        help="List supported profiles with their purpose and boundary",
        description="List the supported non-live scenario profiles.",
        parents=[globals_parser],
        formatter_class=_Formatter,
    ).set_defaults(func=ops.scenario)
    approval_parser = scenario_sub.add_parser(
        "approve",
        help="Record one short-lived local-only roadmap approval",
        description="Interactively record an exact scoped approval in the encrypted Vault.",
        parents=[globals_parser],
        formatter_class=_Formatter,
    )
    approval_parser.add_argument(
        "--roadmap-id",
        choices=tuple(sorted(scenarios_mod.ROADMAP_APPROVAL_POLICIES)),
        required=True,
        help="Roadmap item receiving the approval",
    )
    approval_parser.set_defaults(func=ops.scenario)
    approval_status_parser = scenario_sub.add_parser(
        "approval-status",
        help="Verify one scoped local roadmap approval without exposing Vault values",
        description="Return redacted evidence for a matching current local-only approval.",
        parents=[globals_parser],
        formatter_class=_Formatter,
    )
    approval_status_parser.add_argument(
        "--roadmap-id",
        choices=tuple(sorted(scenarios_mod.ROADMAP_APPROVAL_POLICIES)),
        required=True,
        help="Roadmap item requiring the approval",
    )
    approval_status_parser.add_argument("--scenario", choices=scenario_names, required=True)
    approval_status_parser.add_argument("--boundary", choices=("local", "simulated"), required=True)
    approval_status_parser.set_defaults(func=ops.scenario)
    describe_parser = scenario_sub.add_parser(
        "describe",
        help="Show one profile's differentiator and safe next commands",
        description="Explain one supported non-live scenario profile without changing state.",
        parents=[globals_parser],
        formatter_class=_Formatter,
    )
    describe_parser.add_argument(
        "--scenario",
        choices=scenario_names,
        required=True,
        help="Profile to describe",
    )
    describe_parser.set_defaults(func=ops.scenario)
    scenario_sub.add_parser(
        "configure",
        help="Interactively collect bounded non-secret scenario intake",
        parents=[globals_parser],
        formatter_class=_Formatter,
    ).set_defaults(func=ops.scenario)
    scenario_sub.add_parser(
        "bindings",
        help="Show the redacted AAP/AO/Satellite credential binding plan",
        parents=[globals_parser],
        formatter_class=_Formatter,
    ).set_defaults(func=ops.scenario)
    fixture_parser = scenario_sub.add_parser(
        "fixture",
        help="Render a deterministic local-only scenario fixture for test or demo validation",
        description=(
            "Create a safe, synthetic stand-in for one scenario. It stores no credentials, "
            "customer data, or target inventory and cannot contact or change a target."
        ),
        epilog="""\
FIXTURE QUICK START:
    aap-demo scenario fixture --scenario rhis --record --yes
    aap-demo scenario test
    aap-demo dashboard --no-open

Use --output json when a test script needs the complete fixture. `--record` changes
only local scenario state and requires --yes. A fixture is not deployment evidence.
""",
        parents=[globals_parser],
        formatter_class=_Formatter,
    )
    fixture_parser.add_argument(
        "--scenario",
        choices=(*scenario_names, "all"),
        required=True,
        help="One public scenario, or all for non-recording fixture output",
    )
    fixture_parser.add_argument(
        "--record",
        action="store_true",
        help="Record one synthetic fixture as local scenario state; requires --yes",
    )
    fixture_parser.set_defaults(func=ops.scenario)
    for action, help_text in (
        ("plan", "Render a non-live scenario plan"),
        ("record", "Record approved non-secret scenario intent locally"),
        ("update", "Record an approval-required non-live scenario delta"),
        ("test", "Validate a recorded or supplied scenario profile"),
    ):
        scenario_parser = scenario_sub.add_parser(action, help=help_text, parents=[globals_parser])
        scenario_parser.add_argument(
            "--scenario",
            choices=scenario_names,
            required=action in {"plan", "record"},
        )
        scenario_parser.add_argument(
            "--product",
            action="append",
            default=[],
            metavar="LIST",
            help="Comma-separated approved product identifiers",
        )
        scenario_parser.add_argument(
            "--openshift",
            choices=tuple(sorted(scenarios_mod.OPENSHIFT_CHOICES)),
            default="microshift",
        )
        scenario_parser.add_argument(
            "--platform",
            choices=tuple(sorted(scenarios_mod.PLATFORM_CHOICES)),
            default="auto",
        )
        if action == "update":
            scenario_parser.add_argument(
                "--add-product", action="append", default=[], metavar="LIST"
            )
            scenario_parser.add_argument(
                "--remove-product", action="append", default=[], metavar="LIST"
            )
            scenario_parser.add_argument("--add-node", action="append", default=[], metavar="HOST")
            scenario_parser.add_argument("--add-git", action="append", default=[], metavar="URL")
            scenario_parser.add_argument("--git-auth", choices=("ssh", "token"))
        scenario_parser.set_defaults(func=ops.scenario)
    p.set_defaults(func=ops.scenario)

    # -- decision contracts ------------------------------------------------
    p = add(
        "contract",
        "Describe or validate a non-secret local decision contract",
    )
    p.epilog = """\
CONTRACT QUICK START:
    aap-demo contract list
    aap-demo contract describe --kind scenario-isolation
    aap-demo contract fixture --kind rhis-artifact-evidence --output yaml > PLAN.yml
    aap-demo contract validate --kind rhis-artifact-evidence --file PLAN.yml

Contracts turn deferred decisions into a reviewable local plan. They reject
credential material and always require external_actions: false. They cannot
approve, pull, connect to, install on, configure, reset, or monitor a target.
"""
    contract_sub = p.add_subparsers(dest="contract_action", metavar="<ACTION>")
    contract_sub.add_parser(
        "list",
        help="List local decision-contract kinds",
        parents=[globals_parser],
        formatter_class=_Formatter,
    ).set_defaults(func=ops.contract)
    for action, help_text in (
        ("describe", "Show fields and safe next commands for one contract"),
        ("fixture", "Render deterministic non-secret planning input"),
        ("validate", "Validate one local planning file without storing or acting"),
    ):
        contract_parser = contract_sub.add_parser(
            action,
            help=help_text,
            parents=[globals_parser],
            formatter_class=_Formatter,
        )
        contract_parser.add_argument("--kind", choices=contracts_mod.names(), required=True)
        if action == "validate":
            contract_parser.add_argument("--file", type=Path, required=True, metavar="PLAN.yml")
        contract_parser.set_defaults(func=ops.contract)
    p.set_defaults(func=ops.contract)

    _add_config_command(add, sub)

    # -- addons -------------------------------------------------------------
    p = add("enable", "Enable a v2 capability (omit the name to list supported modes)")
    p.add_argument("addon", nargs="?", help="Addon name; omit to list available addons")
    p.add_argument("addon_args", nargs="*", metavar="ARGS", help="Addon-specific arguments")
    p.add_argument(
        "--refresh-catalog", action="store_true", help="Refresh the operator catalog first"
    )
    p.add_argument("--no-import", action="store_true", help="Skip registering fleet nodes in AAP")
    p.epilog = """\
CAPABILITY EXAMPLES:
    aap-demo enable
    aap-demo enable fleet
    aap-demo enable fleet --no-import
    aap-demo enable product-demos

Only the capabilities listed by `aap-demo enable` are implemented in v2.
Satellite, RHIS, Lightwell, and other broad installer profiles remain on the
compatibility command; use `aap-demo-v1 --help` before selecting one.
"""
    p.set_defaults(func=addons_cli.enable)

    p = add("disable", "Disable an addon")
    p.add_argument("addon", nargs="?", help="Addon name")
    p.add_argument(
        "--purge-creds", action="store_true", help="Also remove stored addon credentials"
    )
    p.set_defaults(func=addons_cli.disable)

    p = add("fleet", "Manage mock Linux nodes registered in AAP")
    p.add_argument(
        "--backend",
        choices=("kube-native",),
        default="kube-native",
        help="Fleet backend (Python v2 supports kube-native)",
    )
    fleet_sub = p.add_subparsers(dest="fleet_action", metavar="<ACTION>")
    fleet_list = fleet_sub.add_parser("list", help="List fleet nodes", parents=[globals_parser])
    fleet_list.add_argument(
        "--backend", choices=("kube-native",), default=argparse.SUPPRESS, help=argparse.SUPPRESS
    )
    fleet_list.set_defaults(func=_fleet_list)
    fleet_add = fleet_sub.add_parser("add", help="Add one fleet node", parents=[globals_parser])
    fleet_add.add_argument(
        "--backend", choices=("kube-native",), default=argparse.SUPPRESS, help=argparse.SUPPRESS
    )
    fleet_add.add_argument("--os", required=True, help="ubi9 or ubi10")
    fleet_add.add_argument("--name", help="Node name (default fleet-<os>)")
    fleet_add.set_defaults(func=_fleet_add)
    fleet_remove = fleet_sub.add_parser(
        "remove", help="Remove one fleet node", parents=[globals_parser]
    )
    fleet_remove.add_argument(
        "--backend", choices=("kube-native",), default=argparse.SUPPRESS, help=argparse.SUPPRESS
    )
    fleet_remove.add_argument("name")
    fleet_remove.set_defaults(func=_fleet_remove)
    fleet_destroy = fleet_sub.add_parser(
        "destroy",
        help="Delete the fleet namespace and its AAP inventory",
        parents=[globals_parser],
    )
    fleet_destroy.add_argument(
        "--backend", choices=("kube-native",), default=argparse.SUPPRESS, help=argparse.SUPPRESS
    )
    fleet_destroy.set_defaults(func=_fleet_destroy)
    p.set_defaults(func=_fleet_list)

    add("help", "Show this help").set_defaults(func=None, command="help")

    return parser


def _add_config_command(add: Any, sub: Any) -> None:
    p = add("config", "Configure aap-demo settings")
    config_sub = p.add_subparsers(dest="config_action", metavar="<ACTION>")

    config_sub.add_parser("list", help="Print the resolved configuration")
    config_sub.add_parser("path", help="Print the config file path")

    get = config_sub.add_parser("get", help="Read one config key")
    get.add_argument("key", metavar="KEY")

    set_cmd = config_sub.add_parser("set", help="Write one config key")
    set_cmd.add_argument("key", metavar="KEY")
    set_cmd.add_argument("value", metavar="VALUE")

    config_sub.add_parser("edit", help="Open the config file in $EDITOR")

    migrate = config_sub.add_parser("migrate", help="Migrate the legacy ~/.aap-demo layout")
    migrate.add_argument(
        "--dry-run", action="store_true", help="Print the plan without touching anything"
    )
    migrate.add_argument("--force", action="store_true", help="Re-run the migration")

    secrets = config_sub.add_parser("secrets", help="Inspect the OS credential store")
    secrets_sub = secrets.add_subparsers(dest="secrets_action", metavar="<ACTION>")
    secrets_sub.add_parser("list", help="List credential names and the backend (never values)")
    secrets_set = secrets_sub.add_parser(
        "set", help="Store a credential (reads from a prompt or stdin)"
    )
    secrets_set.add_argument("name")
    secrets_delete = secrets_sub.add_parser("delete", help="Delete a credential")
    secrets_delete.add_argument("name")
    secrets_sub.add_parser("migrate", help="Import legacy credential files into the keyring")

    p.set_defaults(func=ops.config)


# ---------------------------------------------------------------------------
# Bootstrap
# ---------------------------------------------------------------------------


def _config_path(args_config: Optional[str], env: Mapping[str, str], paths: Paths) -> Path:
    explicit = args_config or env.get("AAP_DEMO_CONFIG")
    return Path(explicit).expanduser() if explicit else paths.config_file


def _config_error_hint(path: Path) -> str:
    return (
        f"Fix {path} with 'aap-demo config edit'. "
        "Environment variables can also set configuration values."
    )


def _runs_without_config(args: argparse.Namespace) -> bool:
    """Commands that must keep working so a user can repair a bad configuration."""
    command = getattr(args, "command", None)
    if command in (None, "help", "version", "dashboard"):
        return True
    return command == "config" and getattr(args, "config_action", None) in ("path", "edit")


def _peek_global(argv: Sequence[str], name: str) -> Optional[str]:
    """Read a global option before the real parser exists (config path, quiet)."""
    for i, token in enumerate(argv):
        if token == name and i + 1 < len(argv):
            return argv[i + 1]
        if token.startswith(name + "="):
            return token.split("=", 1)[1]
    return None


def _apply_set_overrides(pairs: Sequence[str], env: Dict[str, str]) -> None:
    """``--set KEY=VALUE`` replaces bash's blanket ``export "$arg"``."""
    for pair in pairs:
        if "=" not in pair:
            raise UsageError(f"--set expects KEY=VALUE, got: {pair}")
        key, _, value = pair.partition("=")
        env[key] = value


def build_context(
    args: argparse.Namespace,
    *,
    env: Mapping[str, str],
    paths: Paths,
    config: config_mod.Config,
    console: Console,
    runner: Any,
    secrets: SecretStore,
) -> AppContext:
    ctx = AppContext(
        config=config,
        paths=paths,
        console=console,
        runner=runner,
        secrets=secrets,
        env=dict(env),
        output=output_mod.normalize(getattr(args, "output", "rich") or "rich"),
        force=bool(getattr(args, "force", False)),
        assume_yes=bool(getattr(args, "yes", False)),
        verbose=bool(getattr(args, "verbose", False)),
        show_secrets=bool(getattr(args, "show_secrets", False)),
        kubeconfig_override=(
            Path(args.kubeconfig).expanduser() if getattr(args, "kubeconfig", None) else None
        ),
        kube_context=getattr(args, "context", None),
        namespace_explicit=bool(getattr(args, "_namespace_explicit", False)),
        vm_size_explicit=bool(getattr(args, "_vm_size_explicit", False)),
    )
    ctx.events = EventEmitter(sink=ConsoleSink(console, verbose=ctx.verbose))
    return ctx


def _parse(
    argv: Sequence[str], resolved: Mapping[str, Any]
) -> Tuple[argparse.Namespace, argparse.Namespace, argparse.ArgumentParser]:
    parser = build_parser(resolved)
    args = parser.parse_args(list(argv))
    supplied = build_parser(resolved, suppress=True).parse_args(list(argv))
    # Global options live on both the root parser and (via `parents=`) every
    # subparser, so a value typed *before* the subcommand is otherwise clobbered
    # by the subparser's default. The SUPPRESS-default parse holds only what the
    # user actually typed, so overlaying it restores "explicit beats default"
    # regardless of where on the command line the option appeared.
    for key, value in vars(supplied).items():
        setattr(args, key, value)
    return args, supplied, parser


def _rewrite_hidden_executor(argv: Sequence[str]) -> List[str]:
    """Map documented hidden executor forms to an unlisted internal subcommand."""
    selectors = {"--aap-roadmap-executor", "aap-roadmap-executor"}
    aliases = {
        "--item": "item",
        "--items": "item",
        "--continue_on_failure": "continue_on_failure",
        "--stop_for_approval": "stop_for_approval",
        "--changelog_item": "changelog_item",
        "--development_fixture": "development_fixture",
        "--development_components": "development_components",
        "--demo-data": "demo_data",
        "--demo-services": "demo_services",
        "--demo_services": "demo_services",
        "--synthetic-data": "synthetic_data",
        "--service-adapters": "service_adapters",
    }
    scenario_shortcuts = {f"--{name}": name for name in scenarios_mod.public_scenario_names()}
    component_shortcuts = {f"--{name}": name for name in scenarios_mod.KNOWN_PRODUCTS}
    tokens = list(argv)
    positions = [index for index, token in enumerate(tokens) if token in selectors]
    if not positions:
        return tokens
    if len(positions) != 1 or positions[0] != 0:
        raise UsageError(
            "aap-roadmap-executor must be the first and only command selector",
            hint="Use: aap-demo aap-roadmap-executor --items=1",
        )
    rewritten: List[str] = ["_roadmap-executor"]
    for token in tokens[1:]:
        if token == "--demo-data":
            rewritten.append("demo_data=true")
            continue
        if token == "--synthetic-data":
            rewritten.append("synthetic_data=true")
            continue
        if token in scenario_shortcuts:
            rewritten.append(f"development_fixture={scenario_shortcuts[token]}")
            continue
        if token in component_shortcuts:
            rewritten.append(f"development_component={component_shortcuts[token]}")
            continue
        matched = next((option for option in aliases if token.startswith(option + "=")), None)
        if matched:
            rewritten.append(f"{aliases[matched]}={token.partition('=')[2]}")
        elif token in aliases:
            raise UsageError(
                f"{token} requires =VALUE",
                hint="Use: aap-demo aap-roadmap-executor --items=all",
            )
        else:
            rewritten.append(token)
    return rewritten


#: Commands that get bash's ``setup_kubeconfig`` + ``verify_cluster_type``
#: preflight (the ``*`` branch of the dispatch case).
#: Only *ported* commands are listed: an unported command raises
#: ``NotImplementedYetError`` before touching a cluster, so running the
#: preflight for it would turn a clear "not yet implemented" into a spurious
#: kubectl/kubeconfig failure.
#: ``create``/``deploy``/``redeploy``… take ``setup_kubeconfig`` *without* the
#: warning — see :data:`SELF_MANAGED_COMMANDS`.
CLUSTER_COMMANDS = frozenset(
    {
        "status",
        "diagnose",
        "ssh",
        "kubeconfig",
        "redhat-status",
        "rh-status",
        "clean",
        "setup",
        "start",
        "stop",
        "idle",
        "repair",
        "watch",
        "must-gather",
    }
)

#: Bash's *other* preflight branch: these get
#: ``setup_kubeconfig`` but not ``verify_cluster_type``, because they handle
#: cluster state themselves — ``deploy`` starts or creates the cluster rather
#: than warning about it, and printing "No cluster exists" immediately before
#: creating one would contradict the action being taken.
#: ``create`` belongs here too: it builds the cluster, so the "no cluster"
#: warning would contradict the command. ``destroy`` stays out of both sets
#: because bash runs it with no kubeconfig preflight.
SELF_MANAGED_COMMANDS = frozenset({"deploy", "deploy-all", "redeploy", "redeploy-all", "create"})

#: These never talk to the Kubernetes API, so the remote cluster check skips them.
NO_REMOTE_CHECK_COMMANDS = frozenset({"kubeconfig", "ssh", "stop", "redhat-status", "rh-status"})


def _fleet_list(ctx: AppContext, args: argparse.Namespace) -> int:
    from aap_demo.addons import get

    return int(get("fleet").list(ctx, args) or 0)


def _fleet_add(ctx: AppContext, args: argparse.Namespace) -> int:
    from aap_demo.addons import get

    return int(get("fleet").add(ctx, args) or 0)


def _fleet_remove(ctx: AppContext, args: argparse.Namespace) -> int:
    from aap_demo.addons import get

    return int(get("fleet").remove(ctx, args) or 0)


def _fleet_destroy(ctx: AppContext, args: argparse.Namespace) -> int:
    from aap_demo.addons import get

    return int(get("fleet").destroy(ctx, args) or 0)


def _preflight(ctx: AppContext, command: str, args: argparse.Namespace) -> None:
    """Bash's pre-dispatch ``setup_kubeconfig`` + ``verify_cluster_type``."""
    if _addon_needs_cluster(command, args):
        preflight.setup_kubeconfig(ctx)
        preflight.warn_cluster_state(ctx)
        return
    if command in SELF_MANAGED_COMMANDS:
        preflight.setup_kubeconfig(ctx)
        return
    if command not in CLUSTER_COMMANDS:
        return
    preflight.setup_kubeconfig(ctx, guard=command not in NO_REMOTE_CHECK_COMMANDS)
    preflight.warn_cluster_state(ctx)


def _addon_needs_cluster(command: str, args: argparse.Namespace) -> bool:
    """Kubeconfig preflight for addons this command can install.

    ``enable portal`` stays an addon error and does not touch the cluster.
    """
    from aap_demo.addons import needs_cluster

    if command == "fleet":
        return True
    if command in {"enable", "disable"}:
        return needs_cluster(getattr(args, "addon", None))
    return False


def run(
    argv: Optional[Sequence[str]] = None,
    *,
    env: Optional[Mapping[str, str]] = None,
    runner: Optional[Any] = None,
) -> int:
    raw_argv = _rewrite_hidden_executor(list(sys.argv[1:] if argv is None else argv))
    environ: Dict[str, str] = dict(os.environ if env is None else env)

    paths = resolve_paths(environ)
    console = Console(quiet=bool(environ.get("QUIET")), env=environ)
    secrets = SecretStore()

    # The one-time legacy migration runs before config is read, and is cheap on
    # every subsequent invocation because it checks for config.yaml first.
    if not any(token in raw_argv for token in ("-h", "--help")):
        try:
            plan, log = migration.migrate_if_needed(paths, env=environ, secret_store=secrets)
            if plan.reason == "migrate":
                console.info(f"Migrated configuration to {paths.config_file}")
                for line in log:
                    console.detail(line)
                for warning in plan.warnings:
                    console.warn(warning)
        except AapDemoError as exc:
            console.warn(f"configuration migration skipped: {exc.message}")
        except OSError as exc:
            console.warn(f"configuration migration skipped: {exc}")

    config_path = _config_path(_peek_global(raw_argv, "--config"), environ, paths)
    config_error: Optional[ConfigError] = None
    try:
        file_data = config_mod.read_yaml(config_path)
        resolved = config_mod.resolve(file_data=file_data, env=environ, path=config_path)
    except ConfigError as exc:
        # Parsing still needs values for its defaults, so use the schema's. The
        # command is refused below unless it can run without the configuration.
        file_data = {}
        resolved = config_mod.resolve(env={}, path=config_path)
        config_error = ConfigError(exc.message, hint=_config_error_hint(config_path))

    if not raw_argv:
        if config_error is not None:
            console.error(config_error.message, hint=config_error.hint)
        console.notice(DISCLAIMER)
        console.out(WELCOME)
        home = Path(environ.get("HOME") or Path.home())
        configured = str(resolved.get("deploy.pull_secret_path", "") or "")
        note = pull_secret_mod.welcome_note(paths, configured, home)
        if note:
            console.out(note)
        return 0

    args, supplied, parser = _parse(raw_argv, resolved.as_dict())

    if config_error is not None and not _runs_without_config(args):
        raise config_error

    if getattr(args, "command", None) in (None, "help"):
        parser.print_help()
        return 0

    _apply_set_overrides(getattr(args, "set", None) or [], environ)

    overrides = collect_overrides(supplied)
    if config_error is not None:
        console.error(config_error.message, hint=config_error.hint)
        config = resolved
    else:
        config = config_mod.resolve(
            file_data=file_data, env=environ, overrides=overrides, path=config_path
        )

    quiet = bool(getattr(args, "quiet", False)) or bool(config.get("core.quiet"))
    if not quiet:
        bash_v1.maybe_offer(environ)
    presented = output_mod.normalize(getattr(args, "output", "rich") or "rich")
    style = "basic" if output_mod.is_structured(presented) else presented
    console = Console(
        quiet=quiet,
        style=style,
        env=environ,
        structured=output_mod.is_structured(presented),
    )
    secrets = SecretStore(backend=str(config.get("secrets.backend", "auto")))
    args._namespace_explicit = "core" in overrides and "namespace" in overrides["core"]
    args._vm_size_explicit = bool(
        {"cpus", "memory_mb"} & set(overrides.get("crc", {}))
        or {"CRC_CPUS", "CRC_MEMORY"} & set(environ)
    )

    ctx = build_context(
        args,
        env=environ,
        paths=paths,
        config=config,
        console=console,
        runner=runner if runner is not None else SubprocessRunner(),
        secrets=secrets,
    )

    func = getattr(args, "func", None)
    if func is None:
        parser.print_help()
        return 0

    # KUBECONFIG/context preflight, before the command runs a single
    # subprocess — bash does the same from its dispatch block.
    try:
        _preflight(ctx, str(getattr(args, "command", "") or ""), args)
        return int(func(ctx, args) or 0)
    finally:
        ctx.console.finish()


def main(argv: Optional[Sequence[str]] = None, *, runner: Optional[Any] = None) -> int:
    console = Console()
    try:
        return run(argv, runner=runner)
    except AapDemoError as exc:
        console.error(exc.message, hint=exc.hint)
        return exc.exit_code
    except KeyboardInterrupt:  # pragma: no cover - interactive only
        console.err("Interrupted.")
        return 130


if __name__ == "__main__":  # pragma: no cover
    sys.exit(main())
