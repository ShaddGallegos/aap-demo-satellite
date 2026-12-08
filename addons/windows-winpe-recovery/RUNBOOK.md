# Windows WinPE Recovery Runbook

This is a planning and evidence runbook, not an automated disaster-recovery
engine. It intentionally omits ISO generation, upload, virtual-media attach,
boot-order changes, and power operations.

1. Record an approved change ID, one exact disposable target, the selected
   provider (`vmware` or `kubevirt`), and a tested rollback reference.
2. Store provider and Windows connection material in the encrypted local Vault,
   then expose it only through least-privilege AAP custom credentials.
3. Run `winpe_recovery_preflight.yml`; it makes no provider connection.
4. Review and test a provider-specific implementation in an isolated branch.
   Preserve TLS certificate validation and exact target selection.
5. Have two people review the ISO hash, target identity, maintenance window,
   and rollback path before any provider write action.
6. After a separately approved recovery, run
   `windows_post_recovery_health.yml` against the exact target and attach its
   non-sensitive result to the change record.

Do not adapt a provider example that disables certificate validation or accepts
provider connection material from environment variables.
