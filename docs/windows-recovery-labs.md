---
type: Guide
title: Windows operations and recovery labs
description: Clean-room, approval-gated Windows automation assets and a provider-neutral WinPE recovery planning boundary.
tags: [windows, patching, winpe, recovery, security]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# Windows operations and recovery labs

The Windows labs are optional, local asset packs. They were designed after a
review of public scenario ideas, not copied from them. The referenced upstream
repositories have no declared license and include unsafe transport examples, so
their code is not included in this project.

## Windows operations

Prepare the asset pack explicitly:

```bash
WINDOWS_OPERATIONS_LAB_PREPARE=true aap-demo enable windows-operations-lab
```

It validates three playbooks but creates nothing:

- a read-only Windows health check;
- an update playbook requiring `windows_change_approved=true` and a maintenance
  window identifier;
- an allow-listed service recovery playbook for only `W3SVC` and `WinRM`, with
  the same approval requirement.

Import the reviewed files into an owned private AAP project. Create a
least-privilege AAP custom credential from values held in the encrypted local
Vault at `~/.ansible/conf/env.yml`; do not place connection material in Git,
inventories, extra variables, or command arguments. Use PSRP or WinRM over TLS
with certificate validation. Run the health check on one disposable target
before permitting a changing job.

## WinPE recovery boundary

Prepare the companion recovery runbook explicitly:

```bash
WINPE_RECOVERY_LAB_PREPARE=true aap-demo enable windows-winpe-recovery
```

The supplied preflight requires an approved change, exact target, selected
provider (`vmware` or `kubevirt`), and rollback reference. It does not contact
a provider. The runbook intentionally has no ISO generation, upload, virtual
media attach, boot-order, or power operation. Those actions are specific to a
customer image, provider version, network design, and rollback method; they
must be reviewed and tested in a separate, owned implementation.

After a separately approved recovery, use the post-recovery health check to
capture Windows facts and the state of `WinRM` and `W3SVC`. Attach that
non-sensitive evidence to the change record.

## What the labs reject

Both packs reject repository assets that disable certificate validation, use
Basic WinRM transport, or turn off Git TLS checks. They collect no values and
do not create AAP projects, inventories, credentials, or templates. Re-running
either preparation command is idempotent.

## References

- [Ansible Windows update module](https://docs.ansible.com/projects/ansible/latest/collections/ansible/windows/win_updates_module.html)
- [AAP 2.7: securely connect to Windows hosts](https://docs.redhat.com/en/documentation/red_hat_ansible_automation_platform/2.7/integrate-connect_securely_to_windows_hosts)
