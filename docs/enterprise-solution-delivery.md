---
type: Guide
title: Enterprise solution-delivery reference model
description: A non-production reference model for discussing how Red Hat solution bundles could be assembled and observed.
tags: [aap, satellite, automation, delivery, reference-architecture]
status: draft
stale_after: 2027-06-10
---

# Enterprise solution-delivery reference model

This is a non-production reference model for a central platform team discussing
customer-specific Red Hat solution bundles. It extends the same controlled
learning pattern used by the [Lightwell CI/CD simulation](../addons/lightwell/README.md):
versioned source, repeatable automation, an explicit approval before a change,
and evidence after the change.

The project illustrates a possible **delivery control plane**; it is not one.
It must never be used to deploy or operate a production customer environment.
It is not a replacement for a customer's change process, identity provider,
software subscriptions, network design, support agreement, or supported
delivery tooling.

## The use case

A platform engineering team can use a small catalog of repeatable solution
bundles as discussion and demonstration material, for example:

- RHEL foundation with a Satellite lifecycle environment and content view.
- AAP automation starter with curated collections and execution environments.
- Operations bundle with Grafana dashboards, alert integration, and runbooks.
- PQC-readiness discovery and reporting bundle, with remediation kept
  approval-gated.
- A Lightwell-style application delivery simulation that demonstrates a
  reviewed pull request, CI evidence, and human promotion.

The team selects a blueprint, validates lab prerequisites, and prepares a
disposable demonstration bundle. AAP runs only reviewed jobs against a named
lab scope. Automation Orchestrator coordinates approvals and status, while
Satellite, Grafana, and the local notification system supply lifecycle,
observability, and learning evidence.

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

  aap -->|approved lab job only| target[Owned disposable lab environment\nRHEL hosts, clusters, or application services]
  satellite -->|entitled content and lifecycle| target
  target -->|redacted health and outcome evidence| grafana
```

The diagram is a discussion model. It does not grant access or authorize a
customer deployment. Any real delivery requires separate supported tooling,
customer-owned credentials, inventories, connectivity, and change approval.

## Delivery lifecycle

```mermaid
flowchart TD
  intake[1. Intake\nSelect a solution bundle and customer scope] --> validate[2. Validate\nEntitlement, network, capacity, and prerequisites]
  validate --> design[3. Assemble\nVersioned Gitea source + curated Hub content]
  design --> plan[4. Plan\nAAP survey, inventory, credential, rollback, and evidence]
  plan --> approval{Named approver accepts\nthis customer, scope, and change?}
  approval -- No --> revise[Revise, defer, or stop]
  revise --> plan
  approval -- Yes --> deliver[5. Demonstrate\nAAP runs the reviewed lab template]
  deliver --> observe[6. Observe\nSatellite lifecycle, Grafana, logs, and notifications]
  observe --> accept{Acceptance evidence\nmeets the bundle criteria?}
  accept -- No --> triage[Triage with redacted evidence\nand a proposed bounded fix]
  triage --> plan
  accept -- Yes --> operate[7. Operate\nMonitor, patch, and improve through the same controls]
```

## What a team does

1. Start with the local, disposable platform and its observability foundation:

   ```bash
   aap-demo create --lightwell --sno
   ```

   This establishes a learning lab. It does not create customer systems,
   establish customer connectivity, or authorize a production deployment.

2. Create or import a reviewable environment blueprint. Record the product
   bundle, owner, target platform, network boundary, identity reference,
   rollback owner, and acceptance evidence. Do not put secrets in a blueprint.

3. Keep the automation definition in an owned Gitea repository. Build or
   select curated collections and execution environments through Private
   Automation Hub; pin the version used by the delivery template.

4. In Satellite, use only lab-owned or otherwise authorized demonstration
   content, lifecycle data, and disposable managed systems. In AAP, attach a
   least-privilege lab credential from the encrypted Vault and a scoped lab
   inventory. Never reuse a lab credential for a customer.

5. Use an AAP survey for non-secret deployment options such as the chosen
   bundle version, exercise window reference, and named target group. Keep
   secret inputs in credentials, not surveys. Let Automation Orchestrator hold
   the named approval between planning and the changing lab job.

6. After the run, review AAP job evidence, Satellite content or host state,
   Grafana health signals, and Dashboard notifications. Route a failure to a
   redacted learning notification with a suggested bounded next action; do not
   copy credentials, private keys, or customer URLs into the report.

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

- This repository must not create production customer cloud resources,
  external accounts, DNS records, subscriptions, remote remediations, or
  production schedules.
- Lab secrets stay in the encrypted local Ansible Vault at
  `~/.ansible/conf/env.yml`; the dashboard, blueprints, logs, and notifications
  show only redacted references and outcomes.
- AAP and AO approvals are learning boundaries, not a customer's formal
  change-management authority.
- AI and MCP output is advisory. A reviewed, source-controlled playbook and a
  human approval are still required before a changing job.
- Treat the local lab as a repeatable reference environment. Use separately
  supported tools and customer processes for any real delivery.

## Dashboard walkthrough

Open **How To → Enterprise solution-delivery reference**. The workbook
mirrors this guide with the prepare, approve, deliver, observe, and stop
sequence. It provides no one-click customer deployment; native AAP, AO,
Satellite, and customer controls remain the deliberate execution points.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-10T14:20:15Z` — Requested by: user — Change: create a use case with documentation diagrams similar to the Lightwell setup for centralized enterprise software delivery — Synopsis: Added the customer-scoped enterprise solution-delivery reference architecture, lifecycle diagrams, operating workflow, bundle contract, and guardrails.
- `2026-12-10T14:44:11Z` — Requested by: user — Change: define Community of Practice scenarios and state that the project is not for production deployment — Synopsis: Reframed this architecture as a disposable-lab reference model and removed any implication of production customer delivery.
