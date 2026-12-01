# Windows WinPE Recovery Lab

This clean-room scenario captures the safe parts of the WinPE recovery design
reviewed from the upstream `oatakan` demo: a separate preflight, a controlled
provider decision, a rollback plan, and a post-recovery Windows health check.
It contains no copied code. The upstream project has no declared license and
contains provider paths that disable certificate validation, so it is reference
material only.

Enablement is a local asset validation only:

```bash
WINPE_RECOVERY_LAB_PREPARE=true aap-demo enable windows-winpe-recovery
```

It creates no ISO, AAP object, credential, provider connection, VM action, or
host change. Re-running it is safe. Disable only clears addon selection; the
versioned runbook remains in the checkout.

The read-only `winpe_recovery_preflight.yml` requires an approval, change ID,
exact target, selected provider, and rollback reference. It deliberately stops
at the planning boundary. `windows_post_recovery_health.yml` uses Windows facts
and service queries to provide post-recovery evidence without changing a host.

Build or select an execution environment containing the pinned
`ansible.windows` collection in `execution-environment/requirements.yml` before
running the post-recovery health check.

See [the Windows recovery labs guide](../../docs/windows-recovery-labs.md) for
the prerequisites and the required provider-specific review boundary.
