"""Non-live scenario profile planning and safe desired-state recording."""

from __future__ import annotations

import json
import os
import re
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Dict, Iterable, Mapping
from urllib.parse import urlparse

import yaml

from aap_demo.core.errors import UsageError

SCENARIOS: Dict[str, Dict[str, Any]] = {
    "demo": {
        "name": "Product demonstration",
        "purpose": "Tell a repeatable product-value story in a safe local lab",
        "differentiator": (
            "Uses deterministic synthetic data; it is not an evaluation or delivery plan"
        ),
        "audience": "Solution architects and sales specialists",
        "security_model": "Isolated local lab with deterministic synthetic data only",
        "dashboard": "Executive value and storytelling",
        "capabilities": [
            "Guided story mode and presenter checklist",
            "Resettable deterministic synthetic data",
            "Business-outcome cards for the selected demo",
        ],
        "products": ["aap", "ao", "eda", "fleet-reporting", "pqc-readiness"],
    },
    "poc": {
        "name": "Proof of concept",
        "purpose": "Prove a bounded set of customer acceptance criteria",
        "differentiator": "Measures an agreed disposable evaluation, not a consulting assessment",
        "audience": "Pre-sales and customer evaluation teams",
        "security_model": "Approved disposable lab; no customer connectivity by default",
        "dashboard": "Acceptance criteria and capacity",
        "capabilities": [
            "Acceptance-criteria and success-metric tracker",
            "Capacity estimate and time-box reminders",
            "Redacted evaluation-evidence export plan",
        ],
        "products": ["aap", "fleet-reporting"],
    },
    "consulting": {
        "name": "Consulting assessment",
        "purpose": "Capture delivery assessment evidence before implementation",
        "differentiator": (
            "Records scoped assessment intent; it does not make a customer connection"
        ),
        "audience": "Consulting and delivery engineers",
        "security_model": (
            "No remote access until customer scope, credentials, and network review exist"
        ),
        "dashboard": "Engagement health and assessment evidence",
        "capabilities": [
            "Discovery questionnaire and architecture decisions",
            "Risk register and assessment findings",
            "Customer handoff-package checklist",
        ],
        "products": ["aap", "satellite", "fleet-reporting"],
    },
    "aas": {
        "name": "Automation as a Service",
        "purpose": "Design a managed automation service with tenant boundaries",
        "differentiator": "Focuses on tenancy and operations, not a single customer evaluation",
        "audience": "Managed service providers and internal operations",
        "security_model": "Tenant isolation, named ownership, and approval-gated connectivity",
        "dashboard": "Tenant NOC/SOC command center",
        "capabilities": [
            "TENANCY intake and tenant-administrator onboarding/offboarding plan",
            "Isolation and service-level-objective checks",
            "Usage, chargeback, and operations-runbook evidence",
        ],
        "products": ["aap", "ao", "eda", "fleet-reporting"],
    },
    "esd": {
        "name": "RHIS — Red Hat Infrastructure Standard",
        "acronym": "RHIS",
        "purpose": "Plan a catalog-driven Red Hat Infrastructure Standard request",
        "differentiator": (
            "Uses an approved RHIS catalog, lease, and rollback intent—not arbitrary installers"
        ),
        "audience": "Infrastructure platform and delivery teams",
        "security_model": "Approved catalog requests with lease and rollback boundaries",
        "dashboard": "RHIS deployment and lease lifecycle",
        "capabilities": [
            "Approved versioned service catalog",
            "Dependency preflight, maintenance, and rollback plan",
            "Deployment, lease, and evidence lifecycle",
        ],
        "products": ["aap", "ao", "satellite", "fleet-reporting"],
    },
    "education": {
        "name": "Education lab",
        "purpose": "Run a guided hands-on learning environment",
        "differentiator": (
            "Separates student identities and learning progress from production-like operations"
        ),
        "audience": "Educators and students",
        "security_model": "Single-server control plane and separate student-lab identities",
        "dashboard": "Classroom progress and guided learning",
        "capabilities": [
            "Course, lab, cohort, and progress plan",
            "Isolated lab reset and instructor-control checklist",
            "Completion and safe grading evidence",
        ],
        "products": ["aap", "fleet-reporting", "pqc-readiness"],
    },
}
SCENARIO_ALIASES = {"rhis": "esd"}
SCENARIO_DASHBOARD_PORTS = {
    "demo": 8765,
    "poc": 8766,
    "consulting": 8767,
    "aas": 8768,
    "esd": 8769,
    "education": 8770,
}

OPENSHIFT_CHOICES = frozenset({"microshift", "sno", "ocp", "none"})
PLATFORM_CHOICES = frozenset(
    {"auto", "libvirt", "vmware", "openshiftvirt", "aws", "gcp", "azure", "bare-metal"}
)
KNOWN_PRODUCTS = frozenset(
    {"aap", "ao", "eda", "satellite", "lightspeed", "lightwell", "pqc-readiness", "fleet-reporting"}
)
_NODE_NAME = re.compile(r"^[A-Za-z0-9][A-Za-z0-9.-]{0,252}$")
_NOTIFICATION_CHANNELS = frozenset({"slack", "mattermost", "pagerduty", "email"})
_CREDENTIAL_CONSUMERS = frozenset({"aap", "ao", "satellite"})
_INTAKE_KEY = re.compile(r"^aap_demo\.scenario\.([a-z]+)\.intake\.[a-z_]+$")

# Approval records are non-secret, encrypted metadata. They cannot authorize an
# external action: the only initial policy is the local/simulated RM-AUTO-01
# control-plane increment. A later policy must be added deliberately, rather
# than accepting a broad roadmap ID, wildcard boundary, or caller-supplied TTL.
APPROVAL_SCHEMA_VERSION = 1
APPROVAL_TTL = timedelta(hours=24)
APPROVAL_DECISIONS = frozenset({"approved", "disapproved"})
APPROVAL_RECORD_FIELDS = (
    "schema_version",
    "roadmap_id",
    "scenario",
    "boundary",
    "decision",
    "issued_at",
    "expires_at",
    "external_actions",
)
ROADMAP_APPROVAL_POLICIES: Dict[str, Dict[str, Any]] = {
    "RM-AUTO-01": {
        "boundaries": ("local", "simulated"),
        "scenarios": tuple(SCENARIOS),
        "retention_hours": int(APPROVAL_TTL.total_seconds() // 3600),
        "external_actions": False,
    }
}

SCENARIO_LIFECYCLE = (
    ("plan", "Plan"),
    ("validate", "Validate"),
    ("approve", "Approve"),
    ("configure", "Configure"),
    ("run", "Run"),
    ("verify", "Verify"),
    ("clean-up", "Clean up"),
)

FIXTURE_OWNER = "synthetic-fixture-owner"
FIXTURE_RETENTION_DAYS = 1


def fixture_plan(name: str, products: Iterable[str] = ()) -> Dict[str, Any]:
    """Build a deterministic non-secret scenario fixture for tests and demos.

    A fixture uses the normal planning shape so CLI and dashboard tests exercise
    the same rendering and validation paths. It is deliberately not an approval,
    credential, target inventory, or action adapter.
    """
    if name == "all":
        return {
            "schema_version": 1,
            "fixture": True,
            "mode": "synthetic-local-only",
            "profiles": [fixture_plan(scenario) for scenario in public_scenario_names()],
            "external_actions": False,
        }
    public_name = name
    name = scenario_key(name)
    if name not in SCENARIOS:
        raise UsageError(f"unknown scenario: {name}")
    data = plan(name, products, "microshift", "auto")
    data.update(
        {
            "scenario": name,
            "phase": "synthetic-fixture",
            "fixture": {
                "schema_version": 1,
                "name": f"{public_name}-synthetic-fixture",
                "owner": FIXTURE_OWNER,
                "purpose": SCENARIOS[name]["purpose"],
                "target_boundary": "local-simulated-only",
                "data_classification": "synthetic-non-secret",
                "retention_days": FIXTURE_RETENTION_DAYS,
                "export_recipients": [],
                "success_criteria": [
                    "The scenario workspace renders its profile and lifecycle state.",
                    "The fixture records no credential, target, customer data, or external action.",
                    "The fixture can be removed by deleting only its local scenario state.",
                ],
                "external_actions": False,
            },
        }
    )
    data["limitations"] = [
        *data["limitations"],
        "This synthetic fixture is test and demo evidence only. It cannot approve, connect to, "
        "install on, reset, or monitor a target.",
    ]
    return data


def split_products(values: Iterable[str]) -> list[str]:
    products = [item.strip() for value in values for item in value.split(",") if item.strip()]
    unknown = sorted(set(products) - KNOWN_PRODUCTS)
    if unknown:
        raise UsageError(f"unknown scenario product(s): {', '.join(unknown)}")
    return sorted(set(products))


def scenario_key(name: str) -> str:
    """Resolve the public RHIS name while retaining existing local state keys."""
    return SCENARIO_ALIASES.get(name, name)


def public_scenario_names() -> tuple[str, ...]:
    """Return display/CLI scenario names without exposing retired terminology."""
    return tuple("rhis" if name == "esd" else name for name in SCENARIOS)


def dashboard_port(name: str) -> int:
    """Return the stable local dashboard port for one supported scenario."""
    key = scenario_key(name)
    if key not in SCENARIOS:
        raise UsageError(f"unknown scenario: {name}")
    return SCENARIO_DASHBOARD_PORTS[key]


def public_profiles() -> Dict[str, Dict[str, Any]]:
    """Return the profile catalog with RHIS as the public scenario identifier."""
    return {("rhis" if key == "esd" else key): value for key, value in SCENARIOS.items()}


def describe(name: str) -> Dict[str, Any]:
    public_name = name
    name = scenario_key(name)
    """Return the stable, non-live catalog entry and its safe next commands."""
    if name not in SCENARIOS:
        raise UsageError(f"unknown scenario: {name}")
    return {
        "schema_version": 1,
        "scenario": public_name,
        "profile": SCENARIOS[name],
        "commands": {
            "plan": f"aap-demo scenario plan --scenario {public_name}",
            "record": f"aap-demo scenario record --scenario {public_name} --yes",
            "configure": "aap-demo scenario configure",
            "validate": "aap-demo scenario test",
        },
        "boundary": (
            "All scenario commands are non-live planning or local-state operations. "
            "They do not create infrastructure, connect to targets, or materialize credentials."
        ),
    }


def workspace_summary(name: str, phase: str = "design") -> Dict[str, Any]:
    """Return non-secret, non-executing lifecycle and readiness guidance."""
    name = scenario_key(name)
    if name not in SCENARIOS:
        raise UsageError(f"unknown scenario: {name}")
    fixture = phase == "synthetic-fixture"
    lifecycle = [
        {
            "id": identifier,
            "label": label,
            "state": (
                "complete"
                if identifier == "plan"
                else "ready"
                if fixture and identifier == "validate"
                else "blocked"
            ),
        }
        for identifier, label in SCENARIO_LIFECYCLE
    ]
    return {
        "phase": phase if phase in {"design", "synthetic-fixture"} else "unknown",
        "lifecycle": lifecycle,
        "readiness": [
            {
                "id": "profile",
                "label": "Scenario profile",
                "state": "ready",
                "detail": (
                    "Synthetic local scenario fixture is recorded; "
                    "run scenario test to validate it."
                    if fixture
                    else "Local non-live design is recorded."
                ),
            },
            {
                "id": "action-adapter",
                "label": "External action adapter",
                "state": "blocked",
                "detail": "No installation, connection, reset, or target action is available.",
            },
            {
                "id": "evidence",
                "label": "Operational evidence",
                "state": "required",
                "detail": (
                    "Collect redacted evidence only after an approved profile-specific "
                    "adapter exists."
                ),
            },
        ],
        "external_actions": False,
    }


def approval_schema(roadmap_id: str) -> Dict[str, Any]:
    """Return the exact safe choices for one roadmap approval, or fail closed."""
    policy = ROADMAP_APPROVAL_POLICIES.get(roadmap_id)
    if policy is None:
        raise UsageError(f"roadmap ID is not eligible for a local approval: {roadmap_id}")
    return {
        "schema_version": APPROVAL_SCHEMA_VERSION,
        "roadmap_id": roadmap_id,
        "scenarios": list(public_scenario_names()),
        "boundaries": list(policy["boundaries"]),
        "decisions": sorted(APPROVAL_DECISIONS),
        "retention_hours": policy["retention_hours"],
        "external_actions": policy["external_actions"],
    }


def create_approval(
    roadmap_id: str,
    scenario: str,
    boundary: str,
    decision: str,
    *,
    now: datetime | None = None,
) -> Dict[str, Any]:
    """Create one exact, short-lived, local-only approval record.

    A disapproval is useful to the UI but is never persisted as a usable
    authorization. Every unsupported scope fails before it can be stored.
    """
    scenario = scenario_key(scenario)
    policy = ROADMAP_APPROVAL_POLICIES.get(roadmap_id)
    if policy is None:
        raise UsageError(f"roadmap ID is not eligible for a local approval: {roadmap_id}")
    if scenario not in policy["scenarios"]:
        raise UsageError(f"scenario is not eligible for {roadmap_id}: {scenario}")
    if boundary not in policy["boundaries"]:
        raise UsageError(f"boundary is not eligible for {roadmap_id}: {boundary}")
    if decision not in APPROVAL_DECISIONS:
        raise UsageError("approval decision must be approved or disapproved")
    if decision != "approved":
        raise UsageError("only an explicit approved decision can be retained")
    issued = (now or datetime.now(timezone.utc)).astimezone(timezone.utc).replace(microsecond=0)
    expires = issued + APPROVAL_TTL
    return {
        "schema_version": APPROVAL_SCHEMA_VERSION,
        "roadmap_id": roadmap_id,
        "scenario": scenario,
        "boundary": boundary,
        "decision": decision,
        "issued_at": issued.isoformat().replace("+00:00", "Z"),
        "expires_at": expires.isoformat().replace("+00:00", "Z"),
        "external_actions": False,
    }


def approval_is_current(
    record: Mapping[str, Any],
    roadmap_id: str,
    scenario: str,
    boundary: str,
    *,
    now: datetime | None = None,
) -> bool:
    """Fail closed unless one record exactly matches and has not expired."""
    scenario = scenario_key(scenario)
    try:
        if record.get("schema_version") != APPROVAL_SCHEMA_VERSION:
            return False
        if record.get("roadmap_id") != roadmap_id or record.get("scenario") != scenario:
            return False
        if record.get("boundary") != boundary or record.get("decision") != "approved":
            return False
        if record.get("external_actions") is not False:
            return False
        expiry = datetime.fromisoformat(str(record["expires_at"]).replace("Z", "+00:00"))
    except (KeyError, TypeError, ValueError):
        return False
    current = (now or datetime.now(timezone.utc)).astimezone(timezone.utc)
    return expiry > current


def approval_vault_entries(record: Mapping[str, Any]) -> Dict[str, str]:
    """Encode only a validated approval under stable, idempotent Vault keys."""
    if not approval_is_current(
        record,
        str(record.get("roadmap_id", "")),
        str(record.get("scenario", "")),
        str(record.get("boundary", "")),
    ):
        raise UsageError("approval record is invalid or expired")
    prefix = approval_vault_prefix(str(record["roadmap_id"]))
    return {
        f"{prefix}.{key}": json.dumps(record[key], separators=(",", ":"))
        for key in APPROVAL_RECORD_FIELDS
    }


def approval_vault_prefix(roadmap_id: str) -> str:
    """Return the one stable Vault namespace for an allow-listed approval."""
    approval_schema(roadmap_id)
    identifier = roadmap_id.lower().replace("-", "_")
    return f"aap_demo.approvals.{identifier}"


def approval_from_vault_entries(roadmap_id: str, entries: Mapping[str, str]) -> Dict[str, Any]:
    """Decode a complete approval record retrieved through the Vault helper."""
    prefix = approval_vault_prefix(roadmap_id)
    try:
        record = {key: json.loads(entries[f"{prefix}.{key}"]) for key in APPROVAL_RECORD_FIELDS}
    except (KeyError, TypeError, ValueError, json.JSONDecodeError) as exc:
        raise UsageError("stored roadmap approval is missing or malformed") from exc
    if record.get("roadmap_id") != roadmap_id:
        raise UsageError("stored roadmap approval has an unexpected scope")
    return record


def approval_evidence(
    record: Mapping[str, Any],
    roadmap_id: str,
    scenario: str,
    boundary: str,
    *,
    now: datetime | None = None,
) -> Dict[str, Any]:
    """Render only scoped, non-secret evidence for an executor decision."""
    return {
        "roadmap_id": roadmap_id,
        "scenario": scenario,
        "boundary": boundary,
        "approved": approval_is_current(record, roadmap_id, scenario, boundary, now=now),
        "expires_at": (
            record.get("expires_at") if isinstance(record.get("expires_at"), str) else None
        ),
        "external_actions": False,
    }


def interactive_approval(roadmap_id: str, read: Any = input) -> Dict[str, Any]:
    """Collect the same bounded choices used by the local dashboard."""
    contract = approval_schema(roadmap_id)
    scenario = _single_select(read, "Scenario", contract["scenarios"])
    boundary = _single_select(read, "Execution boundary", contract["boundaries"], "local")
    decision = _single_select(read, "Decision", contract["decisions"], "disapproved")
    return create_approval(roadmap_id, scenario, boundary, decision)


def plan(name: str, products: Iterable[str], openshift: str, platform: str) -> Dict[str, Any]:
    name = scenario_key(name)
    if name not in SCENARIOS:
        raise UsageError(f"unknown scenario: {name}")
    if openshift not in OPENSHIFT_CHOICES:
        raise UsageError(f"unsupported OpenShift target: {openshift}")
    if platform not in PLATFORM_CHOICES:
        raise UsageError(f"unsupported platform target: {platform}")
    selected = split_products(products) or list(SCENARIOS[name]["products"])
    return {
        "schema_version": 1,
        "scenario": name,
        "products": selected,
        "openshift": openshift,
        "platform": platform,
        "profile": SCENARIOS[name],
        "phase": "design",
        "limitations": [
            "This record is non-live planning evidence; it did not create a cluster, product, "
            "node, "
            "network connection, external Git integration, telemetry source, or credential.",
            "Secrets belong in the encrypted credential Vault, never in this state manifest.",
            "Provisioning, connectivity, and remediation adapters require the later approved "
            "phases.",
        ],
    }


def _safe_node(value: str) -> str:
    node = value.strip()
    if not _NODE_NAME.fullmatch(node):
        raise UsageError(
            "node references must be a hostname or IP address without credentials or paths"
        )
    return node


def _safe_git_reference(value: str) -> str:
    reference = value.strip()
    parsed = urlparse(reference)
    if parsed.scheme not in {"https", "ssh"} or not parsed.hostname:
        raise UsageError("Git references must be absolute https:// or ssh:// URLs")
    if parsed.username or parsed.password or parsed.query or parsed.fragment:
        raise UsageError("Git references must not embed a username, token, query, or fragment")
    return reference


def _safe_https_endpoint(value: str) -> str:
    endpoint = value.strip()
    parsed = urlparse(endpoint)
    if parsed.scheme != "https" or not parsed.hostname or parsed.username or parsed.password:
        raise UsageError(
            "telemetry endpoints must be absolute HTTPS URLs without embedded credentials"
        )
    if parsed.query or parsed.fragment:
        raise UsageError("telemetry endpoints must not include a query string or fragment")
    return endpoint


def _answer(read: Any, question: str, default: str = "") -> str:
    try:
        value = read(question).strip()
    except EOFError as exc:
        raise UsageError("scenario configure needs an interactive terminal") from exc
    return value or default


def _selection_prompt(label: str, choices: Iterable[str], default: str = "") -> str:
    numbered = ", ".join(f"{index}: {choice}" for index, choice in enumerate(choices, start=1))
    suffix = f" ({default})" if default else ""
    return f"{label} [{numbered}]{suffix}: "


def _single_select(read: Any, label: str, choices: Iterable[str], default: str = "") -> str:
    """Accept one stable value or its displayed survey number."""
    values = tuple(choices)
    answer = _answer(read, _selection_prompt(label, values, default), default)
    if answer.isdecimal():
        position = int(answer) - 1
        if 0 <= position < len(values):
            return values[position]
    if answer in values:
        return answer
    raise UsageError(f"{label.lower()} must be one of: {', '.join(values)}")


def _multi_select(
    read: Any, label: str, choices: Iterable[str], default: Iterable[str] = ()
) -> list[str]:
    """Accept a comma-separated multi-select list of values or survey numbers."""
    values = tuple(choices)
    default_values = tuple(default)
    shown_default = ",".join(default_values) if default_values else "none"
    answer = _answer(read, _selection_prompt(label, values, shown_default))
    if not answer:
        return list(default_values)
    selected: set[str] = set()
    for item in (part.strip() for part in answer.split(",")):
        if not item:
            continue
        if item.isdecimal():
            position = int(item) - 1
            if 0 <= position < len(values):
                selected.add(values[position])
                continue
        if item in values:
            selected.add(item)
            continue
        raise UsageError(f"{label.lower()} must use the displayed numbers or: {', '.join(values)}")
    return sorted(selected)


def interactive_plan(read: Any = input) -> Dict[str, Any]:
    """Collect a bounded, non-secret scenario intake from a terminal."""
    scenario = _single_select(read, "Scenario", public_scenario_names())
    openshift = _single_select(read, "OpenShift", sorted(OPENSHIFT_CHOICES), "microshift")
    platform = _single_select(read, "Platform", sorted(PLATFORM_CHOICES), "auto")
    products = _multi_select(read, "Products", sorted(KNOWN_PRODUCTS))
    data = plan(scenario, products, openshift, platform)
    nodes = _answer(read, "Approved canary/target hostnames or IPs, comma-separated (none): ")
    git_url = _answer(read, "Approved Git URL, https:// or ssh:// (none): ")
    git_auth = (
        _single_select(read, "Git credential type", ("ssh", "token"), "ssh") if git_url else "ssh"
    )
    telemetry = _answer(read, "Approved telemetry HTTPS endpoint (none): ")
    selected_consumers = _multi_select(
        read, "Permitted credential consumers", sorted(_CREDENTIAL_CONSUMERS), ("aap",)
    )
    selected_channels = _multi_select(read, "Notification channels", sorted(_NOTIFICATION_CHANNELS))
    vpn_required = _single_select(read, "Request VPN/mesh connectivity", ("yes", "no"), "no")
    approval = {
        "change_id": _answer(read, "Change or approval ID: "),
        "maintenance_window": _answer(read, "Maintenance window with timezone: "),
        "rollback_reference": _answer(read, "Rollback or recovery reference: "),
    }
    if not all(approval.values()):
        raise UsageError("change ID, maintenance window, and rollback reference are required")
    requested = {
        "nodes": sorted({_safe_node(value) for value in nodes.split(",") if value.strip()}),
        "git_repositories": (
            [{"url": _safe_git_reference(git_url), "auth_reference": git_auth}] if git_url else []
        ),
        "telemetry_endpoint": _safe_https_endpoint(telemetry) if telemetry else "",
        "credential_consumers": selected_consumers,
        "notification_channels": selected_channels,
        "vpn_requested": vpn_required == "yes",
        "external_actions": False,
    }
    data["approval"] = approval
    data["requested"] = requested
    data["intake_schema_version"] = 2
    data["credential_requirements"] = [
        {
            "purpose": "Git access" if git_url else "Git access if later enabled",
            "vault_key": f"aap_demo.scenario.{scenario}.git_credential",
        },
        {
            "purpose": "Telemetry access" if telemetry else "Telemetry access if later enabled",
            "vault_key": f"aap_demo.scenario.{scenario}.telemetry_credential",
        },
    ]
    data["phase"] = "interactive-intake"
    return data


def vault_entries(data: Mapping[str, Any]) -> Dict[str, str]:
    """Encode every prompted intake value under a stable shared-Vault key."""
    scenario = data.get("scenario")
    if scenario not in SCENARIOS:
        raise UsageError("scenario intake does not name a supported scenario")
    prefix = f"aap_demo.scenario.{scenario}.intake"
    requested = data.get("requested", {})
    approval = data.get("approval", {})
    values = {
        "scenario": scenario,
        "intake_schema_version": data.get("intake_schema_version", 1),
        "products": data.get("products", []),
        "openshift": data.get("openshift", ""),
        "platform": data.get("platform", ""),
        "nodes": requested.get("nodes", []),
        "git_repositories": requested.get("git_repositories", []),
        "telemetry_endpoint": requested.get("telemetry_endpoint", ""),
        "credential_consumers": requested.get("credential_consumers", []),
        "notification_channels": requested.get("notification_channels", []),
        "vpn_requested": requested.get("vpn_requested", False),
        "change_id": approval.get("change_id", ""),
        "maintenance_window": approval.get("maintenance_window", ""),
        "rollback_reference": approval.get("rollback_reference", ""),
    }
    return {
        f"{prefix}.{name}": json.dumps(value, separators=(",", ":"))
        for name, value in values.items()
    }


def vault_reference_state(data: Mapping[str, Any]) -> Dict[str, Any]:
    """Keep only opaque Vault references in the local scenario state file."""
    keys = vault_entries(data)
    return {
        "schema_version": 1,
        "phase": "interactive-intake",
        "vault_keys": sorted(keys),
        "external_actions": False,
        "limitations": [
            "All interactive inputs are stored in the encrypted shared Ansible Vault.",
            "This local state contains Vault-key references only and did not contact an external "
            "system.",
        ],
    }


def binding_plan(state: Mapping[str, Any]) -> Dict[str, Any]:
    """Render consumer-specific bindings using only Vault key references."""
    keys = state.get("vault_keys", [])
    if not isinstance(keys, list) or not all(isinstance(key, str) for key in keys):
        raise UsageError("scenario state has no valid Vault-key references")
    scenarios = {match.group(1) for key in keys if (match := _INTAKE_KEY.fullmatch(key))}
    if len(scenarios) != 1:
        raise UsageError("scenario state must reference exactly one scenario intake")
    scenario = scenarios.pop()
    prefix = f"aap_demo.scenario.{scenario}"
    return {
        "schema_version": 1,
        "scenario": scenario,
        "mode": "redacted-binding-plan",
        "consumer_selection_vault_key": f"{prefix}.intake.credential_consumers",
        "approval_vault_keys": [
            f"{prefix}.intake.change_id",
            f"{prefix}.intake.maintenance_window",
            f"{prefix}.intake.rollback_reference",
        ],
        "bindings": [
            {
                "consumer": "aap",
                "owner": "AAP scenario credential adapter",
                "credential_references": [
                    f"{prefix}.git_credential",
                    f"{prefix}.telemetry_credential",
                ],
                "behavior": (
                    "Create or update only named scenario credentials after explicit apply "
                    "approval."
                ),
            },
            {
                "consumer": "ao",
                "owner": "AO scenario integration adapter",
                "credential_references": [
                    f"{prefix}.git_credential",
                    f"{prefix}.telemetry_credential",
                ],
                "behavior": (
                    "Create or update only the selected AO project credentials and integrations."
                ),
            },
            {
                "consumer": "satellite",
                "owner": "Satellite scenario credential adapter",
                "credential_references": [f"{prefix}.telemetry_credential"],
                "behavior": (
                    "Use only when a selected Satellite adapter declares the matching "
                    "credential type."
                ),
            },
        ],
        "limitations": [
            "The encrypted consumer-selection key controls which bindings may be materialized.",
            "This plan does not decrypt, print, copy, or send a Vault value.",
            "A future apply command must verify the approved endpoint, consumer, change window, "
            "and rollback reference before changing any external system.",
        ],
    }


def update_plan(
    state: Mapping[str, Any],
    *,
    add_products: Iterable[str],
    remove_products: Iterable[str],
    add_nodes: Iterable[str],
    add_git: Iterable[str],
    git_auth: str | None,
) -> Dict[str, Any]:
    """Reconcile requested intent only; never contact a node or Git server."""
    scenario = state.get("scenario")
    if scenario not in SCENARIOS:
        raise UsageError("scenario state does not match the Phase-1 contract")
    products = set(state.get("products", []))
    products.update(split_products(add_products))
    products.difference_update(split_products(remove_products))
    if not products:
        raise UsageError("a scenario must retain at least one product")
    next_state = dict(state)
    next_state["products"] = sorted(products)
    requested = dict(next_state.get("requested", {}))
    existing_nodes = set(requested.get("nodes", []))
    existing_nodes.update(_safe_node(node) for node in add_nodes)
    requested["nodes"] = sorted(existing_nodes)
    existing_git = list(requested.get("git_repositories", []))
    auth = git_auth or "ssh"
    for reference in add_git:
        item = {"url": _safe_git_reference(reference), "auth_reference": auth}
        if item not in existing_git:
            existing_git.append(item)
    requested["git_repositories"] = existing_git
    requested["external_actions"] = False
    next_state["requested"] = requested
    next_state["phase"] = "automation-profile"
    next_state["limitations"] = [
        "The update recorded requested intent only. No Git server, node, VPN, provider, "
        "AAP, Satellite, AO, EDA, dashboard, or notification service was contacted.",
        "Git authentication credentials and remote-machine credentials must be separately stored "
        "in the encrypted credential Vault before a reviewed implementation can use them.",
        "Every changing adapter remains subject to a named approval, scoped network policy, "
        "rollback evidence, and an approved disposable target.",
    ]
    return next_state


def state_path(ctx: Any) -> Path:
    return ctx.paths.state_dir / "scenario.yaml"


def read_state(ctx: Any) -> Mapping[str, Any]:
    path = state_path(ctx)
    if not path.is_file():
        return {}
    data = yaml.safe_load(path.read_text(encoding="utf-8"))
    if not isinstance(data, dict):
        raise UsageError(f"scenario state is invalid: {path}")
    return data


def write_state(ctx: Any, data: Mapping[str, Any]) -> Path:
    path = state_path(ctx)
    path.parent.mkdir(parents=True, exist_ok=True)
    temporary = path.with_name(path.name + ".tmp")
    temporary.write_text(yaml.safe_dump(dict(data), sort_keys=False), encoding="utf-8")
    temporary.chmod(0o600)
    os.replace(temporary, path)
    return path
