# RHEL Leapp Major Upgrade Lab

This opt-in asset pack provides AAP playbooks and an Automation Orchestrator
approval pattern for in-place **consecutive** RHEL major-version upgrades.
Enablement validates local files only:

```bash
RHEL_LEAPP_UPGRADE_PREPARE=true aap-demo enable rhel-leapp-upgrade
```

It never creates an AAP record, reaches a host, installs Leapp, changes content,
runs a command, or reboots a system.

## Operating model

Import the versioned playbooks into an owned private AAP project. Bind host
templates only to a reviewed RHEL inventory and a least-privilege credential
backed by `~/.ansible/conf/env.yml`. Use the AO pattern in [`ao/README.md`](ao/README.md)
to put a human approval between pre-upgrade and the rebooting upgrade.

The playbooks intentionally reject direct multi-major upgrades. A request to go
from RHEL 8 to the newest supported RHEL release becomes separately approved
8→9 and 9→10 workflows. For each hop, confirm the current supported source and
target-minor matrix, content views or RHSM repositories, architecture, workload
constraints, backup/snapshot, tested rollback procedure, maintenance window,
and application recovery plan.

Run `leapp preupgrade` repeatedly until every inhibitor is remediated. Review
`/var/log/leapp/leapp-report.txt` and every generated answerfile response; do
not auto-answer Leapp questions. The upgrade playbook requires those review
flags, a change reference, a maintenance-window identifier, backup evidence, a
tested recovery method (snapshot, backup/restore, or bare-metal recovery),
rollback evidence, an application-owner validation plan, a compliance-baseline
reference, explicit execution approval, and separate reboot approval. It
executes serially, one host at a time. A snapshot is valuable VM recovery
evidence, not a promise of instant or risk-free application rollback.

The estate-report playbook publishes a compact, redacted AAP artifact per host
(RHEL major, Leapp installed, report present, inhibitor count). The post-upgrade
and OpenSCAP playbooks publish similarly compact artifacts for expected service
state and compliance outcome. Use them in an AAP or AO dashboard/service intake
without copying full Leapp or SCAP reports.
The remediation-adapter playbook is deliberately source-controlled and allow-
listed: the included entitlement-refresh adapter is an example. Put monitoring,
security-agent, middleware, and application adapters in the owned private
project, review them with their owners, and add their IDs to the fixed catalog
in the playbook. Do not turn a survey value into an arbitrary command or role.

Satellite-managed hosts should use Satellite's supported Leapp plugin,
repositories/content views, lifecycle environment, activation key, remote
execution trust, and host prerequisites. Do not use this pack to bypass
subscription, content signature, TLS, or Red Hat support-policy checks.

See [`docs/rhel-leapp-upgrades.md`](../../docs/rhel-leapp-upgrades.md) and the
current Red Hat documentation before running a template.
