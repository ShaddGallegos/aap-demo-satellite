---
type: Guide
title: Enterprise solution delivery control plane
description: A reference use case for assembling, delivering, and operating customer-specific Red Hat solution bundles with aap-demo.
tags: [aap, satellite, automation, delivery, reference-architecture]
status: draft
stale_after: 2027-06-10
---

# Enterprise solution delivery control plane

This is a reference use case for a central platform team that delivers
customer-specific Red Hat solution bundles. It extends the same controlled
pattern used by the [Lightwell CI/CD simulation](../addons/lightwell/README.md):
versioned source, repeatable automation, an explicit approval before a change,
and evidence after the change.

The project is the **delivery control plane**, not a replacement for a
customer's production change process, identity provider, software
subscriptions, network design, or support agreement. Each customer engagement
must use its own approved inventory, credentials, entitlement, network path,
and change approval.

## The use case

A platform engineering team offers a small catalog of repeatable solution
bundles, for example:

- RHEL foundation with a Satellite lifecycle environment and content view.
- AAP automation starter with curated collections and execution environments.
- Operations bundle with Grafana dashboards, alert integration, and runbooks.
- PQC-readiness discovery and reporting bundle, with remediation kept
  approval-gated.
- A Lightwell-style application delivery simulation that demonstrates a
  reviewed pull request, CI evidence, and human promotion.

The team selects a blueprint, validates prerequisites, and prepares the
bundle. AAP performs only the reviewed jobs against a named customer scope.
Automation Orchestrator coordinates approvals and status, while Satellite,
Grafana, and the local notification system supply lifecycle, observability,
and operational evidence.

## Reference architecture

```mermaid
flowchart LR
  customer[Customer request and approved scope] --> blueprint[Dashboard blueprint and delivery plan]
  blueprint --> review[Platform review and change approval]

  subgraph control[Central delivery control plane]
    gitea[Owned Gitea repositories]
    hub[Private Automation Hub\ncurated collections and execution environments]
    aap[AAP Controller\ntemplates, inventories, credentials]
    ao[Automation Orchestrator\nworkflow and approval state]
    satellite[Red Hat Satellite\ncontent and lifecycle]
    grafana[Grafana\nhealth and delivery views]
    notice[Local Capture Mailbox\nand Dashboard notifications]
  end

  gitea --> hub
  gitea --> aap
  hub --> aap
  review --> ao
  ao --> aap
  satellite <--> aap
  aap --> grafana
  satellite --> grafana
  aap --> notice
  ao --> notice
  grafana --> notice

  aap -->|approved job only| target[Customer-approved environment\nRHEL hosts, clusters, or application services]
  satellite -->|entitled content and lifecycle| target
  target -->|redacted health and outcome evidence| grafana
```

Arrows into a customer environment are deliberately controlled paths. They do
not grant access: a customer-owned credential, inventory, connectivity path,
and change approval remain prerequisites.

## Delivery lifecycle

```mermaid
flowchart TD
  intake[1. Intake\nSelect a solution bundle and customer scope] --> validate[2. Validate\nEntitlement, network, capacity, and prerequisites]
  validate --> design[3. Assemble\nVersioned Gitea source + curated Hub content]
  design --> plan[4. Plan\nAAP survey, inventory, credential, rollback, and evidence]
  plan --> approval{Named approver accepts\nthis customer, scope, and change?}
  approval -- No --> revise[Revise, defer, or stop]
  revise --> plan
  approval -- Yes --> deliver[5. Deliver\nAAP runs the reviewed template]
  deliver --> observe[6. Observe\nSatellite lifecycle, Grafana, logs, and notifications]
  observe --> accept{Acceptance evidence\nmeets the bundle criteria?}
  accept -- No --> triage[Triage with redacted evidence\nand a proposed bounded fix]
  triage --> plan
  accept -- Yes --> operate[7. Operate\nMonitor, patch, and improve through the same controls]
```

## What a team does

1. Start with the local platform and its observability foundation:

   ```bash
   aap-demo create --lightwell --sno
   ```

   This establishes a lab control plane. It does not create customer systems
   or establish customer connectivity.

2. Create or import a reviewable environment blueprint. Record the product
   bundle, owner, target platform, network boundary, identity reference,
   rollback owner, and acceptance evidence. Do not put secrets in a blueprint.

3. Keep the automation definition in an owned Gitea repository. Build or
   select curated collections and execution environments through Private
   Automation Hub; pin the version used by the delivery template.

4. In Satellite, use the customer's approved entitlement, content view,
   lifecycle environment, activation key, and registered systems. In AAP,
   attach a least-privilege, customer-scoped credential from the encrypted
   Vault and a scoped inventory. Never reuse a lab credential for a customer.

5. Use an AAP survey for non-secret deployment options such as the chosen
   bundle version, maintenance window reference, and named target group. Keep
   secret inputs in credentials, not surveys. Let Automation Orchestrator hold
   the named approval between planning and the changing job.

6. After the run, review AAP job evidence, Satellite content or host state,
   Grafana health signals, and Dashboard notifications. Route a failure to a
   redacted notification with a suggested bounded next action; do not copy
   credentials, private keys, or customer URLs into the report.

## Bundle contract

Every offered bundle should publish this small contract before anyone runs it.

| Contract item | Required outcome |
| --- | --- |
| Owner and customer scope | Named team, customer, environment, and target boundary. |
| Inputs | Versioned non-secret variables and Vault-backed credentials. |
| Prerequisites | Entitlement, network, identity, capacity, and supported-product checks. |
| Approval | A named human decision for the specific changing action. |
| Rollback | A documented owner, method, and recovery evidence. |
| Acceptance | Job result plus the service, Satellite, and Grafana evidence to review. |
| Operations | Monitoring, patching, support route, and the next review date. |

## Guardrails

- This repository must not silently create customer cloud resources, external
  accounts, DNS records, subscriptions, or remote remediations.
- Customer secrets stay in the encrypted local Ansible Vault at
  `~/.ansible/conf/env.yml`; the dashboard, blueprints, logs, and notifications
  show only redacted references and outcomes.
- AAP and AO approvals are not interchangeable with a customer's formal
  change-management authority. Integrate that authority explicitly for a live
  engagement.
- AI and MCP output is advisory. A reviewed, source-controlled playbook and a
  human approval are still required before a changing job.
- Treat the local lab as a repeatable reference environment. Promote only
  tested, supportable product configurations into a customer delivery.

## Dashboard walkthrough

Open **How To → Enterprise solution delivery control plane**. The workbook
mirrors this guide with the prepare, approve, deliver, observe, and stop
sequence. It provides no one-click customer deployment; native AAP, AO,
Satellite, and customer controls remain the deliberate execution points.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-10T14:20:15Z` — Requested by: user — Change: create a use case with documentation diagrams similar to the Lightwell setup for centralized enterprise software delivery — Synopsis: Added the customer-scoped enterprise solution-delivery reference architecture, lifecycle diagrams, operating workflow, bundle contract, and guardrails.
