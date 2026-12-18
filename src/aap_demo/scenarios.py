"""Non-live scenario profile planning and safe desired-state recording."""

from __future__ import annotations

import json
import os
import re
from pathlib import Path
from typing import Any, Dict, Iterable, Mapping
from urllib.parse import urlparse

import yaml

from aap_demo.core.errors import UsageError

SCENARIOS: Dict[str, Dict[str, Any]] = {
    "demo": {
        "audience": "Solution architects and sales specialists",
        "security_model": "Isolated local lab with deterministic synthetic data only",
        "dashboard": "Executive value and storytelling",
        "products": ["aap", "ao", "eda", "fleet-reporting", "pqc-readiness"],
    },
    "poc": {
        "audience": "Pre-sales and customer evaluation teams",
        "security_model": "Approved disposable lab; no customer connectivity by default",
        "dashboard": "Acceptance criteria and capacity",
        "products": ["aap", "fleet-reporting"],
    },
    "consulting": {
        "audience": "Consulting and delivery engineers",
        "security_model": (
            "No remote access until customer scope, credentials, and network review exist"
        ),
        "dashboard": "Engagement health and assessment evidence",
        "products": ["aap", "satellite", "fleet-reporting"],
    },
    "aas": {
        "audience": "Managed service providers and internal operations",
        "security_model": "Tenant isolation, named ownership, and approval-gated connectivity",
        "dashboard": "Tenant NOC/SOC command center",
        "products": ["aap", "ao", "eda", "fleet-reporting"],
    },
    "esd": {
        "audience": "Enterprise software delivery teams",
        "security_model": "Approved catalog requests with lease and rollback boundaries",
        "dashboard": "Deployment and lease lifecycle",
        "products": ["aap", "ao", "satellite", "fleet-reporting"],
    },
    "education": {
        "audience": "Educators and students",
        "security_model": "Single-server control plane and separate student-lab identities",
        "dashboard": "Classroom progress and guided learning",
        "products": ["aap", "fleet-reporting", "pqc-readiness"],
    },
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


def split_products(values: Iterable[str]) -> list[str]:
    products = [item.strip() for value in values for item in value.split(",") if item.strip()]
    unknown = sorted(set(products) - KNOWN_PRODUCTS)
    if unknown:
        raise UsageError(f"unknown scenario product(s): {', '.join(unknown)}")
    return sorted(set(products))


def plan(name: str, products: Iterable[str], openshift: str, platform: str) -> Dict[str, Any]:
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


def interactive_plan(read: Any = input) -> Dict[str, Any]:
    """Collect a bounded, non-secret scenario intake from a terminal."""
    scenario = _answer(read, "Scenario [demo|poc|consulting|aas|esd|education]: ")
    if scenario not in SCENARIOS:
        raise UsageError("choose one of: demo, poc, consulting, aas, esd, education")
    openshift = _answer(read, "OpenShift [microshift|sno|ocp|none] (microshift): ", "microshift")
    platform = _answer(
        read,
        "Platform [auto|libvirt|vmware|openshiftvirt|aws|gcp|azure|bare-metal] (auto): ",
        "auto",
    )
    products = _answer(read, "Products, comma-separated (profile default): ")
    data = plan(scenario, [products] if products else [], openshift, platform)
    nodes = _answer(read, "Approved canary/target hostnames or IPs, comma-separated (none): ")
    git_url = _answer(read, "Approved Git URL, https:// or ssh:// (none): ")
    git_auth = _answer(read, "Git credential type [ssh|token] (ssh): ", "ssh")
    if git_auth not in {"ssh", "token"}:
        raise UsageError("Git credential type must be ssh or token")
    telemetry = _answer(read, "Approved telemetry HTTPS endpoint (none): ")
    consumers = _answer(read, "Permitted credential consumers [aap,ao,satellite] (aap): ", "aap")
    selected_consumers = {item.strip() for item in consumers.split(",") if item.strip()}
    if not selected_consumers or selected_consumers - _CREDENTIAL_CONSUMERS:
        raise UsageError("credential consumers must be one or more of: aap, ao, satellite")
    channels = _answer(read, "Notification channels [slack,mattermost,pagerduty,email] (none): ")
    selected_channels = {item.strip() for item in channels.split(",") if item.strip()}
    if selected_channels - _NOTIFICATION_CHANNELS:
        raise UsageError("notification channels must be slack, mattermost, pagerduty, or email")
    vpn_required = _answer(read, "Request VPN/mesh connectivity? [yes/no] (no): ", "no")
    if vpn_required not in {"yes", "no"}:
        raise UsageError("VPN request must be yes or no")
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
        "credential_consumers": sorted(selected_consumers),
        "notification_channels": sorted(selected_channels),
        "vpn_requested": vpn_required == "yes",
        "external_actions": False,
    }
    data["approval"] = approval
    data["requested"] = requested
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
