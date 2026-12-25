---
type: Reference
title: Credential Vault
description: Store aap-demo secrets in the shared encrypted Ansible Vault without exposing their values.
tags: [security, credentials, vault]
---

# Credential Vault

`aap-demo` stores persistent secrets in the shared Ansible Vault at
`~/.ansible/conf/env.yml`. Its Vault password file is
`~/.ansible/conf/.vaultpass.txt`. The configuration directory is mode `0700`;
both files are mode `0600`. The command checks and repairs those modes whenever
it reads or writes a managed value.

Do not put secrets in shell history, command arguments, repository files, or
the dashboard. Do not decrypt the Vault to inspect it. Use the relevant
interactive command to enter or replace a value; `aap-demo` writes only that
key while preserving unrelated Vault data.

## Managed entries

Entries are created only when the corresponding profile needs them. A missing
entry is not an error until its feature is enabled.

| Feature | Vault entries |
| --- | --- |
| Red Hat, Fleet, and RHOKP (profile-dependent) | `aap_demo.redhat.offline_token`, `aap_demo.redhat.cdn_username`, `aap_demo.redhat.cdn_password`, `aap_demo.redhat.account_number`, `aap_demo.redhat.aap_subscription_id` |
| OpenShift and Satellite mirroring | `aap_demo.redhat.pull_secret`, `aap_demo.redhat.registry_username`, `aap_demo.redhat.registry_token` |
| Automation Hub | `ah_offline_token` |
| Private Automation Hub | `aap_demo.pah.username`, `aap_demo.pah.password`, `aap_demo.pah.token` |
| Fleet access | `aap_demo.fleet.ssh_private_key`, `aap_demo.fleet.legacy_ssh_private_key`, `aap_demo.fleet.node_<index>.password` |
| Gitea | `aap_demo.gitea.admin_password` |
| Grafana | `aap_demo.grafana.admin_password` |
| Lightwell | `aap_demo.lightwell.openflake_password`, `aap_demo.lightwell.postgres_password`, `aap_demo.lightwell.openflake_secret`, `aap_demo.lightwell.gitea_token`, `aap_demo.lightwell.ao_client_id`, `aap_demo.lightwell.ao_client_secret` |
| Satellite lab | `aap_demo.satellite.admin_password`, `aap_demo.satellite.root_password`, `aap_demo.satellite.provisioning_root_password` |
| Automation Orchestrator | `aap_demo.ao.initial_admin_password` |
| Optional GitHub integration | `aap_demo.github.token` |
| Scenario intake | `aap_demo.scenario.<scenario>.intake.*` for every interactive intake value, including its intake-schema version, plus `aap_demo.scenario.<scenario>.git_credential` and `aap_demo.scenario.<scenario>.telemetry_credential` for a separately approved adapter |
| Local roadmap approval metadata | `aap_demo.approvals.rm_auto_01.*` for the version, exact roadmap/scenario/boundary, affirmative decision, issued/expiry times, and `external_actions: false`; it is non-secret scoped metadata retained for 24 hours |
| Safety acknowledgement metadata | `aap_demo.safety.feature_consents` (non-secret, saved only after an interactive scoped acknowledgement and reused by profile or standalone retries) |
| One-time installer choices | `aap_demo.install.crc_cpus`, `aap_demo.install.crc_memory_mb`, `aap_demo.install.crc_disk`, `aap_demo.install.crc_pv_size`, `aap_demo.install.temp_swap_enabled`, `aap_demo.install.temp_swap_size_gb`, `aap_demo.install.ollama_storage_size` |
| Future cloud adapters | Reserved `aap_demo.cloud.<provider>.*` namespace; no cloud secret is collected by the current planning command |

`aap_demo.cluster.*`, `aap_demo.project.name`, and
`aap_demo.safety.feature_consents` are retained metadata, not credentials. The
Vault may also contain entries belonging to another tool; the cleanup workflow
removes only `aap-demo`-managed keys.

The `aap_demo.install.*` values are validated resource or storage preferences,
not secrets. They are retained in the same encrypted file so a full-profile
retry can reuse one-time choices without stopping behind a later add-on prompt.
Use the owning interactive command and its documented environment override to
change a preference; do not decrypt or hand-edit the Vault.

## Variable ownership contract

The typed configuration schema classifies every saved setting as non-secret and
stores it in `~/.config/aap-demo/config.yaml`. Its complete setting catalog is
in [Settings reference](reference/settings.md#saved-setting-reference) and is
checked in CI. A value that authenticates, authorizes, identifies a private key,
or can grant access belongs to this encrypted Vault instead. Do not work around
that boundary by putting it in a generic add-on option, playbook variable,
environment file, dashboard form, or command argument.

The Vault has no catch-all free-form configuration namespace: each managed
secret or retained intake value must be named in the table above and owned by a
specific command or scenario. This keeps replacement idempotent—rerunning the
owner updates the same key while preserving unrelated Vault entries—and makes
unknown values a review item rather than silent state.

## Safe setup and review

Use the feature that owns a credential:

```bash
aap-demo fleet auth
aap-demo enable setup-pah
aap-demo credentials github configure
```

Satellite and Lightwell generate their lab-specific secrets during their
managed preparation. Their values remain encrypted and are supplied to child
processes through protected temporary files or standard input, not command-line
arguments.

When an interactive local create has neither a pull secret nor a Red Hat
offline token, it prompts for the Customer Portal offline token without echoing
it. The command stores the token in `aap_demo.redhat.offline_token`, retrieves
the pull secret through Red Hat's authenticated API, validates its `auths`
mapping, and stores it as `aap_demo.redhat.pull_secret`. Noninteractive runs
fail closed until one of those existing Vault values is available.

Run the repository-only guardrail review without reading Vault values:

```bash
bash scripts/security-audit.sh
```

For stricter first-use SSH trust in a non-disposable lab, use the fingerprint
verification controls in the [security policy](SECURITY.md#local-lab-trust-controls).

## Recovery and rotation boundaries

Credential recovery restores a verified, existing identity. It does not create
a replacement and claim that existing machines or services will trust it. Pause
the affected scheduled job or automation before recovery, keep the error output
private, and record only redacted evidence in a support bundle.

| Situation | Safe response | Do not do |
| --- | --- | --- |
| Lost or unreadable Vault password file | Restore the matching `env.yml` and `.vaultpass.txt` from the same approved, access-controlled backup. The files must belong to the same Vault. | Do not overwrite the password file, create a new password, or re-enter values over an unreadable Vault. Without the matching password, the existing encrypted values are irrecoverable. |
| Expired or rejected Red Hat token | Replace it interactively with `aap-demo fleet auth configure`, then confirm the retained state with `aap-demo fleet auth status`. For the optional keepalive, rerun `aap-demo credentials keepalive setup` after the new token is saved. | Do not put a token in an environment variable, shell history, cron entry, URL, or command argument. |
| Changed SSH host key | Stop the connection. Verify the new fingerprint through an independent, authenticated source such as the hypervisor console or a documented owner channel. Then use verified SSH trust for the specific host and port. | Do not delete a managed host key merely to make a warning disappear, use `StrictHostKeyChecking=no`, or copy a fingerprint from the untrusted network path. |
| Missing Fleet private identity while Fleet nodes exist | Restore the exact retained `aap_demo.fleet.ssh_private_key` from the encrypted Vault or approved backup. If it cannot be recovered, involve the node owner and use a separately approved reprovisioning or access-recovery plan. | Do not silently generate a replacement shared key. The command intentionally refuses this because existing nodes would no longer trust it. |

`aap-demo maintenance uninstall --apply --reconfigure` is an environment
removal workflow, not a Vault-password recovery method. It must not be used as
a shortcut for an unreadable Vault. Its preview and explicit confirmation are
required because it removes the managed environment before a later rebuild.

### Approved rotation plan

There is no generic unattended credential-rotation command. Rotation changes
external systems and needs the customer or service owner to authorize the
identity, scope, maintenance window, and rollback limits. Use this sequence for
a feature-specific change:

1. Identify every consumer from the relevant addon documentation and AAP
   credential or job-template configuration. Record the old identity owner and
   an explicit rollback point without recording secret values.
2. Create the replacement with least privilege, expiry, and the customer’s
   outbound network policy. Keep both identities valid only for the approved
   overlap window.
3. Enter the replacement through the owning interactive command so it is stored
   in the encrypted Vault. Update the owning AAP credential or external service
   configuration through its approved interface; do not use a survey, Git
   variable, AO variable, event, or command argument for the secret.
4. Perform a bounded readback or health check using the replacement. Verify the
   intended consumer and a denied out-of-scope action where the service supports
   it. Do not launch unrelated jobs merely to test a credential.
5. Revoke the old identity only after the owner accepts the evidence. If the
   replacement fails before revocation, restore the previous consumer reference;
   after revocation, use the external service owner’s recovery process.

Live rotation, external credential updates, and revocation are deliberately
deferred until an authorized owner supplies the target environment and approves
the change. The isolated tests prove that an unreadable Vault and an absent Fleet
identity fail closed; they do not qualify a customer integration.

## Edit history

- `2026-12-07T22:46:35Z` — Requested by: user — Change: add a retained Grafana node and dashboard
  observability view — Synopsis: Documented the Grafana administrator password's encrypted Vault ownership.
<!-- markdownlint-disable-next-line MD013 -->
- `2026-12-10T14:10:28Z` — Requested by: user — Change: make install prompts one-time and reuse their stored values — Synopsis: Documented the encrypted Vault ownership and reuse boundary for scoped safety acknowledgement metadata.
<!-- markdownlint-disable-next-line MD013 -->
- `2026-12-10T14:22:48Z` — Requested by: user — Change: collect prompts at the beginning of installation and retain their values — Synopsis: Documented the encrypted Vault namespace for validated one-time installer choices.
<!-- markdownlint-disable-next-line MD013 -->
- `2026-12-15T19:04:58Z` — Requested by: user — Change: prompt for missing scenario setup details on the fly — Synopsis: Declared the Vault-owned Git and telemetry credential references used by the interactive scenario intake without collecting secret values.
<!-- markdownlint-disable-next-line MD013 -->
- `2026-12-15T19:14:46Z` — Requested by: user — Change: store every prompted value in the encrypted Vault — Synopsis: Declared the scenario-intake namespace for all confirmed interactive values and retained local references only.
- `2026-12-18T04:32:29Z` — Requested by: user — Change: automate approvals with an agnostic,
  idempotent survey — Synopsis: Declared the versioned non-secret scenario-intake metadata stored
  through the encrypted Vault boundary.
- `2026-12-18T04:39:54Z` — Requested by: user — Change: normalize project variables,
  automation, and idempotency — Synopsis: Defined the tested configuration-versus-encrypted-Vault
  storage contract and prohibited generic secret retention paths.
- `2026-12-18T14:51:14Z` — Requested by: user — Change: Proceed with RM-AUTO-01 —
  Synopsis: Declared the short-lived, non-secret, exact-scope roadmap-approval metadata namespace.
- `2026-12-23T19:18:24Z` — Requested by: user — Change: enable Vault-backed RHOKP credential use —
  Synopsis: Declared RHOKP's reuse of existing profile-dependent Red Hat Vault credentials without a new secret key.
- `2026-12-24T17:03:17Z` — Requested by: user — Change: retrieve a missing initial pull secret —
  Synopsis: Documented the hidden-token interactive bootstrap and encrypted, validated pull-secret retrieval behavior.
