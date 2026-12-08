# Windows Operations Lab

This clean-room asset pack is inspired by the operational scenarios reviewed
from the upstream `oatakan` examples, but contains no copied code. The upstream
repository has no declared license and includes insecure WinRM examples, so it
is reference material only.

Enablement validates this local pack only:

```bash
WINDOWS_OPERATIONS_LAB_PREPARE=true aap-demo enable windows-operations-lab
```

It does not create an AAP project, credential, inventory, template, connection,
update, reboot, or service restart. Re-running it is safe and produces the same
result. Disable only clears the selected addon state; checked-in assets remain.

## Assets

- `windows_health_check.yml` gathers Windows facts and reports the state of
  `W3SVC` and `WinRM` without changing a target.
- `windows_patch.yml` requires an explicit approval flag and maintenance-window
  identifier before `ansible.windows.win_updates` can install updates.
- `windows_service_recovery.yml` can start only `W3SVC` or `WinRM`, after the
  same explicit approval gate.

Build or select an execution environment containing the pinned
`ansible.windows` collection in `execution-environment/requirements.yml`.
Use a disposable Windows inventory first.

## Credential and transport boundary

Create a least-privilege AAP custom credential from values stored in the
encrypted `~/.ansible/conf/env.yml` Vault. Do not put connection values in an
inventory, extra variables, Git, or a command line. Use PSRP or WinRM over TLS
with a trusted certificate. The assets deliberately contain no insecure TLS
override, Basic transport, or certificate-validation bypass.

See [the Windows recovery labs guide](../../docs/windows-recovery-labs.md) for
the import sequence, approval boundaries, and WinPE companion scenario.
