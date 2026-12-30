---
type: Guide
title: Scenario-driven platform design
description: Phase-1 non-live profiles, state evidence, and boundaries for six aap-demo scenarios.
tags: [scenarios, design, non-production]
---

# Scenario-driven platform design

This is the Phase-1 design foundation for six non-production scenarios. It
does not configure a customer environment, external Git, VPN, cloud resource,
telemetry endpoint, credential, or remediation. Those require separately
reviewed implementation work and explicit owner approval.

## Architecture

```mermaid
flowchart LR
  profile[Scenario profile\nnon-secret intent] --> state[Private local state\nXDG state directory]
  state --> plan[Non-live plan and validation]
  plan --> future[Later approved adapters]
  future --> aap[AAP reviewed playbooks]
  future --> ao[AO approval gates]
  future --> satellite[Satellite lifecycle]
  future --> reporting[Reporting evidence]
  vault[Encrypted credential Vault] -. credential references only .-> future
```

The state record is `~/.local/state/aap-demo/scenario.yaml` by default, not
`~/.config/aap-demo/state.yaml`: it holds only Vault-key references and the
non-live action boundary. Every answer accepted by the interactive intake is
written to the encrypted shared Ansible Vault at `~/.ansible/conf/env.yml`.
The state file is mode `0600` and moves with `XDG_STATE_HOME` or `AAP_DEMO_DIR`.

## Tenant, RBAC, and customer-data boundary

Multiple scenarios in one environment must not become a shared-security domain.
The planned control plane will bind every request and retained record to an
authoritative tenant, scenario, and workspace identity, then enforce membership
and role permissions on the server/API boundary. Dashboard navigation, hidden
buttons, or a client-selected scenario are never authorization controls.

This applies uniformly to Demo, PoC, Consulting, AAS, RHIS, and Education:
scenario state, plans, catalog requests, evidence, logs, notifications,
credential references, repositories, observability sources, and exports must
remain tenant-scoped. RHIS environment plans and deployment evidence require
the same tenant and workspace checks as every other scenario. Customer data is
rejected until its classification, purpose, access roles, retention, export,
deletion, and any support/break-glass boundary are explicitly approved.

The current profiles do **not** implement this multi-tenant control plane. They
remain local, non-live planning records. The required implementation contract
and negative authorization evidence are tracked as `RM-TENANCY-01` in the
[remaining roadmap](ROADMAP.md).

The AAS scenario now includes a bounded [TENANCY intake](tenancy-intake.md): an
Ansible validation role, AAP survey, and AO human-review workflow for one
customer, project, or user planning request. It records only non-secret
decision references, including the required initial tenant-administrator
identity reference and tenant-local role. It cannot create a tenant, identity,
or permission grant. It is an intake prerequisite, not an implementation of
tenant isolation.

## Phase-1 commands

```bash
aap-demo scenario list
aap-demo scenario describe --scenario rhis
aap-demo scenario plan --scenario demo --openshift sno --platform libvirt
aap-demo scenario record --scenario poc --product aap,fleet-reporting --yes
aap-demo scenario test
aap-demo scenario update --add-product ao --add-node lab-node-1.example.test --yes
aap-demo scenario configure
aap-demo scenario bindings
aap-demo scenario approve --roadmap-id RM-AUTO-01
```

`list` is the compact profile catalog. `describe --scenario NAME` provides one
profile's purpose, differentiator, safe command sequence, and non-live boundary
without changing state. `plan` and `test` are non-live. `record` only persists
the reviewed, non-secret desired profile after `--yes`; it does not provision
anything.

`update` records a non-live delta against the previously recorded profile. It
can add or remove approved product identifiers, add a hostname/IP reference,
and register an absolute `https://` or `ssh://` Git reference with its chosen
credential *type*. It never contacts that server or node. URLs containing a
username, token, query string, or fragment are rejected. The actual Git or
machine credential belongs in the encrypted Vault and is a later,
separately-approved implementation step.

`configure` is the interactive equivalent for a new scenario. Its versioned
survey presents numbered single-select choices for the scenario, OpenShift,
platform, Git credential type, and VPN intent; its product, consumer, and
notification questions accept comma-separated choice numbers or stable names.
It then collects canary/target references, optional Git and telemetry endpoints,
change ID, maintenance window, and rollback reference. This keeps the contract
agnostic across profiles while preserving unambiguous saved values.

It requires an interactive terminal and a final affirmative answer before
writing state. It never prompts for a password, token, private key, or pull
secret. Every accepted answer—including safe metadata such as approval ID,
platform, endpoint, and rollback reference—is encrypted in the shared Vault.
The local state file records only the resulting Vault-key references. Rerunning
the same survey replaces only the same stable intake keys and atomically
rewrites the reference-only state; it does not contact a target or duplicate an
external action.

The intake also asks which systems may consume those references: **AAP**, **AO**,
and/or **Satellite**. That selection is encrypted with the rest of the intake
and is required by a future credential-materialization adapter. No value is
copied to every system by default, and choosing a consumer does not contact it
or create a credential by itself.

`bindings` renders the redacted credential-materialization plan for the one
recorded intake. It shows the Vault-key references, the approval keys required
before a change, and the owning adapter for AAP, AO, and Satellite. It neither
decrypts a Vault value nor contacts an API. A future `apply` implementation
must honor the encrypted consumer choice and verify the endpoint, change
window, and rollback reference before it creates or updates a credential.

`approve --roadmap-id RM-AUTO-01` collects one explicit, numbered approval for
an allow-listed scenario and the `local` or `simulated` boundary. It rejects
unknown roadmap IDs, global values, `live`, non-affirmative decisions, and
expired records. An affirmative answer is non-secret metadata retained for 24
hours under stable `aap_demo.approvals.rm_auto_01.*` encrypted-Vault keys, so a
same-scope rerun replaces the prior record. It authorizes no external action.
The RHIS dashboard uses this same schema in its fixed `rhis`/`local` context
before exposing its non-executing catalog; a future executor adapter must still
validate the matching record and log only redacted evidence.

## Profiles

| Profile | Purpose | What makes it distinct | Security boundary | Dashboard intent |
| --- | --- | --- | --- | --- |
| `demo` | Repeatable product-value story | Deterministic synthetic data; neither evaluation nor delivery planning | Isolated deterministic synthetic data only | Executive value and workflow narrative |
| `poc` | Bounded customer evaluation | Tests agreed acceptance criteria in a disposable lab | No customer connectivity by default | Acceptance criteria and capacity |
| `consulting` | Delivery assessment | Records assessment evidence before any customer connection | No remote access before named scope, connectivity, and credential review | Engagement health and assessment evidence |
| `aas` | Managed-service design | Models tenancy and ongoing operations instead of one evaluation | Tenant isolation and approval-gated connectivity | Tenant NOC/SOC command center |
| `rhis` | Catalog-driven infrastructure-standard request | Uses an approved RHIS catalog, lease, and rollback intent—not arbitrary installers | Approved catalog requests with lease and rollback boundaries | RHIS deployment and lease lifecycle |
| `education` | Guided hands-on learning | Separates student identities and learning progress from operations | Separate student identities and single-server control plane | Classroom progress and guided learning |

## Current capability cards

The local dashboard and `scenario describe` model now give each supported
profile a distinct, non-executing capability set. Demo emphasizes guided
storytelling and resettable synthetic data; PoC emphasizes acceptance evidence;
Consulting emphasizes discovery, decisions, risks, and handoff; AAS emphasizes
tenancy and service evidence; RHIS emphasizes catalog, dependency, lease, and
rollback planning; and Education emphasizes courses, cohorts, isolated labs,
and instructor evidence. These cards describe planned capabilities only. They
do not create a tenant, retain learner/customer data, run an installer, reset a
lab, or contact an external service.

All profiles share the same intended lifecycle: **plan → validate → approve →
configure → run → verify → clean up**. Only the non-live plan, validation, and
local-state steps exist today. The scenario-specific operational work remains
open in the roadmap and needs an owner, data classification/retention decision,
target boundary, and recovery evidence before implementation.

## Local workspace status

When a recorded profile is selected, its dashboard now renders the seven-stage
lifecycle and a local readiness summary. **Plan** is complete for the recorded
design; later stages remain blocked until a profile-specific adapter is approved.
Readiness intentionally reports the missing action adapter and operational
evidence instead of guessing that a catalog, target, tenant, or lab is ready.
The RHIS overview presents the same next lifecycle stage next to its reviewed
catalog and scoped local approval. These indicators are derived from local
scenario state only and neither save a new value nor contact a system.

## Dashboard task navigation

The dashboard now adapts its primary navigation to the recorded scenario so an
operator begins with the work that belongs to that profile. Optional engineering
surfaces remain available under **More tools** when the profile permits them;
the disclosure is a native keyboard-operable control and does not change state.
The default navigation presents labelled **Plan and learn** and **Operate and
review** button groups. From **Display options**, a user can instead select the
same permitted view from one **Section selector**. This is saved only in that
browser and does not change a scenario, role, authorization, or dashboard API.
All dashboard disclosures and native selectors are layered above following
cards, constrained to the viewport with a scrollable menu where needed, and
remain usable at narrow widths and high zoom.

| Profile | Primary dashboard tasks | Next-safe-action card |
| --- | --- | --- |
| Demo | Overview, Demos, How To, readiness, observability, services, notifications | Check local readiness before selecting a guided demo. |
| PoC | Overview, platform plans, How To, readiness, observability, services, notifications | Review the bounded local plan before recording evaluation evidence. |
| Consulting | Overview, platform plans, How To, observability, services, notifications | Record local assessment intent before requesting customer connectivity or credentials. |
| AAS | Overview, platform plans, observability, services, notifications | Review observed service evidence before proposing tenant work. |
| RHIS | Overview, Install, observability, notifications | Choose compatible systems and prepare one non-secret RHIS environment plan. |
| Education | Overview, How To, readiness, observability, notifications | Open guided material before a lab exercise. |

The overview card labels the current local state, first reported readiness
blocker, evidence timestamp when present, and one next safe action. It is a
guide to the dashboard, not an approval or executor: opening a view, expanding
**More tools**, or following the card never pulls a container, contacts a
target, resolves a credential, or launches an installation.

## Candidates, not supported profiles

Keep the current six profiles: each has a distinct audience, outcome, and
safety boundary. Adding an unowned label would make the catalog less truthful.
The highest-value candidates for product-owner review are a **day-2 platform
operations** profile for owned lifecycle evidence, a **regulated validation**
profile for policy/compliance evidence, and an **edge fleet** profile for
intermittently connected managed hosts. Each needs a unique target boundary,
retention policy, success criteria, and non-live contract before it becomes a
supported choice. See `RM-SCENARIO-05` in the roadmap.

## What comes next

Phase 2 may add implementation adapters only after each profile has an owner,
supported target, credentials held in the encrypted Vault, network boundary,
approval path, retention decision, and recovery evidence. The ranked work and
evidence requirements remain in the [roadmap](ROADMAP.md).

## Edit history

- `2026-12-15T18:29:37Z` — Requested by: user — Change: design six scenario profiles and begin
  Phase 1 — Synopsis: Added the non-live scenario architecture, profile boundaries, private state contract,
  and planning commands.
- `2026-12-15T18:57:23Z` — Requested by: user — Change: proceed with Phase 2 and the remaining
  work — Synopsis: Documented the approval-required, credential-free scenario update contract and its
  external-action boundary.
- `2026-12-15T19:04:58Z` — Requested by: user — Change: prompt for missing scenario setup details on
  the fly — Synopsis: Documented the TTY-only intake wizard, approval evidence, and a Vault-reference-only
  credential boundary.
- `2026-12-15T19:14:46Z` — Requested by: user — Change: store every prompted value in the encrypted
  Vault — Synopsis: Updated the scenario-state boundary so local state retains only Vault-key references.
- `2026-12-15T20:44:15Z` — Requested by: user — Change: proceed — Synopsis: Added explicit AAP, AO,
  and Satellite consumer selection to prevent automatic credential fan-out.
- `2026-12-16T00:03:53Z` — Requested by: user — Change: proceed — Synopsis: Added the redacted
  AAP, AO, and Satellite credential-binding plan and its explicit apply boundary.
- `2026-12-18T04:32:29Z` — Requested by: user — Change: automate approvals with an agnostic,
  idempotent survey — Synopsis: Documented numbered single- and multi-select intake answers,
  stable encrypted keys, and reference-only idempotent reruns.
- `2026-12-18T05:04:46Z` — Requested by: user — Change: improve help and differentiate
  scenarios — Synopsis: Added the profile-description workflow, clear profile differentiators,
  and bounded candidates for future scenario expansion.
- `2026-12-18T14:51:14Z` — Requested by: user — Change: Proceed with RM-AUTO-01 —
  Synopsis: Documented the versioned local-only approval command, its encrypted-Vault
  retention, dashboard catalog gate, and still-open executor handoff.
- `2026-12-18T15:01:19Z` — Requested by: user — Change: proceed and do all —
  Synopsis: Documented the profile-specific local capability cards, shared lifecycle, and
  operational boundaries for the planned scenario features.
- `2026-12-18T15:10:31Z` — Requested by: user — Change: please proceed —
  Synopsis: Documented the local-only lifecycle and readiness workspace indicators and their
  explicit action-adapter boundary.
- `2026-12-18T15:19:10Z` — Requested by: user — Change: replace ESD with RHIS —
  Synopsis: Replaced the public profile name with Red Hat Infrastructure Standard and documented
  the `rhis` CLI selection.
- `2026-12-21T18:22:21Z` — Requested by: user — Change: improve dashboards — Synopsis:
  Documented the scenario-specific primary navigation, advanced-tools disclosure, and local-only
  next-safe-action card without expanding scenario authority.
- `2026-12-22T16:08:07Z` — Requested by: user — Change: require RBAC and multi-tenancy across scenarios —
  Synopsis: Documented the planned server-enforced tenant, workspace, customer-data, and RHIS isolation
  boundary without claiming it is implemented.
- `2026-12-22T17:00:00Z` — Requested by: user — Change: add a TENANCY role, AAP survey, AO review workflow,
  AAS placement, and tenant-administrator bootstrap requirement — Synopsis: Linked the planning-only intake
  assets while preserving the open server-side tenancy enforcement contract.
- `2026-12-27T23:15:00Z` — Requested by: user — Change: keep every dashboard menu visible — Synopsis:
  Documented grouped/selector navigation and the shared viewport-safe dashboard-menu behavior.
