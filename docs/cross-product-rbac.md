---
type: Guide
title: Cross-product identity, RBAC, and authorization
description: Plan consistent least-privilege roles across scenarios, tenants, dashboards, and integrated products without creating live access.
tags: [rbac, authorization, tenancy, identity, security]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# Cross-product identity, RBAC, and authorization

This guide describes the planned access model for aap-demo. It gives a person
planning a scenario one shared vocabulary for access across the dashboard, AAP,
Automation Orchestrator (AO), Satellite, Gitea, Grafana, RHIS, and future
service adapters.

It does **not** create identities, roles, groups, organizations, teams,
credentials, service accounts, or permissions. The current project has only
planning assets. A dashboard section, hidden control, client-selected scenario,
or URL must never be treated as an authorization control.

## What this adds beyond tenancy

**Tenancy** answers *which customer, project, scenario, and workspace own a
record*. **RBAC** (role-based access control) answers *which identity can take
which action on that record*. Both are required. The planned service/API layer
must evaluate them together for every request:

```mermaid
flowchart LR
  I[Authenticated identity] --> M[Verified membership]
  M --> S[Tenant, scenario, and workspace scope]
  S --> P[Role and permitted action]
  P --> R[Requested resource]
  R --> E[Server or product adapter enforcement]
  E --> A[Redacted audit evidence]
```

The policy decision uses six facts: **subject**, **tenant**, **scenario**,
**workspace**, **resource**, and **action**. It can also require conditions,
such as a time limit, an approved change, or a current membership review. The
server or product adapter—not the browser—must enforce the decision.

## Planned role catalog

The names below are the common aap-demo roles. A future product-projection
adapter maps each role only to the minimum native permissions it needs in a
particular product. A role in this table does not grant any access today.

| Role | Scope | Intended responsibility | Must not do |
| --- | --- | --- | --- |
| Platform administrator | Platform-wide, tightly limited | Maintain the shared platform and approved policy adapters | Act as a tenant administrator by default or use shared accounts |
| Security and audit reviewer | Read-only, approved evidence scope | Review entitlement, authorization, and lifecycle evidence | Change workloads, credentials, or tenant membership |
| Support / break-glass responder | A named tenant/workspace, time-bound | Resolve an approved incident with a reason, expiry, and audit trail | Become standing tenant or platform administration |
| Tenant administrator | One tenant only | Manage tenant-local users, memberships, and approved tenant-local roles | View or manage another tenant or platform-wide access |
| Scenario operator | Assigned scenario/workspace | Run approved scenario operations within granted limits | Broaden target, credential, or tenant scope |
| Engineer / contributor | Assigned project or plan | Create and update approved project-local planning or content records | Approve their own privileged action or administer identities |
| Viewer / customer reviewer | Read-only, redacted tenant evidence | Review approved plans, status, and exports | Change plans, launch work, or view secrets |
| Service account | One named machine purpose | Perform one adapter or automation function with rotation ownership | Log in interactively or inherit a human administrator role |

## Product-role projection

The common role catalog prevents each integrated product from inventing a
different meaning for “operator” or “administrator.” A future adapter must
maintain an approved mapping and prove least privilege for every entry.

| Product or surface | Planned projection boundary |
| --- | --- |
| Dashboard and APIs | Server-side tenant, scenario, workspace, resource, and action checks; navigation only reflects a decision and never makes one. |
| AAP and AO | Tenant-scoped organizations, teams, inventories, projects, job-template access, and workflow approvals; launch and credential use are separately scoped. |
| Satellite | Tenant-approved content, host, lifecycle, and reporting roles; no cross-tenant host or subscription visibility. |
| Gitea | Tenant organization, repository, team, branch-protection, and deploy-key boundaries; no credential values in repository state. |
| Grafana | Tenant folder, data-source, dashboard, alert, and viewer/editor boundaries; dashboards must not expose another tenant's labels or query results. |
| RHIS and service adapters | Tenant/workspace checks before any catalog request, plan, evidence record, or approved adapter action; each service identity has one purpose and Vault-reference owner. |

## Safe planning path

1. Choose the tenant, scenario, and workspace boundary before requesting a
   role. Do not use a personal name as a tenant identifier.
2. Document an authoritative identity source and the role catalog decision.
   Use identity references, never an email address, password, token, endpoint,
   or key.
3. Define the product-role projection, joiner/mover/leaver lifecycle, service
   identity ownership, review interval, audit retention, and break-glass rule.
4. Validate the non-secret planning record locally:

   ```bash
   aap-demo contract fixture --kind cross-product-rbac --output yaml > rbac-plan.yml
   aap-demo contract validate --kind cross-product-rbac --file rbac-plan.yml
   ```

5. Obtain the named product, security, privacy, and service-owner decisions
   required by `RM-RBAC-01`, `RM-RBAC-02`, and `RM-TENANCY-01` before building
   a materialization adapter.

The command validates only the record shape. It does not store the plan,
approve it, contact an identity provider, read a Vault, or change a product.

## Access lifecycle and evidence

Every future access adapter must use least privilege and deny by default. It
must support a documented request, approval, provisioning, review, expiry or
removal, and redacted audit trail. It must distinguish a planned role from a
configured assignment and from observed, verified enforcement.

Break-glass access is exceptional: it needs named authority, a reason, a
tenant/workspace limit, an expiry, auditable use, and post-use review. It is
not a permanent support role. Human identities, service accounts, and emergency
access must be separate.

## Required proof before implementation

The future adapters must have positive and negative tests for direct API calls,
guessed identifiers, cross-tenant and cross-scenario access, stale membership,
expired access, service-account misuse, tenant-administrator escalation,
support-role limits, export limits, and break-glass expiry. Tests must also
show that a rerun does not add duplicate entitlements and that removing access
revokes only the intended tenant-local grants.

The current non-provisioning TENANCY intake remains the first planning step for
AAS. See [TENANCY intake](tenancy-intake.md) and the [scenario platform
boundary](scenario-platform.md#tenant-rbac-and-customer-data-boundary) for
today's implementation limits.

## Edit history

- `2026-12-23T17:48:25Z` — Requested by: user — Change: proceed with all RBAC recommendations —
  Synopsis: Added the planning-only cross-product role, authorization, lifecycle, product-projection,
  and test-evidence guide.
