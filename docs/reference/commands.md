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
| `create` | Build the local MicroShift cluster. |
| `create --satellite` | Build and configure only the managed local Red Hat Satellite lab. It does not create or change CRC, AAP, Fleet, Product Demos, or Lightwell. It prompts once for the scoped Satellite-manifest consent when needed, then creates or reuses the manifest and Satellite VM. |
| `create --ansible --satellite` | Build the complete AAP demo plus the Satellite lab and Satellite Demo content. |
| `create --lightwell --sno` | Build the reviewed Lightwell learning foundation on Single-node OpenShift. It includes the AAP demo, Satellite, local-model Lightspeed, retained Gitea, and a retained local Grafana VM. Grafana has no data source until its owner adds an approved one. The command still requires the documented local credentials, feature acknowledgements, KVM/libvirt host, and SNO capacity. |
| `deploy` | Install AAP. Default channel is `stable-2.7`. See [Choose a version](../guides/choose-a-version.md) and [Subscription](../guides/subscription.md). |
| `status` | Show the web address, the admin password, and whether things are up. |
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

## Accepted, then refused

These names exist so old habits are not a mystery, and they stop with "not implemented" rather than doing the old work:

`addon`, `playbooks`, `gui`, `completion`

`enable` and `disable` accept `fleet` and the product demo addons (`product-demos`,
`product-demo-satellite`, and a single domain such as `product-demo-linux`). Any other name stops
with the list of implemented addons. `enable` with no name prints that list.

Use the older command for portal, Automation Orchestrator, and the image cache.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-07T18:35:34Z` — Requested by: user — Change: make `aap-demo create --satellite` create and configure only Red Hat Satellite — Synopsis: Documented the focused Satellite-only command and the explicit full-demo alternative.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
