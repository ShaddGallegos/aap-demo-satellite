---
type: Guide
title: Complete local learning and observability lab
description: Build the Lightwell foundation, then prepare local Grafana, PQC, and ServiceNow demonstration assets in a safe order.
tags: [lightwell, gitea, grafana, pqc, servicenow, dashboard]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# Complete local learning and observability lab

Use this Linux/KVM shell chain when you want the local Lightwell foundation
plus Grafana, the PQC readiness assets, and the locally prepared ServiceNow
demonstration assets:

```bash
aap-demo create --lightwell --sno \
  && aap-demo enable pqc-readiness \
  && SERVICENOW_AI_DEMO_PREPARE=true aap-demo enable servicenow-ai-remediation
```

The first command includes AAP, Satellite, local-model Lightspeed, retained
Gitea, the Lightwell learning lab, and the retained local Grafana service. It
asks for the scoped feature review once before its automatic workflow begins.
The remaining commands run only if the preceding command succeeds.

## What this prepares

| Component | Dashboard location | Safe boundary |
| --- | --- | --- |
| Grafana | **Services and Fleet** and **Add-ons** | Grafana starts without a data source; the dashboard never adds telemetry, credentials, or third-party delivery. |
| Gitea | **Services and Fleet**, **Add-ons**, and the Lightwell workbook | Repositories remain on host-backed local storage; no remote repository or vendor account is created. |
| Lightwell | **Guided learning workbooks**, **Demos**, and **Add-ons** | The CI/CD exercise retains a human review and promotion boundary; it does not authorize an unreviewed merge or production deployment. |
| PQC readiness | **Guided learning workbooks**, **Capabilities**, and **Add-ons** | Discovery and monitoring are read-only. Any cryptographic change needs a reviewed protocol plan, canary evidence, rollback, and human approval. |
| ServiceNow demo | **Capabilities**, **Add-ons**, and the **Demo system maps** workbook | Preparation is local-only. A real host change still needs ServiceNow approval, an exact target, a reviewed allow-listed playbook, bounded retries, and verification. |

Refresh the Dashboard page after the commands complete. The feature cards link to
their service context or learning workbook; a configured card is not proof that
an external service, data source, approval, or target host is ready.

## Before you run it

- Use a Linux host with KVM/libvirt, enough CPU, memory, and disk for the
  selected Single Node OpenShift profile and retained local VMs.
- Have the required Red Hat credentials and subscriptions available for AAP and
  Satellite. The workflow asks only for its scoped consent and stores secrets
  only in the encrypted Vault.
- Treat `SERVICENOW_AI_DEMO_PREPARE=true` as explicit permission to prepare
  local demonstration files. It does not contact ServiceNow, invoke a model,
  create a ticket, start an activation, push to Gitea, or change a host.
- Decide Grafana data-source ownership and retention separately. The install
  deliberately does not assume a Prometheus, Loki, or other telemetry source.

For a narrower install, use the feature-specific commands and guides linked
from the [documentation index](../index.md).

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-08T15:31:57Z` — Requested by: user — Change: add Dashboard guidance for Grafana, PQC, Gitea, Lightwell, and ServiceNow and provide one install command — Synopsis: Added the safe ordered local-lab shell chain, Dashboard destinations, and operational boundaries.
- `2026-12-09T16:00:17Z` — Requested by: user — Change: make Grafana a standard part of every
  create scenario — Synopsis: Removed the redundant Grafana step because the create workflow
  now reconciles the retained observability node itself.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
