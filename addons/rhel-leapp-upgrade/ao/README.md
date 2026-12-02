# Automation Orchestrator approval pattern

Use Automation Orchestrator to coordinate AAP job templates; do not put SSH,
Satellite, or subscription credentials in AO workflow inputs. Create these AAP
templates from the sibling `playbooks/` directory, bound only to a reviewed RHEL
inventory and a least-privilege Vault-backed machine credential:

1. `RHEL | Leapp Estate Report` — `leapp_estate_report.yml`; read-only;
   publishes compact AAP artifacts that AO can display without copying full host
   reports.
2. `RHEL | Leapp Assess` — `leapp_assess.yml`; read-only.
3. `RHEL | Leapp Remediation Adapter` — `leapp_remediation_adapter.yml`;
   requires approval and selects only a source-controlled adapter from the
   owned project catalog.
4. `RHEL | Leapp Pre-upgrade` — `leapp_preupgrade.yml`; requires an approval,
   exact target release, change reference, and maintenance-window identifier.
5. `RHEL | Leapp Upgrade` — `leapp_upgrade.yml`; requires fresh execution and
   reboot approval plus evidence that the report, inhibitors, answerfile,
   backup, and rollback plan were reviewed.
6. `RHEL | Leapp Post-upgrade` — `leapp_postupgrade.yml`; read-only validation
   of the expected application services and operating-system evidence.
7. `RHEL | Leapp Compliance Validate` — `leapp_compliance_validate.yml`; an
   explicitly approved, read-only OpenSCAP evaluation of a locally installed,
   source-controlled Security Guide datastream.
8. `RHEL | Leapp Path Plan` — `leapp_upgrade_path_plan.yml`; read-only and
   never launches an upgrade.

Build an AO workflow with manual trigger → estate report → assess → optional
approved remediation adapter → pre-upgrade → human approval wait → upgrade →
post-upgrade → compliance validation. Persist only report locations, compact
artifact summaries, change reference, approved target release, and AAP job URLs
in the workflow context. Keep full host reports and credentials in AAP/Satellite
under their existing access controls. A rejected approval, any inhibitor, a
failed remediation adapter, a failed reboot, a failed application check, or a
compliance finding terminates the workflow and opens a review path; it must not
retry or progress to another major version automatically.

## MCP and RBAC boundary

An authenticated MCP client may request an AAP template launch or inspect job
state only when its AAP identity has the same scoped permissions as a human
operator. Give a dedicated upgrade-requester team permission to view the RHEL
inventory and launch **Assess**, **Estate Report**, and **Path Plan** only.
Grant the approver team the ability to approve the AO transition. Keep the
rebooting **Upgrade** template, remediation adapters, host credentials, and
Satellite administration outside an AI client's role. MCP plans and explains;
AAP executes and records the action after a human approval.

For a “latest supported release” request, AO creates a sequence of separate
workflows. Each consecutive hop needs newly selected content, a fresh Leapp
report, and a new approval. AO is an approval/orchestration layer; AAP remains
the execution and audit authority.
