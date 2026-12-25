---
type: Reference
title: Operation-contract coverage
description: Which aap-demo deployment and feature actions have bounded input, approval, recovery, and evidence contracts.
tags: [operations, safety, planning]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# Operation-contract coverage

This is an inventory of the project's existing decision surfaces. It is not an
authorization to contact a service or run an installer. A contract records
what a proposed operation needs before a future adapter may act: scope,
non-secret inputs, credential references, approval and ownership references,
recovery boundary, evidence, retention, and whether external action is
permitted.

Use the existing commands and assets for planning or validation today. Do not
put passwords, tokens, SSH keys, pull secrets, or endpoint credentials in a
form, survey, command line, plan, or report; use a named entry in the encrypted
credential Vault when a separately approved implementation needs one.

## What exists now

| Surface | Current bounded control | What it does not do |
| --- | --- | --- |
| Scenario profiles | `aap-demo scenario configure` records a non-secret interactive intake in the encrypted Vault; `plan`, `record`, `test`, and fixtures remain non-live. | It has no profile-specific implementation survey or external action adapter. |
| RHIS planning | The dashboard stores a local, non-executing combined-system plan after one scoped catalog approval. | It cannot pull or run a RHIS container, resolve a credential, or deploy a target. |
| Add-ons | Each public add-on has a validated `scenario.json` lifecycle, dependency, readiness, safety, and secret-source contract. | The contract does not yet express a common owner, retention, approval, recovery, or dashboard/CLI input schema. |
| Environment blueprints | The dashboard and CLI validate a local non-secret foundation/add-on plan before its explicit local deployment confirmation. | It has no shared operation contract that can also render an AAP/AO survey or record a phase/recovery plan. |
| Satellite Bootc | Request playbooks validate non-secret change, maintenance, rollback, and approval references; AO workflows stop at a human review. | The imported AO definitions use placeholder credential-object IDs and do not materialize credentials or perform a build, publication, or host action. |
| Tenancy intake | AAP survey, AO review workflow, and Ansible role validate a planning-only tenant request and tenant-administrator identity reference. | They do not create a tenant, AAP organization, user, credential, or connection. |
| Cross-product RBAC intake | CLI contract validates non-secret identity, role-catalog, product-projection, lifecycle, break-glass, and audit decision references. | It does not create an identity, role, group, organization, team, credential, service account, or permission assignment. |
| Guarded remediation playbooks | Windows, Leapp, PQC, and WinPE assets contain local approval, allow-list, preflight, or check-mode guards. | They do not share a single survey/approval/evidence contract and must not be inferred to have an AAP/AO launch path. |
| Synthetic service harness | The roadmap executor can generate non-secret AAP, AO, Satellite, Gitea, and Grafana adapter-shaped test data. | It explicitly cannot create service objects, credentials, repositories, targets, or network connections. |

## Required coverage before a changing adapter is added

Every potentially changing action needs a versioned operation-contract record
before an adapter is implemented. The same record must drive the CLI plan,
dashboard form, AAP survey when applicable, AO approval metadata when
applicable, and redacted evidence shape. An operation does not need every
renderer; local-only cluster maintenance, for example, may need a CLI plan but
not an AAP survey. The registry must say which renderers apply and why.

| Operation family | Contract fields beyond the common fields | Existing work that must consume it |
| --- | --- | --- |
| Create, deploy, redeploy, repair, clean, destroy | Owned local environment, capacity, destructive scope, backup/recovery reference, phase checkpoints, safe resume decision | `RM-INSTALL-01`, `RM-INSTALL-02`, `RM-INSTALL-03` |
| Enable or disable an add-on | Add-on version, dependencies, selected inputs, safety acknowledgement, owned resources, disable/purge behavior | `RM-CONTRACT-01`, `RM-DEP-01` |
| Dashboard blueprint deployment | Blueprint ID, selected profile/add-ons, local confirmation, preflight result, cancellation/recovery evidence | `RM-CONTRACT-01`, `RM-INSTALL-01`, `RM-INSTALL-02` |
| Scenario or RHIS delivery | Profile/tenant/workspace, catalog revision, topology, target authority, data classification/retention, lease, rollback, acceptance | `RM-SCENARIO-06`, `RM-ESD-01` through `RM-ESD-04`, `RM-RHIS-04` |
| AAP, AO, Satellite, Gitea, Grafana materialization | Approved owned service environment, allow-listed object types, named encrypted-Vault credential reference, scoped authorization, teardown | `RM-EXEC-01` |
| Cross-product RBAC and tenant/SaaS operations | Identity source, common role catalog, product projection, membership lifecycle, service-account scope, tenant/workspace identity, access review, audit, retention/export/deletion, break-glass, and support boundaries | `RM-RBAC-01`, `RM-RBAC-02`, `RM-TENANCY-01`, `RM-AAS-01`, `RM-SAAS-01` |
| Remote monitoring or remediation | Target consent, signal/action allow-list, least-privilege access, cost/network boundary, stop condition, retention/export | `RM-OBS-01`, `RM-FLEET-04` |

## Gaps found by the review

- The only checked-in AAP survey definition is the planning-only tenancy
  intake. Scenario intake is a CLI survey; Bootc request playbooks expect an
  AAP survey/template at import time but do not include a checked-in survey
  definition in this repository.
- Add-on contracts are consistently validated, but their schema does not yet
  normalize operation ownership, data/retention, approval reference, rollback,
  action class, or which UI/CLI/AAP/AO renderer is valid.
- Dashboard add-on operations and environment-blueprint deployment use
  operation-specific acknowledgements. They need to consume the same reviewed
  contract as their CLI equivalents, not duplicate policy in browser code.
- Existing guarded playbooks prove useful local checks, but do not by
  themselves create a user prompt, AAP survey, AO workflow, credential
  materialization, or supported live adapter.
- The roadmap had two distinct rows named `RM-ESD-03`. The RHIS
  dependency-aware catalog/lease/evidence lifecycle row is now `RM-ESD-04`;
  simulated/live execution remains `RM-ESD-03`. A focused document regression
  test now rejects duplicate open roadmap identifiers.

The cross-surface registry and renderer work is tracked as `RM-CONTRACT-01`.
It precedes new feature-operation forms because it prevents a dashboard,
command, role, and workflow from collecting different values for the same
change.

## Available decision-intake foundation

The local CLI now renders and validates six non-secret decision records:

| Contract kind | Helps prepare |
| --- | --- |
| `scenario-isolation` | `RM-SCENARIO-07` and `RM-TENANCY-01` workspace, RBAC, retention, and shared-service decisions |
| `poc-education-lab` | `RM-POC-EDU-02` component, entitlement, connectivity, role, duration, and reset decisions |
| `aas-operations` | `RM-AAS-01` identity, SLO, billing, runbook, and offboarding decisions |
| `cross-product-rbac` | `RM-RBAC-01`, `RM-RBAC-02`, and `RM-TENANCY-01` identity, role, product-projection, lifecycle, break-glass, and audit decisions |
| `rhis-artifact-evidence` | `RM-ESD-04` revision, immutable digest, signature, SBOM, scan, compatibility, lease, and target-authority evidence |
| `education-workflow` | `RM-EDU-01` identity, learner-data, grading, reset, and instructor decisions |

Start by listing the contracts, then describe or render one deterministic local
fixture. Copy the fixture to an owned planning file, replace only non-secret
references and choices, and validate it:

```console
aap-demo contract list
aap-demo contract describe --kind rhis-artifact-evidence
aap-demo contract fixture --kind rhis-artifact-evidence --output yaml > PLAN.yml
aap-demo contract validate --kind rhis-artifact-evidence --file PLAN.yml
```

Validation reads only the named local file. It does not save a value, create a
Vault entry, approve an operation, pull an image, connect to a target, or run
an installer. The schema rejects unknown fields, secret-like values, endpoints,
invalid immutable digests, and any value other than `external_actions: false`.
Every currently checked-in decision contract declares `cli` as its only
renderer. Dashboard forms, AAP surveys, AO metadata, and playbook renderers
remain open work under `RM-CONTRACT-01`; their absence is deliberate and must
not be inferred from a contract's fields or fixture.

## Safe review path

1. Start with the relevant non-mutating plan, fixture, contract validation, or
   read-only preflight.
2. Name the operation family, owned target boundary, required renderer, and
   whether the action is local-only, simulated, read-only, or changing.
3. Record only non-secret references. Store actual credential material only in
   the encrypted Vault and pass its named reference to a future approved
   adapter.
4. Verify the plan shows retention, recovery, and stop conditions before any
   implementation work is proposed.

## Edit history

- `2026-12-22T17:37:42Z` — Requested by: user — Change: audit deployment and feature-operation
  decision surfaces — Synopsis: Recorded existing surveys, prompts, playbooks, and non-live adapters;
  added the cross-surface contract gap and corrected the duplicate RHIS roadmap identifier.
- `2026-12-22T18:12:51Z` — Requested by: user — Change: make blocked decision inputs actionable
  without an external action — Synopsis: Documented the five local decision contracts, fixture/validation
  commands, rejected input classes, and the remaining dashboard/AAP/AO/playbook-rendering boundary.
- `2026-12-23T17:48:25Z` — Requested by: user — Change: proceed with all RBAC recommendations —
  Synopsis: Added the local-only cross-product RBAC intake to the coverage inventory and normalized
  its remaining implementation dependencies.
- `2026-12-23T18:10:30Z` — Requested by: user — Change: prioritize and execute roadmap work —
  Synopsis: Documented the explicit CLI-only renderer status for every existing decision contract.
