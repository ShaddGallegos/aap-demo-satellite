# Fleet reporting reference pack

This directory is an opt-in, source-controlled reference pack for a separate
Fleet Reporting Node. It is not wired into `aap-demo create`, the retained
local Grafana VM, AAP, Satellite, Gitea, or any managed host.

Phase 1 supplies a safe RHEL reporting-node foundation and a platform-label
discovery role. Phase 2 adds a self-hosted portal, Grafana dashboard JSON, and
the local collector/exporter. It deliberately does **not** enroll a telemetry
source, collect user activity, install Prometheus, Loki, or Grafana from an
unreviewed repository, or launch remediation. Those connections need an
owner-approved retention, credential, network, and supply-chain decision.

Phase 3 adds bounded EDA routing, advisory triage, a platform-aware
remediation planning role, and a reversible synthetic-event demonstration. It
does not allow EDA, a model, or the demo script to change a host. A named human
approval, change reference, rollback reference, and separately reviewed action
playbook remain required for every mutation.

Read [the architecture guide](../docs/fleet-reporting-architecture.md) before
running the playbooks. The example inventory contains documentation addresses
only; replace them with an explicitly approved lab inventory.

```bash
cd fleet-reporting/ansible
ansible-playbook -i inventories/example/hosts.yml playbooks/detect-platform.yml
ansible-playbook -i inventories/example/hosts.yml playbooks/preflight-fleet-reporting.yml
ansible-playbook -i inventories/example/hosts.yml playbooks/deploy-fleet-reporting.yml
```

The deployment playbook requires the target selected as `fleet_reporting` to
be a RHEL-family host. It installs the self-hosted portal and local report API
behind HTTPS. Use an organization-issued certificate by setting the certificate
and key variables; otherwise the explicitly local self-signed certificate is
used. The portal clearly reports unavailable sources as unknown.

Run the read-only preflight before deployment. It requires a RHEL-family
target, enforcing SELinux, active firewalld, an available HTTPS port, and 20
GiB free on `/var` (or `/` when `/var` is not separate). It does not change
any service, port, file label, firewall rule, or host setting.

To collect evidence, set the reviewed Prometheus and optional Loki endpoint
variables in approved inventory or AAP encrypted configuration, then set
`fleet_reporting_portal_enable_collection_timer: true`. Never place an API
token or private key in this repository, in inventory, or in an AAP extra var.
The [architecture guide](../docs/fleet-reporting-architecture.md) defines the
source schema, report export, and PDF dependency.

Validate the non-secret telemetry/retention contract before configuring a
source. The profile contains only Vault key references, never a token value:

```bash
python3 observability/validate_telemetry_profile.py \
  observability/telemetry-profile.example.json
```

Use [the integration validation playbook](integration/validate-reporting-node.yml)
only against an approved deployed node. The mTLS and private-ingress
requirements for an off-host EDA connection are in
[the ingress contract](integration/eda-triage-ingress.md).

After the triage service is deployed on the reporting node, preview the four
synthetic scenarios or publish them to its loopback endpoint:

```bash
fleet-reporting/scripts/run-live-demo.sh
fleet-reporting/scripts/run-live-demo.sh --apply
```

The script only adds synthetic evidence to the reporting snapshot. It never
attempts a login, `sudo`, account lock, patch, crypto-policy change, network
isolation, cloud action, or OpenShift action. `--restore` removes only those
synthetic records after the local reset endpoint has been explicitly enabled.
