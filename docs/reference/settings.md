---
type: Reference
title: Settings
description: Default cluster size, the AAP channel, and the folders aap-demo uses.
tags: [config, paths, channel]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# Settings

Change a setting for one run with a flag, or save it:

```bash
aap-demo config set deploy.channel stable-2.6
aap-demo config list
aap-demo config path
```

The file is `~/.config/aap-demo/config.yaml`.

## Cluster size

Defaults when you `create`:

| | Default | Minimum | Flag | Environment variable | Saved key |
| --- | --- | --- | --- | --- | --- |
| Processors | 8 | 2 | `--cpus` | `CRC_CPUS` | `crc.cpus` |
| Memory | 24576 MB (24 GB) | 8192 MB | `--memory` | `CRC_MEMORY` | `crc.memory_mb` |
| Disk | 120 GB | 60 GB | `--disk` | `CRC_DISK` | `crc.disk_gb` |
| Space for volumes | 100 GB | 10 GB | `--pv-size` | `CRC_PV_SIZE` | `crc.pv_size_gb` |

A later source overrides an earlier one:

1. The default in this table
2. The saved key in `~/.config/aap-demo/config.yaml`
3. The environment variable
4. The flag

A value below the minimum stops the command before it changes anything. The error names the flag, the
environment variable, and the saved key. Correct the one that holds the bad value. The saved key and the
environment variable are checked before flags are read, so a flag does not get past a bad value from either.

`create` asks for processors and memory when it is about to make a new virtual machine in a terminal. Press
Enter to keep the value shown. Your answers are saved as `crc.cpus` and `crc.memory_mb`. It does not ask when
`--cpus`, `--memory`, `CRC_CPUS` or `CRC_MEMORY` is set, with `--quiet`, with structured output, or without a
terminal. `AAP_DEMO_INTERACTIVE=1` makes it ask without a terminal.

`create` and `deploy` both print the size they resolved. `create` stops before starting the virtual machine if
the size is more than the computer has. Linux swap counts toward memory. It also warns if the computer has fewer
than 4 processors or 10 GB of memory. Set the size before the virtual machine exists. Changing it later
means `destroy` and `create` again, so `deploy` on an existing machine does not resize it.

```bash
aap-demo create --cpus 6 --memory 16384 --disk 80 --pv-size 60
```

## Environment override reference

These are the non-secret environment overrides defined by the current CLI
configuration schema. They are one-run inputs: `aap-demo config set` is the
supported way to retain a setting. The legacy `NAMESPACE` and `ADDONS` names
remain available for compatibility; prefer their names in the first column
when one is provided.

| Environment variable | Setting key | Default | Purpose |
| --- | --- | --- | --- |
| `AAP_DEMO_NAMESPACE` (`NAMESPACE`) | `core.namespace` | `aap-operator` | Target AAP namespace |
| `INFRA` | `core.infra` | `crc` | Infrastructure backend |
| `AAP_DEMO_OUTPUT` | `core.output` | `rich` | Terminal output format (`rich`, `basic`, `json`, or `yaml`) |
| `QUIET` | `core.quiet` | `false` | Suppress normal terminal output |
| `ADDONS` (legacy) | `addons.enabled` | empty | Comma-separated add-ons replayed at create time |
| `CRC_PRESET` | `crc.preset` | `microshift` | OpenShift Local preset |
| `CRC_CPUS` | `crc.cpus` | `8` | Virtual-machine vCPU count |
| `CRC_MEMORY` | `crc.memory_mb` | `24576` | Virtual-machine memory in MiB |
| `CRC_DISK` | `crc.disk_gb` | `120` | Virtual-machine disk size in GiB |
| `CRC_PV_SIZE` | `crc.pv_size_gb` | `100` | Persistent-volume pool in GiB |
| `CRC_VERSION` | `crc.version` | auto | Requested CRC/MicroShift version floor |
| `BASE_DOMAIN` | `deploy.base_domain` | `apps.127.0.0.1.nip.io` | Route wildcard domain |
| `CR` | `deploy.cr` | `minimal` | Bundled AAP custom-resource template |
| `PUBLIC_URL` | `deploy.public_url` | derived | External gateway URL |
| `AAP_DEMO_PULL_SECRET` | `deploy.pull_secret_path` | discovered | Pull-secret file path |
| `AAP_DEMO_MANIFEST` | `deploy.manifest_path` | discovered | Subscription-manifest file path |
| `AAP_DEMO_AUTO_LICENSE` | `deploy.auto_license` | `false` | Apply a discovered subscription manifest without prompting |
| `AAP_DEMO_TRUST_CA` | `trust.install_ca` | `true` | Import the local ingress CA into the host trust store |
| `AAP_DEMO_AUTO_SCALE_AAP_CPU` | `~/.aap-demo/config` (Bash compatibility command) | `true` | Once per AAP deployment, restart CRC with only the vCPUs needed to place AAP pods blocked by scheduler CPU exhaustion; always reserves two host CPUs |
| `AAP_DEMO_CRC_STOP_TIMEOUT` | `~/.aap-demo/config` (Bash compatibility command) | `180` | Seconds to allow a graceful CRC stop during an automatic CPU resize; then a local libvirt CRC VM is force-stopped and verified before the resize continues |
| `SATELLITE_MAINTENANCE_PACKAGE_RETRY_ATTEMPTS` | Bash compatibility command environment override | `2` | Bounded supported Satellite maintenance attempts after a package transaction or check fails; valid values are 1–3. It never bypasses package checks. |
| `SATELLITE_MAINTENANCE_PACKAGE_RETRY_SECONDS` | Bash compatibility command environment override | `60` | Seconds to wait after RHSM and DNF metadata refresh before the next supported Satellite maintenance attempt; valid values are 0–999. |

Addon-specific overrides, such as `AO_OPERATOR_TIMEOUT`, belong to the
add-on's README because they do not apply to every deployment. Runtime state,
temporary paths, and credentials are intentionally not settings: do not save
them in a config file. The [credential Vault guide](../credential-vault.md)
explains where secret values belong.

`AAP_DEMO_GRAFANA_DIR` is an advanced one-run state-location override for the
retained local Grafana VM. It is deliberately not a saved setting. The normal
path is `${XDG_DATA_HOME:-~/.local/share}/aap-demo/grafana`; a zero uninstall
refuses to clear an overridden path.

`AAP_DEMO_FEATURE_CONSENT` is a temporary, comma-separated list of reviewed
guarded, experimental, or preview feature IDs for an unattended run. It is
never saved merely because it was supplied in an environment. Before quiet
full-demo automation begins, one prompt reviews every outstanding requested
scope, such as `lightspeed` and `satellite-manifest`; accepting it adds those
exact scopes to the current workflow variable. An interactive acceptance is
also retained as exact entries in `aap_demo.safety.feature_consents` in the
encrypted Vault for later retries, including a standalone `enable` retry. See
[Safety gates](../safety-gates.md); a broad value such as `true` or `all` is
rejected.

## Saved setting reference

The schema is the single source of truth for these retained settings. Every
entry below is explicitly classified as non-secret and is stored in
`~/.config/aap-demo/config.yaml`; an environment override is only for one run.
Credentials, tokens, private keys, and passwords are never settings—enter them
through their owning command so they are written to the encrypted
`~/.ansible/conf/env.yml` Vault instead.

| Setting key | Default | Definition |
| --- | --- | --- |
| `core.namespace` | `aap-operator` | Kubernetes namespace for AAP. |
| `core.infra` | `crc` | Supported infrastructure backend. |
| `core.output` | `rich` | Terminal output format. |
| `core.quiet` | `false` | Suppress normal terminal output. |
| `crc.preset` | `microshift` | OpenShift Local deployment preset. |
| `crc.cpus` | `8` | vCPUs allocated to the local VM. |
| `crc.memory_mb` | `24576` | Local VM memory in MiB. |
| `crc.disk_gb` | `120` | Local VM disk in GiB. |
| `crc.pv_size_gb` | `100` | Persistent-volume pool size in GiB. |
| `crc.version` | auto | Requested local-cluster version floor. |
| `deploy.channel` | `stable-2.7` | AAP Operator subscription channel. |
| `deploy.base_domain` | `apps.127.0.0.1.nip.io` | Wildcard route domain. |
| `deploy.cr` | `minimal` | Bundled AAP custom-resource template. |
| `deploy.public_url` | derived | Advertised external gateway URL. |
| `deploy.pull_secret_path` | discovered | Location of a pull-secret file; not its contents. |
| `deploy.manifest_path` | discovered | Location of a subscription manifest; not its contents. |
| `deploy.auto_license` | `false` | Apply a discovered subscription manifest without a prompt. |
| `trust.install_ca` | `true` | Import the local ingress CA into host trust. |
| `addons.enabled` | empty | Add-ons replayed at local-cluster creation. |
| `addons.options` | empty | Non-secret options owned by an enabled add-on. |
| `playbooks.repo_url` | project default | Day-2 playbook catalog Git URL. |
| `playbooks.ref` | `main` | Catalog Git branch or tag. |
| `playbooks.repo_path` | empty | Optional local authoring checkout. |
| `playbooks.ee_image` | project default | Execution Environment image name. |
| `playbooks.ee_tag` | `2.0` | Execution Environment image tag. |
| `playbooks.container_engine` | `auto` | Container runtime for playbook execution. |
| `playbooks.overlay_paths` | empty | Additional local playbook-manifest directories. |
| `playbooks.vars` | empty | Non-secret declared playbook answers, by playbook name. |
| `gui.host` | `127.0.0.1` | Fixed unauthenticated dashboard bind address. |
| `gui.port` | `8720` | Local dashboard listener port. |
| `gui.open_browser` | `true` | Open the local browser when the GUI starts. |
| `gui.allow_reveal` | `false` | Enable the guarded local credential-reveal endpoint. |
| `secrets.backend` | `auto` | Credential-storage backend selection, never credentials. |

## One-time Bash installer choices

For the Bash compatibility installer, the first interactive full-profile run
collects its selected feature acknowledgements and required credentials before
quiet workflow phases start. The resource and model-storage choices below are
also retained in the encrypted shared Vault at `~/.ansible/conf/env.yml`, so a
retry does not pause in a later phase. An explicit environment value is still a
one-run override; it does not replace the retained choice.

| Prompted choice | Temporary override | Encrypted Vault entry |
| --- | --- | --- |
| CRC vCPUs | `CRC_CPUS` | `aap_demo.install.crc_cpus` |
| CRC memory in MiB | `CRC_MEMORY` | `aap_demo.install.crc_memory_mb` |
| CRC disk in GiB | `CRC_DISK` | `aap_demo.install.crc_disk` |
| CRC PV pool in GiB | `CRC_PV_SIZE` | `aap_demo.install.crc_pv_size` |
| Temporary swap decision and size | `AAP_ENABLE_TEMP_SWAP`, `AAP_SWAP_SIZE_GB` | `aap_demo.install.temp_swap_enabled`, `aap_demo.install.temp_swap_size_gb` |
| Ollama PVC size (whole GiB or TiB, such as `20Gi`) | `OLLAMA_STORAGE_SIZE` | `aap_demo.install.ollama_storage_size` |

The choices are validated again when they are used. Ollama accepts a bare whole
number as GiB, or a whole `Gi`/`Ti` value; decimal, milli, and exponent
Kubernetes quantities are rejected because they are easy to mistake for usable
model capacity. Do not edit or decrypt the
Vault to change them; rerun the owning interactive command with the intended
one-run override, which validates and replaces only the matching retained
entry. Credentials and secrets use their dedicated Vault keys and must never
be supplied in command arguments or a blueprint.

## AAP version

| | |
| --- | --- |
| Default channel | `stable-2.7` |
| Flag | `--channel` on `deploy` |
| Saved key | `deploy.channel` |

See [Choose a version](../guides/choose-a-version.md).

## Where files go

| What | Where |
| --- | --- |
| Settings | `~/.config/aap-demo/config.yaml` |
| Pull secret | `~/.config/aap-demo/pull-secret.txt`, or the same name in `~/.local/state/aap-demo/` or `~/.aap-demo/`. `pull-secret.json` and a bare `pull-secret` are also accepted |
| Subscription manifest | Newest `manifest*.zip` in `~/.config/aap-demo/`, then `~/.local/state/aap-demo/`, then `~/.aap-demo/` |
| Kubeconfig | `~/.local/state/aap-demo/kubeconfig.microshift` |
| Cluster certificate | `~/.local/state/aap-demo/certs/` |
| Cache | `~/.cache/aap-demo` |

`deploy` applies a subscription manifest only if you agree. `--auto-license`, `AAP_DEMO_AUTO_LICENSE=true`, or
`aap-demo config set auto-license true` applies it without asking. See [Subscription](../guides/subscription.md).

Cluster commands stop if the kubeconfig points at a remote API server, which `oc login` can cause. Set
`AAP_DEMO_ALLOW_REMOTE_KUBECONFIG=true` to target that server on purpose.

`AAP_DEMO_DIR` puts settings, state, and cache under one folder you choose. That is for CI and for unusual
layouts, not for a normal install.

The older bash command uses `~/.aap-demo` instead. The new command does not look there.

## Credentials and sensitive values

aap-demo stores its credentials, tokens, private keys, and generated passwords in the
encrypted Ansible Vault at `~/.ansible/conf/env.yml`, under the `aap_demo` namespace.
The Vault password file is `~/.ansible/conf/.vaultpass.txt`; both files are owner-only.
Do not put these values in command arguments, configuration files, logs, or the repository.
Environment variables are accepted only as temporary, one-run overrides and are not saved
outside the Vault. Interactive Red Hat CDN credentials are saved directly to the Vault;
aap-demo does not create a plaintext credential file for them.

Automatic environment reports are redacted. To generate a report for support,
use `aap-demo system-info --redact --output /tmp/aap-support.md`; do not retain
or share an unredacted report.

For a reviewed local evidence directory, use `aap-demo support-bundle preview`
then `aap-demo support-bundle create --output DIRECTORY`. The bundle is
owner-only, redacted, offline-scanned, and never uploaded automatically. It
does not include the Vault, kubeconfig, keys, raw logs, or must-gather output.

Common retained keys include `aap_demo.redhat.cdn_username`,
`aap_demo.redhat.cdn_password`, `aap_demo.satellite.admin_password`,
`aap_demo.satellite.root_password`, and
`aap_demo.satellite.provisioning_root_password`. Their names are safe to
document; their values must remain encrypted.

`ah_offline_token` is a separate Automation Hub token. `setup-pah` reads it to
configure the local Certified and Validated Content remotes, then waits for
their Pulp sync tasks. It is not interchangeable with the Customer Portal/CDN
credentials or `aap_demo.redhat.offline_token`.

## Fleet SSH identity and host keys

The Bash Fleet shared SSH private key is stored under `aap_demo.fleet.ssh_private_key`
in the encrypted `~/.ansible/conf/env.yml` credential Vault. If an older
`~/.aap-demo/fleet/ssh_key` exists, aap-demo imports it, reads it back from the
Vault, and verifies that the public identity matches before removing that
plaintext private-key copy. An unreadable Vault, a mismatched key, or existing
Fleet nodes without a recoverable identity stop the operation; aap-demo does
not silently replace the key.

Host-side SSH commands create a mode-600 temporary key file only for the
connection and remove it on completion, failure, or interruption. Protected
copies remain inside managed guest accounts because they are required for
cross-guest SSH. Server host keys use trust on first use: Fleet node connections
record keys in `~/.aap-demo/fleet/known_hosts`, cross-guest aliases use
`~/.ssh/aap-demo-lab-known_hosts`, and other Bash lab SSH commands use the
standard `~/.ssh/known_hosts`. Later connections fail if a key changes. After
independently verifying an intentional VM rebuild or host-key rotation, remove
only that host's obsolete entry from the applicable file before reconnecting.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-07T16:47:16Z` — Requested by: user — Change: make the project fully automatic and idempotent — Synopsis: Documented the bounded CRC stop timeout and verified local recovery used during automatic CPU scaling.
- `2026-12-04T18:01:08Z` — Requested by: user — Change: make automatic Satellite manifest setup continue through the full install — Synopsis: Documented the scoped pre-quiet acknowledgement and exact consent forwarding for automatic Satellite manifest preparation.
- `2026-12-04T19:25:24Z` — Requested by: user — Change: collect full-demo consent once at the prompt stage and automate approved actions — Synopsis: Documented the one-time consolidated review and exact consent injection before quiet automation.
- `2026-12-07T16:30:32Z` — Requested by: user — Change: automatically recover a CPU-blocked AAP deployment — Synopsis: Documented the bounded, default-on Bash compatibility recovery and its opt-out.
- `2026-12-07T22:05:20Z` — Requested by: user — Change: retry a failed Satellite upgrade and use the vendor false-positive guidance — Synopsis: Documented bounded, cache-refresh Satellite maintenance retries and the deliberate refusal to bypass package dependency checks automatically.
- `2026-12-07T22:46:35Z` — Requested by: user — Change: add a retained Grafana node and dashboard
  observability view — Synopsis: Documented the non-persistent Grafana state-path override and zero-reset guard.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
- `2026-12-10T14:10:28Z` — Requested by: user — Change: make install prompts one-time and reuse their stored values — Synopsis: Clarified that approved exact feature scopes are retained in the encrypted Vault and restored for idempotent retries.
- `2026-12-10T14:22:48Z` — Requested by: user — Change: collect prompts at the beginning of installation and retain their values — Synopsis: Documented the encrypted one-time installer choice keys and their temporary overrides.
- `2026-12-18T04:39:54Z` — Requested by: user — Change: normalize project variables,
  automation, and idempotency — Synopsis: Added the complete machine-checked non-secret setting
  catalog and the encrypted-Vault boundary for credentials.
