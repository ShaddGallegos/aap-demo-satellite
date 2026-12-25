---
type: Guide
title: TENANCY intake for managed-service scenarios
description: Run or import the non-provisioning tenancy intake role, AAP survey, and AO review workflow.
tags: [tenancy, rbac, aas, aap, automation-orchestrator]
---

# TENANCY intake for managed-service scenarios

The TENANCY assets collect a reviewable plan for one new **customer**,
**project**, or isolated **user** scope. They are the first controlled entry
point for the AAS (Automation as a Service) scenario. Submit one intake for one
scenario boundary; this keeps a future tenant/workspace relationship explicit.

They do not create a tenant yet. A successful run only validates non-secret
decision references and emits redacted planning evidence. It cannot create an
AAP organization, team, user, credential, inventory, project, repository,
network connection, service, or customer-data store. This is intentional while
the authoritative identity, role, customer-data, retention, support, and
break-glass contracts in [RM-TENANCY-01](ROADMAP.md) are awaiting approval.

## Choose a path

| Need | Use | Result |
| --- | --- | --- |
| Validate a plan from a terminal or CI fixture | The bundled Ansible playbook | Redacted local job result; no external action |
| Give a service operator guided form fields | The AAP survey JSON | An AAP job-template survey; no secrets accepted |
| Require a second human decision after validation | The AO workflow JSON | Manual trigger → AAP validation → AO approval/rejection; no provisioning |

## Run the role

Install Ansible using the project’s documented dependency process, then provide
only non-secret planning values. The identifier is a neutral administrative
slug, not a customer name or a credential. References should be a change,
policy, or decision ID; do not enter URLs, tokens, passwords, private keys, or
customer payloads.

```bash
ansible-playbook -i localhost, tenancy/ansible/playbooks/tenancy-intake.yml \
  -e tenancy_request_kind=customer \
  -e tenancy_identifier=acme-platform \
  -e 'tenancy_display_name=Acme platform boundary' \
  -e tenancy_scenario=aas \
  -e tenancy_data_classification=customer-metadata \
  -e tenancy_retention_days=30 \
  -e tenancy_identity_source_reference=IDM-DEC-42 \
  -e tenancy_rbac_matrix_reference=RBAC-DEC-17 \
  -e tenancy_data_lifecycle_reference=DATA-DEC-09 \
  -e tenancy_support_boundary_reference=SUPPORT-DEC-08 \
  -e tenancy_administrator_identity_reference=IDP-REQ-66 \
  -e tenancy_administrator_role=tenant-administrator \
  -e tenancy_change_reference=CHG-1234 \
  -e 'tenancy_acknowledged=yes — validate this non-secret tenancy plan only; do not create a tenant or change a service'
```

The playbook has no task that creates or changes a resource. It rejects an
incorrect acknowledgement, a non-`plan` mode, requested external action,
unknown scenario/classification/retention value, unsafe identifier, missing
decision reference, or secret-like reference.

## Configure the AAP job template

Create one job template called **TENANCY | Validate intake** in the intended
AAP organization. Point its project at this repository and its playbook at
`tenancy/ansible/playbooks/tenancy-intake.yml`. Attach only a localhost-capable
execution environment and inventory; do not attach target-machine, cloud,
identity-provider, or customer credentials. Import or paste
[`tenancy-intake-survey.json`](../tenancy/aap/tenancy-intake-survey.json) as the
template survey, and disable arbitrary extra variables.

The survey asks for the scope type, neutral identifier, display label, scenario,
classification, retention choice, five decision references, the initial tenant
administrator’s authoritative identity/access-request reference, the fixed
`tenant-administrator` role, and an exact planning-only acknowledgement. The
future adapter must create or bind that administrator only inside the new
tenant. It must not grant platform-wide, cross-tenant, or break-glass access.
The survey does not have fields for secrets or customer content. If a future
integration needs a secret, store it in the encrypted Vault at
`~/.ansible/conf/env.yml` and pass only its approved named reference to a
separately reviewed adapter; do not add it to this survey.

## Configure the AO review flow

Import [`tenancy-intake.json`](../tenancy/ao/tenancy-intake.json) into
Automation Orchestrator. Before enabling it, replace the two visible placeholders
with the approved AAP credential object and AAP organization, then bind the AAP
node to **TENANCY | Validate intake**. Its flow is deliberately small:

```mermaid
flowchart LR
  start[Manual AO trigger] --> survey[AAP: validate non-secret plan]
  survey --> review[AO human approval]
  review -->|approved| boundary[Record: separate implementation review]
  review -->|rejected| rejected[Record: no tenant or service created]
```

AO approval records that the plan may proceed to a separately reviewed
implementation design. It does not create a tenancy. The future provisioning
adapter must be built only after the full `RM-TENANCY-01` contract is approved
and must prove server-side authorization, isolation, retention, export,
deletion, support, and break-glass negative cases.

## AAS placement

AAS is the managed-service scenario where this intake is most useful. Its
dashboard and records must eventually bind every operation and retained datum to
the approved tenant, scenario, and workspace. Each tenancy must have exactly
one initial **tenant administrator** at bootstrap. That person can manage users,
tenant-local roles, and tenant-local access after the future adapter proves the
membership boundary; a tenant administrator cannot see or manage another
tenant. This intake records the required bootstrap identity reference without
creating the identity or granting permissions. It is not evidence that AAS
currently provides tenant isolation.

## Test the assets

```bash
pytest -q tests/unit/test_tenancy_intake_assets.py
ansible-playbook -i localhost, tenancy/ansible/playbooks/tenancy-intake.yml \
  -e @tests/fixtures/tenancy-intake-valid.yml
```

The second command is a local fixture validation. It does not contact an AAP,
AO, identity provider, target system, or customer network.

## Edit history

- `2026-12-22T17:00:00Z` — Requested by: user — Change: add a TENANCY role, AAP survey,
  AO review workflow, AAS placement, and tenant-administrator bootstrap requirement — Synopsis:
  Added a planning-only, non-secret intake that validates a bounded tenant request without creating
  a tenant, identity, or permission grant.
