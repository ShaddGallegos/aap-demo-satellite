---
type: Reference
title: Commands
description: What each aap-demo command does in the 2.0.0 release candidate.
tags: [cli, reference]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# Commands

These are the commands in the new `aap-demo` (the 2.0.0 release candidate). Jobs that are not listed as working here
still run with [the older command](../guides/older-command.md).

## You will use these

| Command | What it does |
| --- | --- |
| `create` | Build the local MicroShift cluster. Every create profile records the invoking user's exact scoped approval in the encrypted Vault and checks its known prerequisites before its first state-changing phase. |
| `create --satellite` | Build and configure only the managed local Red Hat Satellite lab. It does not create or change CRC, AAP, Fleet, Product Demos, or Lightwell. It prompts once for the scoped Satellite-manifest consent when needed, then creates or reuses the manifest and Satellite VM. |
| `create --ansible --satellite` | Build the complete AAP demo plus the Satellite lab and Satellite Demo content. |
| `create --esd` / `create --rhis` | Build the local Enterprise Software Delivery foundation (AAP, local Gitea, Satellite, and dashboard). Before any workflow phase, it collects the scoped ESD consent plus known Red Hat, Fleet, Automation Hub, and registry prerequisites through the encrypted Vault. It does not request, retain, or use remote-RHIS target credentials. Uppercase `scenario --RHIS` remains the non-live ESD dashboard shortcut. |
| `create --lightwell --sno` | Build the reviewed Lightwell learning foundation on Single-node OpenShift. It includes the AAP demo, Satellite, local-model Lightspeed, retained Gitea, and a retained local Grafana VM. Grafana has no data source until its owner adds an approved one. The command still requires the documented local credentials, feature acknowledgements, KVM/libvirt host, and SNO capacity. |
| `deploy` | Install AAP. Default channel is `stable-2.7`. See [Choose a version](../guides/choose-a-version.md) and [Subscription](../guides/subscription.md). |
| `status` | Show the web address, the admin password, and whether things are up. `status --json` also returns a validated, redacted `operation` summary when a local dashboard operation record exists; it is `null` when no safe record is available. |
| `dashboard [--port PORT] [--no-open]` | Start or reuse a localhost dashboard. The default port is `8765`; a different port runs alongside it with an independent health endpoint and local log. |
| `scenario --RHIS [--port PORT]` | Record the simulated-only Enterprise Software Delivery scenario, then open its dashboard on the selected localhost port. It does not connect to RHIS or make infrastructure, credential, or Git changes. |
| `dependencies check TARGET` / `dependencies install TARGET` | Inspect or explicitly install the supported local package prerequisites for `dashboard`, `status`, `preflight`, lifecycle commands, or `addon:NAME`. It uses only named host packages; CRC, `oc`, and external service clients remain vendor-installed and are never downloaded automatically. |
| `readiness [--json]` | Summarize local cluster state and configured add-ons with next commands. It reports its UTC observation time, local-only scope, and checks deliberately omitted. It never runs jobs or checks external credentials; **Configured** means saved local configuration, not a verified end-to-end scenario. |
| `check-integrations [--json]` | Inspect saved validation records, selected authenticated APIs, and the most recent Pulp task when Private Automation Hub is enabled—without executing jobs or tools. JSON output separates passed, failed, disabled, and not-tested evidence; it does not prove end-to-end health. |
| `start` / `stop` | Turn the cluster on or off. |
| `idle true` / `idle false` | Pause or wake AAP. No word after `idle` prints the current state. |
| `watch` | Follow an install or a wake-up until it settles. |
| `ssh` | Open a shell on the cluster machine. |
| `oc …` | Run `oc` against this cluster. Everything after `oc` is passed through. |
| `kubeconfig` | Refresh the login file and the `aap-demo` context in `~/.kube/config`. |
| `diagnose` | Print a health report: CRC on the host (the `crc` binary, its daemon, the VM's SSH forward), then the cluster. |
| `steward scan` | Run approved read-only health checks, store redacted local evidence, and write an ignored `FIX_TRACKING.md`. It does not use AI, MCP, repair, scheduling, or vendor APIs. |
| `support-bundle preview` / `support-bundle create --output DIR` | Preview or create owner-only, offline-scanned redacted diagnostic evidence. It excludes credentials and never uploads. |
| `cloud requirements PROVIDER` | Print the private-network, identity, node, and approval requirements for AWS, Azure, GCP, or VMware. It is local-only. |
| `cloud profile init PROVIDER FILE` / `cloud profile validate FILE` | Create or validate a non-secret planning profile. These commands never authenticate to a provider or create resources. |
| `cloud plan FILE` | Confirm that a profile is complete for a future review. It has no apply mode and does not incur provider cost. |
| `cloud preflight FILE [--aws-profile NAME\|--gcloud-configuration NAME]` | Run explicit read-only AWS, GCP, Azure, or VMware identity and infrastructure checks. VMware requires externally supplied `govc` access, verified TLS, and a pinned vCenter certificate fingerprint. It never creates or changes provider resources. |
| `patch-lab list` / `patch-lab plan PLATFORM` | List or explain the optional Windows, Oracle Linux, Ubuntu, and SUSE patch labs. These commands are local-only and never provision a WSUS server, VM, vendor repository, inventory, credential, or target. |
| `patch-lab profile init PLATFORM FILE` / `patch-lab profile validate FILE` | Create or validate a mode-0600 reference-only patch plan. Profiles reject plaintext secret-like fields and require Vault references. See [Platform Patch Labs](../platform-patch-labs.md). |
| `patch-lab prepare FILE --apply` | After the profile explicitly enables Satellite, reconcile only its owned custom product/repository catalog through Hammer. It does not synchronize content, publish a Content View, create WSUS/APT infrastructure, or provision a host. |
| `reports generate` / `reports send` | Generate a styled weekly HTML/text report, or additionally capture it as a local `.eml` message. Neither sends network email. |
| `repair` | Fix the usual breakage after the laptop sleeps. |
| `must-gather` | Collect logs into a folder. An optional path picks the folder. |
| `clean` | Remove AAP and keep the cluster. |
| `redeploy` | `clean`, then `deploy`. |
| `redeploy-all` | Delete the cluster, create it again, and install AAP. |
| `destroy` | Delete the cluster. `--reset` also clears saved settings. |
| `update` | Upgrade the pipx install of the command. |
| `version [--json]` | Print installed version/build metadata. Both forms exclude checkout remote URLs; `--json` emits schema version 1 without local checkout paths. |
| `enable fleet` | Add the practice machines. `--no-import` skips registering them in AAP. |
| `disable fleet` | Turn those machines off. Leaves their AAP registration. |
| `enable product-demos` | Install the Ansible product demos into AAP. Needs `bash`, `curl`, and `jq`. |
| `disable product-demos` | Drop that addon from settings. The templates stay in AAP. |
| `fleet list` | Show the practice machines. |
| `fleet add --os ubi9` | Add one machine. `--name` picks the name. `ubi10` is the other choice. |
| `fleet remove NAME` | Remove that one machine. |
| `fleet destroy` | Remove the machines and the AAP records this add-on created. |
| `config …` | Read and write settings. See [Settings](settings.md). |
| `redhat-status` | Show public Red Hat service incidents. `rh-status` is the short name. |

## Features not yet in this command

`addon`, `playbooks`, `gui`, and `completion` are deliberately absent from the
new command until they have supported behavior. Use
`aap-demo-v1 --help` or [the older command](../guides/older-command.md) when it
provides the feature you need.

`enable` and `disable` accept `fleet` and the product demo addons (`product-demos`,
`product-demo-satellite`, and a single domain such as `product-demo-linux`). Any other name stops
with the list of implemented addons. `enable` with no name prints that list.

## Add-on capability modes

The versioned capability registry is the source of truth for the v2 CLI,
dashboard, and `aap-demo capabilities` output. `v2-native` runs a native Python
implementation, `v2-legacy` uses a bundled supported installer, and
`legacy-only` is available through `aap-demo-v1`, not through the v2 command.
The mode says how the add-on is exposed; it is not operational health evidence.

Operational evidence is explicitly categorized as **configured**, **reachable**,
**authenticated**, **operation-verified**, **simulated**, **deferred**, or
**failed**. A configured item is never presented as a verified integration.
`status --json` and the dashboard report only evidence they hold locally;
`check-integrations --json` is the read-only authenticated-evidence path.

Use the older command for portal, Automation Orchestrator, and the image cache.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-07T18:35:34Z` — Requested by: user — Change: make `aap-demo create --satellite` create and configure only Red Hat Satellite — Synopsis: Documented the focused Satellite-only command and the explicit full-demo alternative.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
- `2026-12-17T18:53:40Z` — Requested by: user — Change: approve the operation-state contract and proceed — Synopsis: Documented the read-only, validated operation summary returned by JSON status.
- `2026-12-17T19:07:30Z` — Requested by: user — Change: resolve or install service dependencies — Synopsis: Documented the explicit dependency inspection and host-package installation command and its vendor-client boundary.
- `2026-12-17T19:38:27Z` — Requested by: user — Change: allow multiple dashboards and open the ESD dashboard when complete — Synopsis: Documented the parallel dashboard port option and the matching simulated ESD launch form.
- `2026-12-17T21:29:41Z` — Requested by: user — Change: collect ESD approvals and credentials before create —
  Synopsis: Documented the local ESD create aliases, upfront Vault-backed intake, and simulated-dashboard boundary.
- `2026-12-17T21:34:09Z` — Requested by: user — Change: use the same approval action for all scenarios —
  Synopsis: Documented the shared per-profile create consent and prerequisite boundary.
- `2026-12-17T22:29:54Z` — Requested by: user — Change: run the next five roadmap components —
  Synopsis: Documented unavailable v2 commands, the supported older-command path, and the shared
  add-on capability modes.
