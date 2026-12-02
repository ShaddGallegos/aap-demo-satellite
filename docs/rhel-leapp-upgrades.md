---
type: Guide
title: RHEL Leapp major-version upgrades
description: Approval-gated AAP and Automation Orchestrator pattern for supported, consecutive RHEL in-place upgrades.
tags: [rhel, leapp, satellite, aap, automation-orchestrator, lifecycle]
status: active
stale_after: 2027-03-02
resource: https://github.com/RedHatOfficial/aap-demo
---

# RHEL Leapp major-version upgrades

The `rhel-leapp-upgrade` addon is a guarded asset pack for AAP and Automation
Orchestrator. It validates local files only; it does not create an AAP object,
contact a host, install Leapp, alter a repository, or start an operating-system
upgrade.

```bash
RHEL_LEAPP_UPGRADE_PREPARE=true aap-demo enable rhel-leapp-upgrade
```

## Non-negotiable boundaries

- Use only a currently documented, supported source and target combination.
  Leapp performs one **consecutive** major-version hop: 7→8, 8→9, or 9→10.
  A request for the latest release is a sequence of independently reviewed
  hops, never a direct 7→10 or 8→10 operation.
- Select the exact target minor release from the current Red Hat matrix. Do not
  infer it from a major version or hard-code an old matrix in a workflow.
- Use a disposable representative system first. Confirm the architecture,
  workload, third-party drivers, HA/clustering, encryption, kernel, storage,
  cloud entitlement, repository, and application support requirements for the
  actual host.
- Preserve entitlement, repository signing, TLS validation, Satellite content
  controls, and least-privilege credentials. No playbook in this project turns
  off a trust check to make a Leapp run progress.
- Take and **test** a backup, snapshot, or restoration procedure before
  upgrade. In-place upgrade rollback is not an automated Leapp action.

## AAP template sequence

Import the playbooks from `addons/rhel-leapp-upgrade/playbooks/` into an owned
private AAP project. Bind remote templates only to an approved RHEL inventory
and a Vault-backed, least-privilege machine credential. Keep credentials out of
extra vars, surveys, inventory variables, AO workflow context, Git, and command
arguments.

| Template | Purpose | Change boundary |
| --- | --- | --- |
| `RHEL \| Leapp Assess` | Confirms RHEL, consecutive path, free-space headroom, and whether Leapp is installed. | Read-only. |
| `RHEL \| Leapp Pre-upgrade` | Runs `leapp preupgrade` for the exact selected target release and blocks when the report contains an inhibitor. | Produces Leapp assessment artifacts; does not replace the installed OS. |
| `RHEL \| Leapp Upgrade` | Runs `leapp upgrade`, reboots, then verifies the major version. | Destructive; requires all explicit approval and evidence variables. |
| `RHEL \| Leapp Post-upgrade` | Checks RPM/subscription evidence and application-owner selected systemd services. | Read-only; requires application-validation and baseline references. |
| `RHEL \| Leapp Compliance Validate` | Evaluates one approved locally installed OpenSCAP Security Guide profile. | Read-only; uses a fixed local datastream path and simple profile ID. |
| `RHEL \| Leapp Path Plan` | Produces the required consecutive hops to a bounded current major. | Read-only; never launches an upgrade. |

Use `serial: 1` for every modifying template. Start with one canary host per
application/service group. Progress to another host only after the AAP job,
monitoring, application validation, backup state, and change record are all
reviewed.

## Mandatory approval evidence

The pre-upgrade template needs an explicit pre-upgrade approval, an exact
target release, a change reference, and a maintenance-window identifier. The
upgrade template separately requires all of the following:

1. The pre-upgrade report was reviewed.
2. Every inhibitor was resolved and a fresh pre-upgrade report was run.
3. Every answerfile question was manually reviewed and approved.
4. A tested recovery method is evidenced: VM snapshot, backup/restore, or a
   bare-metal recovery procedure.
5. An approved rollback-plan reference exists.
6. Application-owner validation and compliance-baseline references exist.
7. Change and maintenance-window references exist.
8. Execution approval and reboot approval are both true.

Do not automate `leapp answer` values from a generic workflow. Answerfile
questions are system-specific and must be reviewed by the application and
platform owners. A failed report, rejected approval, reboot timeout, or failed
post-upgrade validation ends the workflow for human review; it must not retry
or advance to the next major release.

## Satellite and Automation Orchestrator

For Satellite-managed hosts, prefer Satellite's supported Leapp integration:
enable the Leapp plugin, prepare the required content/lifecycle environment and
activation key, configure remote-execution SSH trust, run the pre-upgrade
check, remediate selected supported items, and rerun the report before upgrade.
The local Satellite lab remains a demonstration environment; it does not make a
customer workload eligible for an upgrade.

Automation Orchestrator coordinates the approval sequence, but it does not hold
host or Satellite credentials and does not become the execution authority:

```mermaid
flowchart LR
  AO[Automation Orchestrator\nmanual trigger + approval] --> A1[AAP: assess]
  A1 --> A2[AAP: Leapp pre-upgrade]
  A2 --> R{All inhibitors resolved\nanswerfile reviewed?}
  R -- no --> Review[Human remediation + fresh report]
  Review --> A2
  R -- yes --> Approve{Fresh human approval\nbackup + rollback evidence}
  Approve -- rejected --> Stop[Stop and retain evidence]
  Approve -- approved --> A3[AAP: one-host Leapp upgrade + reboot]
  A3 --> A4[AAP: post-upgrade application validation]
  A4 --> A5[AAP: approved OpenSCAP evidence]
  A5 --> Next{Another consecutive hop?}
  Next -- yes --> A2
  Next -- no --> Done[Close change after app validation]
```

Each route back to `A2` requires a new exact target release and a fresh report.
“Latest supported” therefore means repeating this workflow for each hop, with a
new approval—not looping unattended upgrades.

## Service, MCP, and RBAC model

Treat Leapp as a deliberately small AAP service catalog, not an unrestricted AI
or shell interface. The catalog has separate read-only templates (estate,
assessment, path plan), review-gated templates (remediation and pre-upgrade),
and a rebooting template (upgrade). AAP RBAC must grant each team only the
inventory, credential *use*, and templates it needs. Application teams can
request or approve an upgrade for their own inventory group; platform operators
retain the upgrade credential and content-management authority.

The installed AAP MCP server can expose the same AAP interfaces to an
authenticated LLM or agent. It must use a dedicated low-privilege AAP identity:
allow it to read inventories, job status, and redacted artifacts, and to launch
only the safe discovery templates. Do not give an AI identity use of host or
Satellite credentials, approval rights, arbitrary extra variables, remediation
selection, or the rebooting upgrade template. An MCP request can prepare a
campaign and explain an AAP result; a named human approver still authorizes the
separate AO transition before the one-host upgrade job is launched.

The estate, post-upgrade, and compliance playbooks publish compact AAP job
artifacts for campaign dashboards: RHEL major, Leapp/report state, inhibitor
count, expected-service result, and compliance outcome. Full host reports stay
on the host or in AAP under its normal audit and access controls.

## Application continuity and recovery

Every service group needs a source-controlled application validation plan.
`RHEL | Leapp Post-upgrade` verifies the explicitly listed systemd units; add
customer-owned, reviewed adapters for endpoint, transaction, middleware, EDR,
backup, and monitoring checks. Never pass commands, service definitions, or
agent configuration from an AO/MCP prompt or an AAP survey into a shell task.

The service requires recovery evidence before the operating-system replacement:
the operator selects `snapshot`, `backup-restore`, or `bare-metal-recovery`,
records a tested evidence reference, and supplies a rollback plan. Leapp does
not perform a generic in-place rollback, and neither snapshot creation nor a
successful pre-check can guarantee no application interruption. Failed
application or compliance validation stops the campaign for the responsible
application/platform owners to decide recovery or remediation.

## Local plan and dashboard

Use the Patch Labs panel in the dashboard or create a reference-only local
plan. The profile contains no credentials and is written mode `0600`.

```bash
aap-demo patch-lab plan rhel-leapp
aap-demo patch-lab profile init rhel-leapp ~/.aap-demo/patch-labs/rhel-leapp.json
aap-demo patch-lab profile validate ~/.aap-demo/patch-labs/rhel-leapp.json
```

The profile validation forces a one-major hop, exact target release, reviewed
report and answerfile flags, inhibitor resolution, backup/rollback references,
and a change reference. It creates no Satellite content because supported RHEL
Leapp content must be prepared through the customer-approved Satellite/RHSM
path, not a generic custom RPM repository.

## Vendor references

- [RHEL 7 to RHEL 8 upgrade guide](https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/8/html/upgrading_from_rhel_7_to_rhel_8)
- [RHEL 8 to RHEL 9 supported upgrade paths](https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/9/html/upgrading_from_rhel_8_to_rhel_9/con_supported-upgrade-paths_upgrading-from-rhel-8-to-rhel-9)
- [RHEL 9 to RHEL 10 supported upgrade paths](https://docs.redhat.com/en/documentation/red_hat_enterprise_linux/10/html/upgrading_from_rhel_9_to_rhel_10/supported-upgrade-paths)
- [Satellite: upgrading hosts to the next major RHEL release](https://docs.redhat.com/en/documentation/red_hat_satellite/6.18/html/managing_hosts/upgrading_hosts_to_next_major_release_managing-hosts)
