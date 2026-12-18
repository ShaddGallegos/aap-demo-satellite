---
type: Guide
title: Fleet reporting reference architecture
description: A phased, opt-in architecture for a local Fleet Reporting Node, normalized platform labels, and reviewable observability connections.
tags: [observability, grafana, prometheus, loki, aap, satellite, security]
status: draft
stale_after: 2027-03-14
resource: https://github.com/RedHatOfficial/aap-demo
---

# Fleet reporting reference architecture

This is a reference architecture for a separately managed **Fleet Reporting
Node**. It complements the retained local Grafana VM described in [Local
Grafana observability](grafana.md); it does not change that add-on's explicit
no-data-source default. Neither system collects data, authorizes automation,
or proves a host is healthy just because it is reachable.

The complete reference pack is present in [`fleet-reporting/`](../fleet-reporting/):
platform discovery, hardened RHEL HTTPS foundation, self-hosted portal, Grafana
dashboard definitions, local collector/report service, bounded EDA routing,
advisory triage, no-change remediation planning, and synthetic-event simulation.

## Architecture

```mermaid
flowchart TB
  Operator[Operator] --> Gitea[Owned Gitea repository]
  Gitea --> AAP[AAP project and reviewed templates]
  AAP --> Detect[detect_platform role]
  Detect --> Labels[Normalized AAP facts and optional node_exporter labels]

  subgraph Managed[Explicitly approved managed targets]
    RHEL[RHEL nodes]
    MS[MicroShift or SNO nodes]
    Cloud[Cloud or VMware nodes]
  end

  Labels --> RHEL
  Labels --> MS
  Labels --> Cloud

  subgraph Reporting[Dedicated Fleet Reporting Node]
    Nginx[Nginx HTTPS entry point]
    Portal[Reporting portal - Phase 2]
    Metrics[Prometheus - separately approved]
    Logs[Loki - separately approved]
    Grafana[Grafana - separately approved]
    Reports[HTML and PDF renderer - Phase 2]
  end

  RHEL -. approved metrics and log policy .-> Metrics
  MS -. approved metrics and log policy .-> Metrics
  Cloud -. approved metrics and log policy .-> Metrics
  RHEL -. approved log policy .-> Logs
  MS -. approved log policy .-> Logs
  Cloud -. approved log policy .-> Logs
  Metrics --> Grafana
  Logs --> Grafana
  Grafana --> Portal
  Portal --> Nginx
  Portal --> Reports

  Alertmanager[Alertmanager] -. bounded event .-> EDA[EDA]
  EDA --> Triage[Advisory triage]
  Triage --> AAP[AAP review artifact]
  AAP --> Approval{Named human approval}
  Approval -->|approved| Plan[Platform-aware plan]
  Plan --> Separate[Separately reviewed action]
  Approval -->|rejected| Review[Review or stop]
```

Solid connections in this diagram are the intended local control path. Dotted
connections are future or operator-approved integrations. They must be
configured with explicit endpoint, retention, credential, network, and
least-privilege decisions. In particular, log and audit collection can contain
personal or security-sensitive material; it is never enabled by the supplied
Phase 1 playbooks.

## Phase 1 repository blueprint

The root repository remains the Gitea source of truth. The following is the
target layout, with the Phase 1 paths implemented now and future paths shown
only as planned ownership boundaries.

```text
fleet-reporting/
  README.md                              # Phase 1 entry point and boundaries
  ansible/
    inventories/example/hosts.yml        # documentation-only inventory
    playbooks/detect-platform.yml        # Phase 1 detection entry point
    playbooks/preflight-fleet-reporting.yml # read-only reporting-node preflight
    playbooks/deploy-fleet-reporting.yml # Phase 1 reporting-node foundation
    roles/detect_platform/               # Phase 1 normalized facts and labels
    roles/fleet_reporting_node/          # Phase 1 RHEL HTTPS foundation
    requirements.yml
  grafana/dashboards/                    # Phase 2 overview and node dashboards
  observability/                         # Prometheus and Loki configs (owner-supplied)
  portal/site/                           # Phase 2 self-hosted PatternFly-style portal
  reporting/                             # Phase 2 collector and HTML/PDF exporter
  common/                                # Locked shared evidence-document store
  eda/                                   # Phase 3 event sources and AAP playbooks
  triage/                                # Phase 3 bounded advisory triage service
  ansible/roles/remediate_infra/          # Phase 3 no-change adapter planner
  scripts/run-live-demo.sh               # Phase 3 reversible synthetic-event demo
```

The repository does not include an action adapter that changes a host or
provider. Those mutations require their own reviewed, source-controlled
implementation and approval path.

## Platform detection and labels

`detect_platform` uses Ansible virtualization facts and local, read-only
markers for MicroShift, Kubernetes, and OpenShift Virtualization. It exposes
these normalized, cacheable host facts:

| Fact | Values / purpose |
| --- | --- |
| `platform_type` | `libvirt`, `vmware`, `aws`, `gcp`, `azure`, `microshift`, `openshift`, `openshift-virt`, `container`, or `baremetal` |
| `hypervisor_or_region` | Detected hypervisor type or an approved cloud metadata location |
| `cluster_role` | `standalone`, `microshift-node`, `openshift-node`, or `openshift-virtualization-node` |
| `node_tier` | Inventory-owned tier, otherwise `infrastructure` for the reporting group or `registered` |

The values appear in the AAP job artifact as `fleet_platform`. They can also
be written as a `fleet_platform_info` metric to an already installed
`node_exporter` textfile collector. Set both of these inventory/group
variables only after reviewing the target directory ownership and scrape
configuration:

```yaml
detect_platform_write_prometheus_labels: true
detect_platform_prometheus_textfile_collector_path: /var/lib/node_exporter/textfile_collector
```

Cloud metadata checks are disabled by default. If the platform owner allows
them, set `detect_platform_enable_cloud_metadata: true`. The role uses short,
no-proxy IMDS requests and does not publish tokens or instance IDs in task
output; it keeps only the normalized provider and location. A missing or
unreachable endpoint results in `none`/`unknown`, never a remediation action.

The role does not call Satellite. For a Satellite-managed estate, map the AAP
artifact facts into host parameters through a separately reviewed Satellite
inventory or fact-upload workflow. This preserves the Satellite credential and
ownership boundary instead of giving an all-host discovery play direct
Satellite API access.

## Fleet Reporting Node foundation

`deploy-fleet-reporting.yml` is limited to the `fleet_reporting` inventory
group and requires a RHEL-family host. It installs Nginx, firewalld, OpenSSL,
and the SELinux tooling needed for an HTTPS landing page; creates a non-login
service identity and appropriately labelled state directories; restricts the
listener with per-source firewalld rich rules; and validates Nginx before it
starts.

For an isolated local lab, the default creates one self-signed certificate.
Use organization-issued TLS material instead by setting
`fleet_reporting_node_generate_local_tls: false` and supplying the two protected
file paths out of band. Never add a private key or password to inventory,
playbook variables, source control, AAP extra vars, or job output.

The portal uses semantic HTML, keyboard-operable controls, visible focus,
responsive cards and tables, text status in addition to color, and local
system-font fallbacks. Its layout follows PatternFly dashboard, card, status,
table, empty-state, and topology patterns without loading an unapproved remote
dependency. No logo, remote font, image, analytics, or tracking resource is
introduced. No official Red Hat asset is used; an authorized asset from the
Brand Portal would be required before one is added.

## Phase 2 portal, dashboards, and reports

`fleet_reporting_portal` installs the local portal and Python report service
behind the Phase 1 Nginx HTTPS endpoint. The browser polls
`/api/v1/snapshot` every five seconds and renders only the current minimized
snapshot. It distinguishes a source that is unavailable, unconfigured, or
disabled from a healthy fleet state. The page has a filterable node table,
issue ledger, advisory recommendation panel, accessible dependency map, and
standalone HTML export. The PDF button calls the local report service; it
returns a clear unavailable response until the optional PDF renderer is
approved and installed.

The portal and advisory triage processes each provide a loopback-only
`/healthz` endpoint. The deployment playbook checks both after starting their
systemd services. The endpoint exposes only service readiness and whether a
snapshot has been published; it does not expose an inventory, endpoint,
credential, alert, or report.

The JSON definitions in `grafana/dashboards/` provision a five-second Fleet
Overview and a node drill-down dashboard. They use the `$platform` and `$node`
variables, read Prometheus metrics and explicitly configured Loki logs, and do
not contain an endpoint, token, user name, or data source definition. Import
them only after assigning reviewed Prometheus and Loki data-source UIDs to
`DS_PROMETHEUS` and `DS_LOKI`.

### Enable reviewed collection

The collector is installed but its systemd timer remains disabled. It starts
only if this explicit setting accompanies reviewed endpoint and CA paths:

```yaml
fleet_reporting_portal_enable_collection_timer: true
fleet_reporting_portal_prometheus_url: https://prometheus.lab.example
fleet_reporting_portal_prometheus_ca_file: /etc/pki/ca-trust/source/anchors/observability-ca.pem
fleet_reporting_portal_loki_url: https://loki.lab.example
fleet_reporting_portal_loki_ca_file: /etc/pki/ca-trust/source/anchors/observability-ca.pem
fleet_reporting_portal_loki_activity_query: '{job="audit"} |= "sudo"'
fleet_reporting_portal_include_activity_summaries: false
```

When collection is enabled, deployment validates the configuration before it
starts the timer. Prometheus and Loki endpoints must use HTTPS, cannot embed
credentials, query strings, or fragments, and require an absolute CA-file
path. Validation does not contact either endpoint. Use the same check manually:

```bash
python3 fleet-reporting/reporting/fleet_reporting.py validate-config \
  --config fleet-reporting/reporting/sources.example.json
```

The higher-level [telemetry profile](../fleet-reporting/observability/telemetry-profile.example.json)
also declares a 1–90 day retention bound, required normalized labels, raw-log
exclusion, and Vault-key references for bearer tokens. Validate it offline with
`observability/validate_telemetry_profile.py`; the validator rejects plaintext
credentials and unsafe endpoint forms. It never reads a Vault value.

The collection timer runs every five minutes. The portal refresh interval does
not change collection cadence or trigger automation. The report collector
uses the Prometheus HTTP API to produce node resource and availability evidence
and can calculate a PQC score from an owner-provided metric. Loki activity is
disabled by default; when explicitly enabled, it stores only a normalized event
summary, host label, severity, and timestamp—not the raw log line.
Each collection refresh preserves the current bounded triage incidents,
recommendations, and dependency evidence instead of overwriting them.
The collector and triage service also use one advisory file lock for the
snapshot read/merge/write operation, preventing concurrent updates from
silently clobbering evidence on the RHEL reporting node.

The equivalent manual workflow is useful for a first review:

```bash
python3 fleet-reporting/reporting/fleet_reporting.py collect \
  --config fleet-reporting/reporting/sources.example.json \
  --output /var/lib/fleet-reporting/snapshot.json
python3 fleet-reporting/reporting/fleet_reporting.py export \
  --snapshot /var/lib/fleet-reporting/snapshot.json \
  --format html --output fleet-report.html
```

PDF export uses the optional, pinned WeasyPrint 70.0 dependency in
`reporting/requirements.txt`. Approve its package source and native rendering
dependencies before installation; this project does not install it
automatically. The current release supports Python 3.10 and later, so use a
compatible reporting-node interpreter. [WeasyPrint on PyPI](https://pypi.org/project/weasyprint/)
documents the release and its Python requirement.

## Run and validate

Install the two required collections in an isolated automation environment:

```bash
cd fleet-reporting/ansible
ansible-galaxy collection install -r requirements.yml
ansible-playbook --syntax-check -i inventories/example/hosts.yml playbooks/detect-platform.yml
ansible-playbook --syntax-check -i inventories/example/hosts.yml playbooks/preflight-fleet-reporting.yml
ansible-playbook --syntax-check -i inventories/example/hosts.yml playbooks/deploy-fleet-reporting.yml
```

Replace the documentation inventory before execution. Start with the
read-only detection and preflight playbooks against a disposable approved
target. The preflight reports SELinux enforcement, firewalld state, storage
headroom, and the scoped HTTPS listener without changing any of them. Then
review the reporting-node group's address, source networks, certificate path,
and SELinux/firewall policy before deploying the HTTPS foundation.

## Phase 3 EDA, advisory triage, and safe simulation

The `eda/rulebooks/fleet-triage.yml` rulebook accepts only four normalized
event types: suspicious activity, resource degradation, PQC drift, and CVE
advisory. It listens on loopback port 5001, then launches the AAP template
`Fleet | Triage normalized alert`. That template validates a reviewed HTTPS
triage endpoint, publishes only short normalized fields, and records a compact
job artifact. It does not send a raw audit record, user password, token,
certificate, command, or untrusted free-form event content.

The local `triage/fleet_triage.py` service also binds to loopback by default.
It derives a deterministic recommendation for every allow-listed event and
adds it to the snapshot used by the portal. An operator may configure an
OpenAI-compatible model endpoint, model name, and CA file through protected
deployment variables. The model receives only event type, node, affected
nodes, and the fixed advisory instruction. Its response is capped, labelled
as an advisory, and falls back safely if unavailable. It has no credential,
AAP, Satellite, SSH, host, cloud, or approval capability.

Triage retains at most 200 normalized incidents and their matching
recommendations in the reporting snapshot by default. Set
`fleet_reporting_triage_max_events` only after the data owner has approved a
different small retention bound. Raw logs are never retained by this service.

Do not expose either loopback listener directly. To connect an AAP execution
environment to the triage endpoint, an owner must separately configure a
mutually authenticated or otherwise authenticated HTTPS proxy, a private
source subnet, matching permanent and runtime firewalld rules, and the
required SELinux labels. Keep SELinux enforcing and firewalld active; do not
use a trusted zone, `0.0.0.0/0`, permissive mode, or a broad custom policy.
The exact review evidence is captured in the
[EDA-to-triage ingress contract](../fleet-reporting/integration/eda-triage-ingress.md).

## Integration and release validation

`integration/validate-reporting-node.yml` is a read-only post-deployment
check. Given a reviewed portal URL and CA path, it verifies HTTPS certificate
validation, portal and loopback triage health, and the three local service
states. Run it only against the owner-approved disposable reporting node; it
does not configure telemetry, alter a service, or change policy.

Before an import or release, generate a source SBOM with
`supply-chain/generate-sbom.py`, sign it in the organization-approved build
system, and record component versions, image/wheel digests, and the commit ID.
The supply-chain handoff lists supported runtime baselines and the required
upgrade/canary path.

`roles/remediate_infra` is the explicit stop point. Its
`remediation-plan.yml` accepts only an allow-listed action and requires a
change ID, named approver, and rollback reference. It detects the selected
platform and publishes a no-change native adapter plan. It does not contact
libvirt, Kubernetes, OpenShift, vCenter, AWS, GCP, Azure, Satellite, or a
host firewall. A production-like action needs a separate adapter with its own
least-privilege credential, canary, proof of policy state, and rollback test.

### Synthetic live demonstration

`scripts/run-live-demo.sh` is safe by construction. With `--apply`, it posts
four static, allow-listed synthetic events to local advisory triage:

| Scenario | Portal evidence | What it never does |
| --- | --- | --- |
| Suspicious activity | Critical account-investigation recommendation | Attempts SSH or `sudo`, reads auth logs, or locks an account |
| Resource degradation | High impact recommendation for two named dependent nodes | Exhausts CPU, memory, disk, or a service |
| PQC drift | Medium compatibility and rollback recommendation | Changes SSH, TLS, or system crypto policy |
| CVE advisory | High errata-review recommendation | Applies a package, contacts Satellite, or restarts a service |

Run without arguments to preview. `--apply` has no managed-host side effect.
`--restore` calls a disabled-by-default loopback endpoint that removes only
the synthetic records tagged as demo evidence; it does not remove telemetry,
host state, or AAP records. Enable that endpoint only on a disposable lab:

```yaml
fleet_reporting_triage_allow_demo_reset: true
```

An alert, recommendation, dashboard color, or model response is not an
approval and is never sufficient evidence to isolate a host, change a crypto
policy, lock an account, patch software, scale a workload, or change a cloud
or virtualization control.

## Edit history

- `2026-12-14T00:00:00-07:00` — Requested by: user — Change: add the Phase 1
  Fleet Reporting Node architecture and automation reference pack — Synopsis:
  Added a phased architecture, repository blueprint, normalized platform
  labels, and an opt-in RHEL HTTPS reporting-node foundation without connecting
  telemetry or remediation.
- `2026-12-14T00:00:00-07:00` — Requested by: user — Change: implement Fleet
  Reporting Phase 2 — Synopsis: Added the self-hosted accessible portal,
  Grafana overview and drill-down definitions, local evidence collector, and
  standalone HTML/PDF export path while keeping collection opt-in.
- `2026-12-14T00:00:00-07:00` — Requested by: user — Change: implement Fleet
  Reporting Phase 3 — Synopsis: Added loopback-only EDA routing, bounded
  advisory triage, a no-change platform remediation planner, and four
  reversible synthetic demonstration events.
- `2026-12-14T00:00:00-07:00` — Requested by: user — Change: make reporting
  evidence updates concurrency-safe — Synopsis: Added a shared locked,
  atomic evidence store so concurrent collection and triage updates preserve
  one another.
