"""Non-secret, non-executing decision contracts for deferred operations.

These contracts make missing deployment decisions explicit without turning a
planning record into an approval, credential, target inventory, or adapter.
"""

from __future__ import annotations

import re
from copy import deepcopy
from pathlib import Path
from typing import Any, Mapping

import yaml

from aap_demo.core.errors import UsageError

SCHEMA_VERSION = 1
SUPPORTED_RENDERERS = frozenset({"cli", "dashboard", "aap-survey", "ao-review", "playbook"})
_REFERENCE = re.compile(r"^[A-Z][A-Z0-9_-]{1,31}-[A-Z0-9._-]{1,63}$")
_DIGEST = re.compile(r"^sha256:[0-9a-f]{64}$")
_SECRET_LIKE = re.compile(
    r"(?:password|secret|token|credential|private[ _-]?key|authorization|://|@[A-Za-z0-9._-]+:)",
    re.IGNORECASE,
)


def _reference(label: str) -> dict[str, Any]:
    return {
        "type": "reference",
        "description": label,
        "pattern": "DECISION-ID or approved non-secret reference; not an endpoint or credential.",
    }


_COMMON_FIELDS: dict[str, dict[str, Any]] = {
    "owner_reference": _reference("Named owner or decision record responsible for this plan."),
    "approval_reference": _reference("Approved change, policy, or decision record."),
    "rollback_reference": _reference("Reviewed rollback, recovery, or decommission reference."),
    "retention_days": {
        "type": "integer",
        "minimum": 1,
        "maximum": 365,
        "description": "Retention for this non-secret planning evidence only.",
    },
}


CONTRACTS: dict[str, dict[str, Any]] = {
    "scenario-isolation": {
        "title": "Scenario isolation decision intake",
        "roadmap_ids": ("RM-SCENARIO-07", "RM-TENANCY-01"),
        "renderers": ("cli",),
        "boundary": (
            "Local planning only; it cannot create a tenant, workspace, service, network, "
            "or RBAC assignment."
        ),
        "fields": {
            **_COMMON_FIELDS,
            "isolation_level": {
                "type": "choice",
                "choices": ("planning-only", "namespace", "vm", "host"),
            },
            "workspace_model": {
                "type": "choice",
                "choices": ("tenant-scoped", "scenario-scoped"),
            },
            "shared_service_exception": {
                "type": "choice",
                "choices": ("none", "approved-local-shared-service"),
            },
            "rbac_matrix_reference": _reference("Tenant/workspace role-matrix decision."),
            "data_lifecycle_reference": _reference("Log, report, and state retention decision."),
        },
        "fixture": {
            "owner_reference": "OWNER-PLATFORM",
            "approval_reference": "DEC-ISOLATION-001",
            "rollback_reference": "RECOVERY-LOCAL-001",
            "retention_days": 7,
            "isolation_level": "planning-only",
            "workspace_model": "tenant-scoped",
            "shared_service_exception": "none",
            "rbac_matrix_reference": "RBAC-MATRIX-001",
            "data_lifecycle_reference": "DATA-LIFECYCLE-001",
        },
    },
    "poc-education-lab": {
        "title": "PoC and Education learning-lab decision intake",
        "roadmap_ids": ("RM-POC-EDU-02",),
        "renderers": ("cli",),
        "boundary": (
            "Local planning only; it cannot claim an entitlement, create a lab, or connect "
            "outside the host."
        ),
        "fields": {
            **_COMMON_FIELDS,
            "component_matrix_reference": _reference(
                "Supported single-node component-matrix decision."
            ),
            "entitlement_path": {
                "type": "choice",
                "choices": ("development-license", "customer-subscription", "not-selected"),
            },
            "external_connectivity": {
                "type": "choice",
                "choices": ("not-requested", "planning-only", "owner-approved"),
            },
            "role_matrix_reference": _reference("Learner/customer and instructor role decision."),
            "lab_duration_days": {"type": "integer", "minimum": 1, "maximum": 90},
            "reset_reference": _reference("Reset and decommission decision."),
        },
        "fixture": {
            "owner_reference": "OWNER-LEARNING",
            "approval_reference": "DEC-LAB-001",
            "rollback_reference": "RECOVERY-LAB-001",
            "retention_days": 7,
            "component_matrix_reference": "COMPONENT-MATRIX-001",
            "entitlement_path": "not-selected",
            "external_connectivity": "not-requested",
            "role_matrix_reference": "ROLE-MATRIX-001",
            "lab_duration_days": 7,
            "reset_reference": "RESET-PLAN-001",
        },
    },
    "aas-operations": {
        "title": "AAS operational decision intake",
        "roadmap_ids": ("RM-AAS-01", "RM-TENANCY-01"),
        "renderers": ("cli",),
        "boundary": (
            "Local planning only; it cannot create a tenant, service object, connection, bill, "
            "or offboarding action."
        ),
        "fields": {
            **_COMMON_FIELDS,
            "identity_source_reference": _reference(
                "Authoritative tenant identity-source decision."
            ),
            "slo_reference": _reference("Tenant SLO and signal-ownership decision."),
            "billing_boundary_reference": _reference("Billing or chargeback boundary decision."),
            "runbook_reference": _reference("Operations and escalation runbook decision."),
            "offboarding_reference": _reference("Tenant offboarding and retention decision."),
        },
        "fixture": {
            "owner_reference": "OWNER-AAS",
            "approval_reference": "DEC-AAS-001",
            "rollback_reference": "RECOVERY-AAS-001",
            "retention_days": 30,
            "identity_source_reference": "IDENTITY-SOURCE-001",
            "slo_reference": "SLO-PLAN-001",
            "billing_boundary_reference": "BILLING-BOUNDARY-001",
            "runbook_reference": "RUNBOOK-AAS-001",
            "offboarding_reference": "OFFBOARDING-PLAN-001",
        },
    },
    "cross-product-rbac": {
        "title": "Cross-product RBAC decision intake",
        "roadmap_ids": ("RM-RBAC-01", "RM-RBAC-02", "RM-TENANCY-01"),
        "renderers": ("cli",),
        "boundary": (
            "Local planning only; it cannot create an identity, role, group, organization, "
            "team, service account, credential, or permission assignment."
        ),
        "fields": {
            **_COMMON_FIELDS,
            "identity_source_reference": _reference(
                "Authoritative human and service-identity source decision."
            ),
            "role_catalog_reference": _reference(
                "Approved cross-product role catalog and least-privilege decision."
            ),
            "product_projection_reference": _reference(
                "Reviewed mapping from project roles to native product permissions."
            ),
            "membership_lifecycle_reference": _reference(
                "Joiner, mover, leaver, and stale-membership removal decision."
            ),
            "service_identity_reference": _reference(
                "Service-account scope, Vault-reference, rotation, and ownership decision."
            ),
            "access_review_days": {
                "type": "integer",
                "minimum": 1,
                "maximum": 365,
                "description": "Maximum review interval for planned role assignments.",
            },
            "break_glass_mode": {
                "type": "choice",
                "choices": ("not-permitted", "approved-time-bound"),
            },
            "audit_reference": _reference(
                "Authorization-event audit, retention, and review decision."
            ),
        },
        "fixture": {
            "owner_reference": "OWNER-SECURITY",
            "approval_reference": "DEC-RBAC-001",
            "rollback_reference": "RECOVERY-RBAC-001",
            "retention_days": 30,
            "identity_source_reference": "IDENTITY-SOURCE-001",
            "role_catalog_reference": "RBAC-CATALOG-001",
            "product_projection_reference": "RBAC-PROJECTION-001",
            "membership_lifecycle_reference": "IDENTITY-LIFECYCLE-001",
            "service_identity_reference": "SERVICE-IDENTITY-001",
            "access_review_days": 90,
            "break_glass_mode": "not-permitted",
            "audit_reference": "AUDIT-RBAC-001",
        },
    },
    "rhis-artifact-evidence": {
        "title": "RHIS artifact-evidence decision intake",
        "roadmap_ids": ("RM-ESD-04", "RM-SUPPLY-01", "RM-SUPPLY-02"),
        "renderers": ("cli",),
        "boundary": (
            "Local planning only; it cannot pull, inspect, run, or approve a container or "
            "deploy a target."
        ),
        "fields": {
            **_COMMON_FIELDS,
            "repository_revision_reference": _reference(
                "Reviewed source revision or provenance decision."
            ),
            "image_digest": {
                "type": "digest",
                "description": "Immutable SHA-256 image digest.",
            },
            "signature_reference": _reference("Signature-verification evidence reference."),
            "sbom_reference": _reference("SBOM evidence reference."),
            "scan_reference": _reference("Vulnerability-scan disposition reference."),
            "compatibility_reference": _reference("AAP/RHIS compatibility decision."),
            "lease_policy_reference": _reference("Lease and expiry decision."),
            "target_authority_reference": _reference("Named owned-target authority decision."),
        },
        "fixture": {
            "owner_reference": "OWNER-RHIS",
            "approval_reference": "DEC-RHIS-001",
            "rollback_reference": "RECOVERY-RHIS-001",
            "retention_days": 30,
            "repository_revision_reference": "SOURCE-REVISION-001",
            "image_digest": "sha256:" + "0" * 64,
            "signature_reference": "SIGNATURE-EVIDENCE-001",
            "sbom_reference": "SBOM-EVIDENCE-001",
            "scan_reference": "SCAN-DISPOSITION-001",
            "compatibility_reference": "COMPATIBILITY-001",
            "lease_policy_reference": "LEASE-POLICY-001",
            "target_authority_reference": "TARGET-AUTHORITY-001",
        },
    },
    "rhokp-content-intake": {
        "title": "RHOKP offline-content intake decision",
        "roadmap_ids": ("RM-RHOKP-01",),
        "renderers": ("cli",),
        "boundary": (
            "Local planning only; it cannot read a Vault value, authenticate to a CDN, fetch, "
            "import, display, or approve vendor content."
        ),
        "fields": {
            **_COMMON_FIELDS,
            "content_set_reference": _reference(
                "Approved named offline-content collection decision."
            ),
            "artifact_digest": {
                "type": "digest",
                "description": "Immutable SHA-256 digest for the approved content artifact.",
            },
            "source_provenance_reference": _reference(
                "Source publisher and provenance-verification evidence."
            ),
            "license_reference": _reference("License and attribution approval."),
            "version_matrix_reference": _reference(
                "Supported product-version and content-version matrix."
            ),
            "authentication_profile": {
                "type": "choice",
                "choices": (
                    "redhat-cdn-basic-auth",
                    "redhat-offline-token",
                    "automation-hub-token",
                ),
                "description": (
                    "A Vault-backed profile name only; the contract never contains a username, "
                    "password, or token."
                ),
            },
            "update_policy_reference": _reference(
                "Approved content freshness, review, and update policy."
            ),
            "local_access_reference": _reference(
                "Approved local access, retention, and removal decision."
            ),
            "scenario_taxonomy_reference": _reference(
                "Approved scenario and contextual-article mapping decision."
            ),
        },
        "fixture": {
            "owner_reference": "OWNER-RHOKP",
            "approval_reference": "DEC-RHOKP-001",
            "rollback_reference": "RECOVERY-RHOKP-001",
            "retention_days": 30,
            "content_set_reference": "CONTENT-SET-001",
            "artifact_digest": "sha256:" + "0" * 64,
            "source_provenance_reference": "PROVENANCE-RHOKP-001",
            "license_reference": "LICENSE-RHOKP-001",
            "version_matrix_reference": "VERSION-MATRIX-001",
            "authentication_profile": "redhat-cdn-basic-auth",
            "update_policy_reference": "UPDATE-POLICY-001",
            "local_access_reference": "ACCESS-RETENTION-001",
            "scenario_taxonomy_reference": "SCENARIO-MAP-001",
        },
    },
    "education-workflow": {
        "title": "Education workflow decision intake",
        "roadmap_ids": ("RM-EDU-01",),
        "renderers": ("cli",),
        "boundary": (
            "Local planning only; it cannot create an identity, retain learner data, run a lab, "
            "grade work, or reset a target."
        ),
        "fields": {
            **_COMMON_FIELDS,
            "identity_source_reference": _reference(
                "Learner and instructor identity-source decision."
            ),
            "learner_data_classification": {
                "type": "choice",
                "choices": ("synthetic-only", "learner-metadata", "not-selected"),
            },
            "grading_policy_reference": _reference("Approved grading-policy decision."),
            "reset_scope_reference": _reference("Allowed lab-reset scope decision."),
            "instructor_role_reference": _reference("Instructor role and access decision."),
        },
        "fixture": {
            "owner_reference": "OWNER-EDUCATION",
            "approval_reference": "DEC-EDUCATION-001",
            "rollback_reference": "RECOVERY-EDUCATION-001",
            "retention_days": 7,
            "identity_source_reference": "IDENTITY-EDUCATION-001",
            "learner_data_classification": "synthetic-only",
            "grading_policy_reference": "GRADING-POLICY-001",
            "reset_scope_reference": "RESET-SCOPE-001",
            "instructor_role_reference": "INSTRUCTOR-ROLE-001",
        },
    },
}


def names() -> tuple[str, ...]:
    """Return stable decision-contract identifiers."""
    return tuple(sorted(CONTRACTS))


def describe(kind: str) -> dict[str, Any]:
    """Render one safe contract schema without collecting or storing input."""
    definition = _definition(kind)
    return {
        "schema_version": SCHEMA_VERSION,
        "kind": kind,
        "title": definition["title"],
        "roadmap_ids": list(definition["roadmap_ids"]),
        "renderers": list(definition["renderers"]),
        "fields": deepcopy(definition["fields"]),
        "external_actions": False,
        "boundary": definition["boundary"],
        "commands": {
            "fixture": f"aap-demo contract fixture --kind {kind}",
            "validate": f"aap-demo contract validate --kind {kind} --file PLAN.yml",
        },
    }


def fixture(kind: str) -> dict[str, Any]:
    """Return deterministic, non-secret local planning input for one contract."""
    definition = _definition(kind)
    record = {
        "schema_version": SCHEMA_VERSION,
        "kind": kind,
        "external_actions": False,
        **deepcopy(definition["fixture"]),
    }
    validate(record, kind)
    return record


def load_and_validate(path: Path, kind: str) -> dict[str, Any]:
    """Read one local YAML/JSON planning record and fail closed on unsafe input."""
    try:
        data = yaml.safe_load(path.read_text(encoding="utf-8"))
    except OSError as error:
        raise UsageError(f"unable to read decision contract file: {path}") from error
    except yaml.YAMLError as error:
        raise UsageError("decision contract file is not valid YAML or JSON") from error
    return validate(data, kind)


def validate(data: Any, kind: str) -> dict[str, Any]:
    """Validate one complete non-secret, non-executing decision contract."""
    definition = _definition(kind)
    if not isinstance(data, Mapping):
        raise UsageError("decision contract must be a mapping")
    fields: Mapping[str, Mapping[str, Any]] = definition["fields"]
    required = {"schema_version", "kind", "external_actions", *fields}
    supplied = set(data)
    missing = sorted(required - supplied)
    unknown = sorted(supplied - required)
    if missing:
        raise UsageError(f"decision contract is missing required field(s): {', '.join(missing)}")
    if unknown:
        raise UsageError(f"decision contract has unsupported field(s): {', '.join(unknown)}")
    if data.get("schema_version") != SCHEMA_VERSION or data.get("kind") != kind:
        raise UsageError(
            "decision contract schema version or kind does not match the selected contract"
        )
    if data.get("external_actions") is not False:
        raise UsageError("decision contracts are planning-only and require external_actions: false")

    result: dict[str, Any] = {
        "schema_version": SCHEMA_VERSION,
        "kind": kind,
        "external_actions": False,
    }
    for name, rule in fields.items():
        value = data[name]
        _reject_secret_like(value, name)
        rule_type = rule["type"]
        if rule_type == "choice":
            if value not in rule["choices"]:
                raise UsageError(f"{name} must be one of: {', '.join(rule['choices'])}")
        elif rule_type == "reference":
            if not isinstance(value, str) or not _REFERENCE.fullmatch(value):
                raise UsageError(f"{name} must be a non-secret decision reference")
        elif rule_type == "digest":
            if not isinstance(value, str) or not _DIGEST.fullmatch(value):
                raise UsageError(f"{name} must be an immutable sha256 digest")
        elif rule_type == "integer":
            if type(value) is not int or not rule["minimum"] <= value <= rule["maximum"]:
                raise UsageError(
                    f"{name} must be an integer from {rule['minimum']} to {rule['maximum']}"
                )
        else:  # pragma: no cover - static contract definitions are test-covered.
            raise UsageError(f"unsupported contract field type: {rule_type}")
        result[name] = value
    return result


def _definition(kind: str) -> Mapping[str, Any]:
    try:
        return CONTRACTS[kind]
    except KeyError as error:
        raise UsageError(f"unknown decision contract: {kind}") from error


def _reject_secret_like(value: Any, name: str) -> None:
    if isinstance(value, str) and _SECRET_LIKE.search(value):
        raise UsageError(f"{name} must not contain a password, token, key, credential, or endpoint")
