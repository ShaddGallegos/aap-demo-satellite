"""Local provenance for bounded roadmap-executor requests.

This module deliberately records an operator's request; it does not interpret
roadmap prose, install dependencies, edit arbitrary source, or execute an
external action.  Those operations need the reviewed executor workflow and
their own item-specific authority.
"""

from __future__ import annotations

import hashlib
import json
import re
import textwrap
from dataclasses import dataclass
from datetime import datetime, timezone
from pathlib import Path
from typing import Any, Mapping, Optional, Sequence, Union

from aap_demo import scenarios
from aap_demo.core.errors import UsageError
from aap_demo.core.output import is_structured, render

GIT_NOTE_REF = "refs/notes/aap-demo-roadmap-executor"
CHANGELOG_HEADING = "### Roadmap executor authorization records"
DEFAULT_CHANGELOG_ITEM = "roadmap-executor local authorization request"
_BOOLEAN_VALUES = {"true": True, "false": False}
_ASSIGNMENT_KEYS = {
    "item",
    "continue_on_failure",
    "stop_for_approval",
    "changelog_item",
    "development_fixture",
    "development_components",
    "development_component",
    "demo_data",
    "demo_services",
    "synthetic_data",
    "service_adapters",
}
_SERVICE_ADAPTER_CONTRACTS = {
    "aap": ("organization", "project", "inventory", "job_template", "credential"),
    "ao": ("workflow", "approval", "integration_binding"),
    "satellite": ("organization", "content_view", "activation_key", "host_collection"),
    "gitea": ("organization", "repository", "team", "webhook"),
    "grafana": ("folder", "dashboard", "data_source", "service_account"),
}
_SERVICE_ADAPTER_GATES = (
    "approved_target",
    "named_encrypted_vault_credential_reference",
    "service_owner_boundary",
)
_SECRET_LIKE = re.compile(
    r"(?:password|secret|token|credential|private[ _-]?key|pull[ _-]?secret)", re.I
)
_SAFE_ACTOR = re.compile(r"^[A-Za-z0-9][A-Za-z0-9 ._@+-]{0,127}$")


@dataclass(frozen=True)
class ExecutorRequest:
    """A validated, non-secret local executor handoff request."""

    item_limit: Union[int, str]
    continue_on_failure: bool
    stop_for_approval: bool
    changelog_item: str
    development_fixture: Optional[str]
    development_components: tuple[str, ...]
    demo_data: bool
    demo_services: tuple[str, ...]
    synthetic_data: bool
    service_adapters: tuple[str, ...]


def parse_request(assignments: Sequence[str]) -> ExecutorRequest:
    """Parse the explicit ``KEY=VALUE`` contract without accepting aliases."""
    values: dict[str, str] = {}
    component_values: list[str] = []
    for assignment in assignments:
        key, separator, value = assignment.partition("=")
        if not separator or not key or not value:
            if assignment in scenarios.public_scenario_names():
                raise UsageError(
                    f"scenario '{assignment}' must use its named shortcut",
                    hint=f"Use --{assignment}, not a value after --development_fixture=SCENARIO.",
                )
            raise UsageError(
                f"executor option must be KEY=VALUE: {assignment}",
                hint=(
                    "Use item=1, item=all, continue_on_failure=true, "
                    "stop_for_approval=false, or development_fixture=rhis."
                ),
            )
        if key not in _ASSIGNMENT_KEYS:
            raise UsageError(f"unknown executor option: {key}")
        if key == "development_component":
            component_values.append(value)
            continue
        if key in values:
            raise UsageError(f"executor option was supplied more than once: {key}")
        values[key] = value

    raw_limit = values.get("item", "5")
    if raw_limit == "all":
        item_limit: Union[int, str] = "all"
    else:
        try:
            item_limit = int(raw_limit)
        except ValueError as exc:
            raise UsageError("item must be a positive integer or 'all'") from exc
        if item_limit < 1:
            raise UsageError("item must be a positive integer or 'all'")

    def boolean(key: str, default: bool) -> bool:
        raw = values.get(key)
        if raw is None:
            return default
        if raw not in _BOOLEAN_VALUES:
            raise UsageError(f"{key} must be true or false")
        return _BOOLEAN_VALUES[raw]

    changelog_item = values.get("changelog_item", DEFAULT_CHANGELOG_ITEM).strip()
    if not changelog_item:
        raise UsageError("changelog_item cannot be empty")
    if len(changelog_item) > 160:
        raise UsageError("changelog_item must be at most 160 characters")
    if "\n" in changelog_item or "\r" in changelog_item or _SECRET_LIKE.search(changelog_item):
        raise UsageError(
            "changelog_item must be one non-secret line",
            hint="Do not include passwords, tokens, credentials, or other protected values.",
        )

    development_fixture = values.get("development_fixture")
    if development_fixture:
        if development_fixture not in scenarios.public_scenario_names():
            choices = ", ".join(scenarios.public_scenario_names())
            raise UsageError(
                f"unknown development fixture scenario: {development_fixture}",
                hint=f"Choose one of: {choices}.",
            )

    component_values.extend(values.get("development_components", "").split(","))
    development_components = tuple(scenarios.split_products(component_values))
    if development_components and not development_fixture:
        raise UsageError(
            "development components require one development fixture scenario",
            hint="Add --poc, --rhis, or --development_fixture=poc before selecting components.",
        )

    demo_data = boolean("demo_data", False)
    synthetic_data = demo_data or boolean("synthetic_data", False)
    if "demo_services" in values and "service_adapters" in values:
        raise UsageError("use either demo_services or service_adapters, not both")
    raw_services = values.get("service_adapters", values.get("demo_services", ""))
    if raw_services:
        service_adapters = tuple(
            sorted({item.strip().lower() for item in raw_services.split(",") if item.strip()})
        )
        unknown_services = sorted(set(service_adapters) - set(_SERVICE_ADAPTER_CONTRACTS))
        if unknown_services:
            raise UsageError(
                f"unknown service adapter: {', '.join(unknown_services)}",
                hint=f"Choose one or more of: {', '.join(_SERVICE_ADAPTER_CONTRACTS)}.",
            )
    else:
        service_adapters = tuple(_SERVICE_ADAPTER_CONTRACTS) if synthetic_data else ()
    if demo_data and development_fixture != "demo":
        raise UsageError(
            "demo_data=true requires the Demo synthetic fixture",
            hint="Add --demo or development_fixture=demo before requesting generated demo data.",
        )
    if synthetic_data and not development_fixture:
        raise UsageError(
            "synthetic_data=true requires one scenario fixture",
            hint="Add --demo, --poc, --consulting, --aas, --rhis, or --education.",
        )
    if service_adapters and not synthetic_data:
        raise UsageError(
            "service_adapters requires synthetic_data=true",
            hint="Use --synthetic-data with one scenario to generate a local synthetic harness.",
        )

    return ExecutorRequest(
        item_limit=item_limit,
        continue_on_failure=boolean("continue_on_failure", True),
        stop_for_approval=boolean("stop_for_approval", True),
        changelog_item=changelog_item,
        development_fixture=development_fixture,
        development_components=development_components,
        demo_data=demo_data,
        demo_services=service_adapters if demo_data else (),
        synthetic_data=synthetic_data,
        service_adapters=service_adapters,
    )


def find_repository(start: Path) -> Path:
    """Find a source checkout with the two records this command must update."""
    for candidate in (start.resolve(), *start.resolve().parents):
        if (candidate / ".git").exists() and (candidate / "docs" / "CHANGELOG.md").is_file():
            return candidate
    raise UsageError(
        "roadmap executor requires an aap-demo source checkout",
        hint="Run it from a checkout containing .git and docs/CHANGELOG.md.",
    )


def _utc_now() -> str:
    return datetime.now(timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def _actor(env: Mapping[str, str]) -> str:
    """Use an explicit Git identity first, then the local login; never invent one."""
    for key in ("GIT_AUTHOR_NAME", "GIT_COMMITTER_NAME", "USER", "LOGNAME"):
        value = str(env.get(key, "")).strip()
        if value:
            if not _SAFE_ACTOR.fullmatch(value):
                raise UsageError("the local approving user contains unsupported characters")
            return value
    raise UsageError(
        "unable to determine the local approving user",
        hint="Set GIT_AUTHOR_NAME or USER before recording an executor authorization.",
    )


def authorization_record(
    request: ExecutorRequest, *, actor: str, requested_at: Optional[str] = None
) -> dict[str, Any]:
    """Return safe, attributable data suitable for state, notes, and review."""
    recorded_at = requested_at or _utc_now()
    total_admin_override = not request.stop_for_approval
    record = {
        "schema_version": 1,
        "actor": actor,
        "requested_at": recorded_at,
        "item_limit": request.item_limit,
        "continue_on_failure": request.continue_on_failure,
        "stop_for_approval": request.stop_for_approval,
        "changelog_item": request.changelog_item,
        "total_admin_override": total_admin_override,
        "development_fixture": request.development_fixture,
        "development_components": list(request.development_components),
        "demo_data": request.demo_data,
        "demo_services": list(request.demo_services),
        "synthetic_data": request.synthetic_data,
        "service_adapters": list(request.service_adapters),
        "authority_boundary": (
            "Total Admin Override: the invoking user requested that the roadmap "
            "workflow not stop for additional approval prompts. It cannot bypass "
            "a technical control or authority that the local process cannot safely "
            "represent."
            if total_admin_override
            else "Each roadmap item keeps its documented approval and safety boundary."
        ),
    }
    encoded = json.dumps(record, sort_keys=True, separators=(",", ":")).encode("utf-8")
    record["request_id"] = hashlib.sha256(encoded).hexdigest()[:16]
    return record


def note_text(record: Mapping[str, Any]) -> str:
    """Format a human-readable, non-secret Git note."""
    return "\n".join(
        (
            "AAP Demo roadmap executor authorization",
            f"user: {record['actor']}",
            f"date: {record['requested_at']}",
            f"changelog_item: {record['changelog_item']}",
            f"requested_items: {record['item_limit']}",
            f"continue_on_failure: {str(record['continue_on_failure']).lower()}",
            f"stop_for_approval: {str(record['stop_for_approval']).lower()}",
            f"development_fixture: {record['development_fixture'] or 'none'}",
            f"development_components: {','.join(record['development_components']) or 'none'}",
            f"demo_data: {str(record['demo_data']).lower()}",
            f"demo_services: {','.join(record['demo_services']) or 'none'}",
            f"synthetic_data: {str(record['synthetic_data']).lower()}",
            f"service_adapters: {','.join(record['service_adapters']) or 'none'}",
            f"request_id: {record['request_id']}",
            "authority: local request only; item-specific safety and external approvals "
            "remain required.",
        )
    )


def _authorization_line(record: Mapping[str, Any]) -> str:
    changelog_item = textwrap.fill(
        f"Changelog item: {record['changelog_item']}",
        width=120,
        initial_indent="  ",
        subsequent_indent="  ",
    )
    return "\n".join(
        (
            f"- `{record['requested_at']}` — User: `{record['actor']}`",
            changelog_item,
            f"  Requested items: `{record['item_limit']}`; continue on failure: "
            f"`{str(record['continue_on_failure']).lower()}`; stop for approval: "
            f"`{str(record['stop_for_approval']).lower()}`.",
            f"  Request: `{record['request_id']}`.",
            (
                f"  Development fixture: `{record['development_fixture']}` "
                "(synthetic, local-only, and non-production evidence)."
                if record["development_fixture"]
                else "  Development fixture: `none`."
            ),
            (
                "  Development components: `"
                f"{', '.join(record['development_components'])}` (synthetic plan only)."
                if record["development_components"]
                else "  Development components: `none`."
            ),
            (
                "  Synthetic scenario harness: local data and offline adapter contracts for `"
                f"{', '.join(record['service_adapters'])}`."
                if record["synthetic_data"]
                else "  Synthetic scenario harness: `none`."
            ),
        )
    )


def append_changelog_authorization(path: Path, record: Mapping[str, Any]) -> None:
    """Append provenance under Unreleased without touching completed release notes."""
    content = path.read_text(encoding="utf-8")
    unreleased = content.find("## Unreleased")
    if unreleased < 0:
        raise UsageError("CHANGELOG.md has no Unreleased section")
    next_section = content.find("\n## ", unreleased + len("## Unreleased"))
    section_end = len(content) if next_section < 0 else next_section + 1
    section = content[unreleased:section_end]
    line = _authorization_line(record)
    if record["request_id"] in section:
        return
    audit_heading = "## Edit history"
    if audit_heading not in content:
        raise UsageError("CHANGELOG.md has no Edit history section")
    heading = section.find(CHANGELOG_HEADING)
    if heading < 0:
        insertion = f"\n\n{CHANGELOG_HEADING}\n\n{line}\n"
        content = content[:section_end].rstrip() + insertion + content[section_end:].lstrip("\n")
    else:
        heading_end = unreleased + heading + len(CHANGELOG_HEADING)
        next_subheading = content.find("\n### ", heading_end)
        next_top_heading = content.find("\n## ", heading_end)
        candidates = [position for position in (next_subheading, next_top_heading) if position >= 0]
        insertion_at = min(candidates) if candidates else len(content)
        content = (
            content[:insertion_at].rstrip()
            + f"\n\n{line}\n\n"
            + content[insertion_at:].lstrip("\n")
        )
    audit_header = textwrap.fill(
        f"Requested by: {record['actor']} — Change: record local roadmap-executor authorization",
        width=120,
        initial_indent=f"- `{record['requested_at']}` — ",
        subsequent_indent="  ",
    )
    audit_synopsis = textwrap.fill(
        f"Synopsis: {record['changelog_item']} (request `{record['request_id']}`).",
        width=120,
        initial_indent="  ",
        subsequent_indent="  ",
    )
    content = content.rstrip() + f"\n{audit_header}\n{audit_synopsis}\n"
    path.write_text(content, encoding="utf-8")


def _write_request_state(state_dir: Path, record: Mapping[str, Any]) -> Path:
    destination = state_dir / "roadmap-executor" / "latest-request.json"
    destination.parent.mkdir(parents=True, exist_ok=True)
    destination.write_text(json.dumps(record, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    destination.chmod(0o600)
    return destination


def _write_synthetic_scenario_harness(state_dir: Path, record: Mapping[str, Any]) -> Path:
    """Write deterministic local-only scenario artifacts; never contact a service."""
    scenario = str(record["development_fixture"])
    harness_name = "demo-harness" if record["demo_data"] else "scenario-harness"
    destination = state_dir / "roadmap-executor" / harness_name / str(record["request_id"])
    roles = destination / "roles" / "scenario_synthetic_validation" / "tasks"
    playbooks = destination / "playbooks"
    roles.mkdir(parents=True, exist_ok=True)
    playbooks.mkdir(parents=True, exist_ok=True)
    services = list(record["service_adapters"])
    payload = {
        "schema_version": 1,
        "scenario": scenario,
        "external_actions": False,
        "data_classification": "synthetic-non-secret",
        "retention_days": 1,
        "service_adapter_contracts": [
            {
                "service": service,
                "state": "non-live-contract",
                "allowed_object_types": _SERVICE_ADAPTER_CONTRACTS[service],
                "required_live_gates": _SERVICE_ADAPTER_GATES,
                "credential_reference": f"aap_demo.synthetic.{scenario}.{service}",
                "credential_materialized": False,
                "live_mutation_allowed": False,
            }
            for service in services
        ],
        "synthetic_records": [
            {"id": f"{scenario}-record-001", "severity": "low", "status": "resolved"},
            {"id": f"{scenario}-record-002", "severity": "medium", "status": "open"},
            {"id": f"{scenario}-record-003", "severity": "high", "status": "acknowledged"},
        ],
    }
    (destination / f"synthetic-{scenario}-data.json").write_text(
        json.dumps(payload, indent=2, sort_keys=True) + "\n", encoding="utf-8"
    )
    (roles / "main.yml").write_text(
        "---\n"
        "- name: Assert the synthetic scenario boundary\n"
        "  ansible.builtin.assert:\n"
        "    that:\n"
        "      - synthetic_harness_external_actions == false\n"
        "  no_log: true\n\n"
        "- name: Report synthetic scenario verification\n"
        "  ansible.builtin.debug:\n"
        "    msg:\n"
        "      status: verified-synthetic-local-only\n"
        f"      scenario: {scenario}\n"
        f"      services: {json.dumps(services)}\n"
        "      outcome: No AAP, AO, Satellite, Gitea, Grafana, credential, or target changed.\n",
        encoding="utf-8",
    )
    (playbooks / "validate-synthetic-scenario.yml").write_text(
        "---\n"
        "- name: Validate generated synthetic scenario artifacts\n"
        "  hosts: localhost\n"
        "  connection: local\n"
        "  gather_facts: false\n"
        "  vars:\n"
        "    synthetic_harness_external_actions: false\n"
        "  tasks:\n"
        "    - name: Load the generated synthetic scenario role\n"
        "      ansible.builtin.include_role:\n"
        '        name: "{{ playbook_dir }}/../roles/scenario_synthetic_validation"\n',
        encoding="utf-8",
    )
    for path in destination.rglob("*"):
        if path.is_file():
            path.chmod(0o600)
    for path in (
        destination,
        destination / "roles",
        destination / "roles" / "scenario_synthetic_validation",
        roles,
        playbooks,
    ):
        path.chmod(0o700)
    return destination


def record_local_request(
    ctx: Any, request: ExecutorRequest, *, start: Optional[Path] = None
) -> dict[str, Any]:
    """Record the request and Git provenance; never execute roadmap work."""
    root = find_repository(start or Path.cwd())
    record = authorization_record(request, actor=_actor(ctx.env))
    head = ctx.runner.run(["git", "-C", str(root), "rev-parse", "--verify", "HEAD"], capture=True)
    if not head.ok:
        raise UsageError("roadmap executor requires a checkout with a current Git commit")

    note = ctx.runner.run(
        [
            "git",
            "-C",
            str(root),
            "notes",
            f"--ref={GIT_NOTE_REF}",
            "append",
            "-m",
            note_text(record),
            "HEAD",
        ],
        capture=True,
    )
    if not note.ok:
        raise UsageError(
            "unable to write the local roadmap-executor Git note",
            hint="Check the checkout's Git notes permissions, then retry.",
        )
    append_changelog_authorization(root / "docs" / "CHANGELOG.md", record)
    if request.development_fixture:
        fixture = scenarios.fixture_plan(
            request.development_fixture, request.development_components
        )
        fixture_path = scenarios.write_state(ctx, fixture)
        record["development_fixture_state_path"] = str(fixture_path)
    if request.synthetic_data:
        harness_path = _write_synthetic_scenario_harness(ctx.paths.state_dir, record)
        record["synthetic_harness_path"] = str(harness_path)
        if request.demo_data:
            record["demo_harness_path"] = str(harness_path)
    state_path = _write_request_state(ctx.paths.state_dir, record)
    record["repository"] = root.name
    record["state_path"] = str(state_path)
    record["git_note_ref"] = GIT_NOTE_REF
    return record


def execute(ctx: Any, assignments: Sequence[str]) -> int:
    """CLI entry point for the hidden executor-control command."""
    request = parse_request(assignments)
    record = record_local_request(ctx, request)
    if record["total_admin_override"] and not is_structured(ctx.output):
        ctx.console.warn(
            "TAO active: continuing past roadmap approval prompts is requested; "
            "technical and external safety controls remain enforced."
        )
    render(
        ctx.console,
        record,
        output=ctx.output if is_structured(ctx.output) else "yaml",
        text=lambda: _human_summary(record),
    )
    return 0


def _human_summary(record: Mapping[str, Any]) -> str:
    """Give an operator the next safe action without burying it in YAML."""
    fixture_line = (
        "Development fixture: "
        f"{record['development_fixture']} (saved as local simulated scenario state).\n"
        "Development components: "
        f"{', '.join(record['development_components']) or 'profile defaults'} "
        "(synthetic plan only).\n"
        "Next: run `aap-demo scenario test` to validate the fixture.\n"
        if record["development_fixture"]
        else "Development fixture: none (add --development_fixture=rhis for a local test path).\n"
    )
    harness_line = (
        "Synthetic scenario harness: generated local-only scaffolds for "
        f"{', '.join(record['service_adapters'])}; run the generated playbook to validate them.\n"
        f"Synthetic scenario harness path: {record['synthetic_harness_path']}\n"
        if record["synthetic_data"]
        else (
            "Synthetic scenario harness: none "
            "(add --synthetic-data with one scenario to generate one).\n"
        )
    )
    return (
        "Recorded local roadmap-executor request; no roadmap item, target, or service ran.\n"
        f"User: {record['actor']}\n"
        f"Requested items: {record['item_limit']}\n"
        f"Git note: {record['git_note_ref']} (push this ref separately when sharing notes)\n"
        f"{fixture_line}"
        f"{harness_line}"
        "TAO requests bypass of roadmap approval prompts only; technical and external controls "
        "remain enforced."
    )
