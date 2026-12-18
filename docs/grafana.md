---
type: Guide
title: Local Grafana observability
description: Run a retained local Grafana node and use the dashboard's safe observability overview.
tags: [grafana, observability, local]
status: draft
stale_after: 2027-01-28
resource: https://grafana.com/docs/grafana/latest/
---

# Local Grafana observability

Grafana is a required retained Fedora 45 VM outside CRC for every `aap-demo
create` profile, including focused Satellite, full-demo, Lightwell, and the
base AAP workflow. Each create run reconciles the existing local service before
it proceeds; it does not replace the retained node. You can explicitly retry it
with either command:

```bash
aap-demo enable grafana
# or
aap-demo --grafana
```

The reconciliation creates a local HTTPS service, an encrypted administrator
password, and a Grafana landing dashboard. The aap-demo Dashboard includes a
**Grafana observability** panel and a direct, validated link once the service
is ready. If the VM cannot start after the bounded automatic retry, the create
workflow continues and records a warning in the Dashboard and Local Capture
Mailbox with the safe retry command.
The panel uses the dashboard's live redacted inventory for its counts; it does
not claim that Grafana has telemetry simply because the VM is reachable.

For the reviewed Lightwell Single-node OpenShift foundation, use:

```bash
aap-demo create --lightwell --sno
```

That profile reconciles this retained Grafana VM before the cluster workflow.
It does not configure a data source, telemetry retention, or external delivery.

## Telemetry boundary

No Prometheus, Loki, cloud service, user account, or external data source is
connected automatically. Grafana starts with a clear landing dashboard that
asks the operator to add an approved source. This keeps data routing and
retention under the environment owner's review. Grafana data sources can query
metrics, logs, traces, and other telemetry only after one is configured.

## Lifecycle and data

`aap-demo disable grafana` stops the managed VM but preserves its OS disk,
Grafana database, dashboards, plugins, certificate state, and Vault password.

`aap-demo maintenance uninstall --apply --zero` has different, deliberate
behavior: it clears the owned Grafana application data, local CA trust, and
encrypted administrator credential while preserving the managed Grafana VM and
its OS disk. The next `aap-demo enable grafana` cleanly reprovisions the
service on that retained node. The normal uninstall also retains the node and
data. Do not use `--reconfigure` while the Grafana VM exists: it refuses to
strip the credentials needed by the retained service.

The administrator password is stored only under
`aap_demo.grafana.admin_password` in the encrypted Vault. Obtain it only with
`aap-demo status --show-secrets` in a private terminal; it is never shown by
the dashboard or saved in local state.

## Capacity

Plan for two vCPUs, 4 GiB RAM, and a thin-provisioned 40 GiB host disk. The
disk estimate is a planning value rather than a guarantee: any approved
telemetry cache, dashboards, plugins, and database growth need additional
host capacity.

## Edit history

- `2026-12-07T22:46:35Z` — Requested by: user — Change: add a retained Grafana node and dashboard
  observability view — Synopsis: Documented the explicit local service lifecycle, bounded dashboard
  visualization, and zero-reset data cleanup.
- `2026-12-09T16:00:17Z` — Requested by: user — Change: make Grafana a standard part of every
  create scenario — Synopsis: Documented automatic idempotent reconciliation, deferred-work
  visibility, and the safe local retry path.
- `2026-12-16T15:30:11Z` — Requested by: user — Change: show Grafana credentials with status
  secret display — Synopsis: Documented the interactive-only Grafana administrator-password path.
