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

The complete checkout installer owns the public `aap-demo` command. Its
profile commands are the supported route for local installation. The optional
Python planning interface runs as `aap-demo v2 …`; it is not a competing
installer. See the [complete installer command](../guides/older-command.md)
for profile prerequisites and recovery guidance.

## You will use these

| Command | What it does |
| --- | --- |
| `create [--preset microshift] [--cpus N --memory MB --disk GB --pv-size GB] [--pull-secret PATH]` | Build the local MicroShift cluster. Every create profile records the invoking user's exact scoped approval in the encrypted Vault and checks its known prerequisites before its first state-changing phase. Run `aap-demo create --help` for the complete, implemented flag list. |
| `deploy [--cr TOPOLOGY] [--channel CHANNEL] [--pull-secret PATH]` | Install AAP. Default channel is `stable-2.7`; `--cr` selects one implemented bundled topology. See [Choose a version](../guides/choose-a-version.md) and [Subscription](../guides/subscription.md). |
| `enable fleet` / `enable product-demos` | Install a v2 supported practice-node or Ansible Product Demos capability. `aap-demo enable` lists the exact v2 capabilities available in the installed release. |
| `status` | Show the web address, the admin password, and whether things are up. `status --json` also returns a validated, redacted `operation` summary when a local dashboard operation record exists; it is `null` when no safe record is available. |
| `dashboard [--port PORT] [--no-open]` | Start or reuse the bundled localhost dashboard. With a recorded scenario, the default is its stable workspace port: Demo `8765`, PoC `8766`, Consulting `8767`, AAS `8768`, RHIS `8769`, or Education `8770`. A different `--port` runs alongside it with an independent health endpoint and local log. `--no-open` leaves browser launch to the operator. |
| `scenario list` / `scenario describe --scenario NAME` | List the supported non-live profiles or show one profile's purpose, differentiator, safe command sequence, and boundary. Use `describe` before selecting a profile; neither command changes state or contacts a target. |
| `scenario plan --scenario NAME` / `scenario record --scenario NAME --yes` / `scenario test` | Render a profile, record reviewed non-secret intent, or validate the recorded profile. `record` is local-only and requires `--yes`; none of these commands provisions a target. |
| `scenario fixture --scenario NAME\|all [--record --yes]` | Render deterministic synthetic, non-secret decisions for test or demo validation. `--record --yes` writes one fixture to local scenario state so the normal dashboard/CLI validation path can be exercised. Ordinary output gives the next safe command; JSON/YAML preserve complete data for a test script. Fixtures never authorize or contact a target. |
| `scenario configure` | Run a non-secret, numbered approval survey for one scenario. Single-select questions accept a number or stable name; multi-select questions accept comma-separated numbers or names. It encrypts the intake in the shared Vault and leaves only references in local state, so an identical rerun is safe and idempotent. |
| `scenario approve --roadmap-id RM-AUTO-01` | Collect one explicit numbered approval for an allow-listed scenario and `local` or `simulated` boundary. Only an affirmative decision is retained, for 24 hours, as non-secret encrypted-Vault metadata; it cannot approve a live or external action. |
| `scenario approval-status --roadmap-id RM-AUTO-01 --scenario NAME --boundary local` | Read one matching approval through the encrypted-Vault helper and emit only redacted scope, expiry, and current/expired evidence. It fails closed when the record is missing, malformed, expired, or for another scenario/boundary. |
| `contract list` / `contract describe --kind NAME` | List or explain the local decision contracts for scenario isolation, cross-product RBAC, PoC/Education labs, AAS operations, RHIS artifact evidence, RHOKP intake, and Education workflows. They expose only bounded non-secret fields and do not save or approve anything. |
| `contract fixture --kind NAME` / `contract validate --kind NAME --file PLAN.yml` | Render deterministic local planning input or validate one local YAML/JSON planning file. Validation rejects unknown fields, credential-like values, endpoints, invalid digests, and any external action; it does not write a Vault entry, pull an image, contact a target, or run an installer. |
| `dependencies check TARGET` / `dependencies install TARGET` | Inspect or explicitly install the supported local package prerequisites for `dashboard`, `status`, `preflight`, lifecycle commands, or `addon:NAME`. It uses only named host packages; CRC, `oc`, and external service clients remain vendor-installed and are never downloaded automatically. |
| `readiness [--json]` | Summarize local cluster state and configured add-ons with next commands. It reports its UTC observation time, local-only scope, and checks deliberately omitted. It never runs jobs or checks external credentials; **Configured** means saved local configuration, not a verified end-to-end scenario. |
| `check-integrations [--json]` | Inspect saved validation records, selected authenticated APIs, and named Private Automation Hub remotes/repository versions—without executing jobs or tools. Certified Content and optional Validated Content are reported separately, so an entitlement gap cannot mislabel a completed Certified Content sync as failed. JSON output separates passed, failed, disabled, and not-tested evidence; it does not prove end-to-end health. |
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

## Install examples and complete profiles

Start with the shortest supported v2 path for a local AAP environment:

```console
aap-demo create --preset microshift
aap-demo deploy --cr controller --channel stable-2.7
aap-demo enable fleet
aap-demo enable product-demos
aap-demo status
aap-demo dashboard --no-open
```

The following commands create or change the local environment. Review each
subcommand's `--help` before adding capacity, pull-secret, manifest, or
auto-license options:

```console
aap-demo create --cpus 8 --memory 24576 --disk 120 --pv-size 80
aap-demo deploy --pull-secret ~/.config/aap-demo/pull-secret.txt
aap-demo deploy --manifest ~/Downloads/manifest.zip --auto-license
```

`scenario` is intentionally different: it is a non-live planning and test
surface, not an installer. It is useful for designing or demonstrating a
scenario before a later approved adapter exists:

```console
aap-demo scenario describe --scenario rhis
aap-demo scenario plan --scenario poc --product aap,satellite --openshift sno
aap-demo scenario fixture --scenario rhis --record --yes
aap-demo scenario test
aap-demo dashboard --no-open
```

Satellite, RHIS, and Lightwell are complete-installer profiles. Review the
public command's help and use the exact profile you want:

```console
aap-demo --help
aap-demo create --satellite
aap-demo create --ansible --satellite --sno
aap-demo create --rhis
aap-demo create --lightwell --sno
```

`RM-CLI-INSTALL-01` tracks a future generated Python profile catalog and
command parity. Until it is delivered, `aap-demo` remains the truthful route
for those profiles.

## Python planning interface

Use `aap-demo v2 --help` to see the optional Python interface. It deliberately
does not expose every installer profile until each one has passed its parity
contract. Use `aap-demo --help` for installation, add-ons, and operational
commands.

`enable` and `disable` accept `fleet` and the product demo addons (`product-demos`,
`product-demo-satellite`, and a single domain such as `product-demo-linux`). Any other name stops
with the list of implemented addons. `enable` with no name prints that list.

## Hidden local roadmap-executor control

This advanced source-checkout control is intentionally absent from ordinary
`aap-demo help` output:

```bash
aap-demo aap-roadmap-executor --items=1
aap-demo aap-roadmap-executor --items=all --continue_on_failure=true \
  --stop_for_approval=false --changelog_item="local roadmap batch authorized"
aap-demo aap-roadmap-executor --items=all --poc --lightwell --aap --ao --satellite
```

The earlier `--aap-roadmap-executor item=1` form remains supported. The hidden
admin subcommand accepts `--items=NUMBER|all`,
`--continue_on_failure=true|false`,
`--stop_for_approval=true|false`, and an optional non-secret
`--changelog_item=TEXT`. The optional `--development_fixture=SCENARIO` saves
one deterministic, synthetic local scenario fixture for the executor's
development/test path; `all` is not allowed because it would overwrite the
single local scenario state ambiguously. The default is
`--stop_for_approval=true`.

For a human-friendly development request, use one scenario shortcut (`--demo`,
`--poc`, `--consulting`, `--aas`, `--rhis`, or `--education`) instead of
typing `--development_fixture=SCENARIO`. Add any supported component shortcut:
`--aap`, `--ao`, `--eda`, `--satellite`, `--lightwell`, `--fleet-reporting`,
or `--pqc-readiness`. Components are saved as synthetic fixture-plan input;
they do not install, enable, pull, configure, or contact anything. Automation
may instead supply a comma-separated
`--development_components=aap,ao,satellite` value.
The command records the local user, UTC date, `changelog_item`, requested
batch, and a request ID in the Unreleased authorization-record section of
`CHANGELOG.md`, a local state file, and a Git note on the current commit.

`--stop_for_approval=false` records a **Total Admin Override (TAO)** request
for the current local user and issues a visible warning. It requests that the
roadmap workflow not stop for additional approval prompts. It does not silently
bypass an enforced technical control or authority the local process cannot
safely represent, including an external connection, container/image intake,
privileged or destructive action, missing dependency, provenance exception, or
retry/recovery decision. The command does not execute roadmap work itself; use
the reviewed executor workflow to assess items sequentially and validate each
change.

Git notes are not transmitted by a normal branch push. If a note is part of a
pull-request or branch handoff, publish it deliberately after reviewing it:

```bash
git notes --ref=refs/notes/aap-demo-roadmap-executor show HEAD
git push origin refs/notes/aap-demo-roadmap-executor
```

## Add-on capability modes

The versioned capability registry is the source of truth for the Python v2 CLI,
dashboard, and `aap-demo capabilities` output. `v2-native` runs a native Python
implementation, `v2-legacy` uses a bundled supported installer, and
`legacy-only` remains available through the complete `aap-demo` command rather
than the optional `aap-demo v2` planning interface.
The mode says how the add-on is exposed; it is not operational health evidence.

Operational evidence is explicitly categorized as **configured**, **reachable**,
**authenticated**, **operation-verified**, **simulated**, **deferred**, or
**failed**. A configured item is never presented as a verified integration.
`status --json` and the dashboard report only evidence they hold locally;
`check-integrations --json` is the read-only authenticated-evidence path.

Use the older command for portal, Automation Orchestrator, and the image cache.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-30T00:09:09Z` — Requested by: user — Change: verify all integrations and correct capacity recovery —
  Synopsis: Documented remote-specific PAH evidence and the explicit optional-entitlement state.
- `2026-12-23T17:48:25Z` — Requested by: user — Change: proceed with all RBAC recommendations — Synopsis: Documented the cross-product RBAC decision contract and its local-only validation boundary.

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
- `2026-12-18T04:32:29Z` — Requested by: user — Change: automate approvals with an agnostic,
  idempotent survey — Synopsis: Documented the non-secret numbered scenario-intake survey and
  its encrypted, reference-only rerun behavior.
- `2026-12-18T05:04:46Z` — Requested by: user — Change: improve help and differentiate
  scenarios — Synopsis: Documented profile listing, per-profile description, and the safe
  plan/record/test sequence.
- `2026-12-18T14:51:14Z` — Requested by: user — Change: Proceed with RM-AUTO-01 —
  Synopsis: Documented the bounded local approval command and its expiry and no-external-action
  boundary.
- `2026-12-18T15:01:19Z` — Requested by: user — Change: proceed and do all —
  Synopsis: Documented the redacted approval-status command used by a future executor adapter.
- `2026-12-18T15:19:10Z` — Requested by: user — Change: replace ESD with RHIS —
  Synopsis: Replaced the public scenario and command label with Red Hat Infrastructure Standard.
- `2026-12-18T19:07:52Z` — Requested by: user — Change: collect RHIS catalog approval during create —
  Synopsis: Documented the create-time, Vault-backed local approval handoff and its redacted,
  no-external-action dashboard boundary.
- `2026-12-20T18:10:06Z` — Requested by: user — Change: add hidden roadmap-executor control —
  Synopsis: Documented the hidden local request syntax, accountable records, Git-note sharing,
  and the approval boundaries it cannot bypass.
- `2026-12-20T18:15:30Z` — Requested by: user — Change: add TAO executor syntax and warning —
  Synopsis: Documented the hidden admin subcommand, long-option syntax, safe default, and visible
  TAO warning with retained technical-control boundaries.
- `2026-12-20T19:07:29Z` — Requested by: user — Change: add synthetic scenario fixtures —
  Synopsis: Documented deterministic fixture rendering and optional local recording for demo and
  test validation, human next-step guidance, and executor fixture handoff without target authorization.
- `2026-12-20T19:35:57Z` — Requested by: user — Change: make executor fixture selection easier
  to use — Synopsis: Documented scenario and component shortcuts for local synthetic fixture plans
  without installation behavior.
- `2026-12-20T19:47:23Z` — Requested by: user — Change: make the dashboard command work from
  the v2 CLI — Synopsis: Documented the local dashboard launcher, port choice, and browser opt-out.
- `2026-12-20T20:04:33Z` — Requested by: user — Change: give each scenario its own dashboard
  port — Synopsis: Documented stable workspace port selection and explicit-port override behavior.
- `2026-12-22T18:12:51Z` — Requested by: user — Change: make blocked decision inputs actionable
  without an external action — Synopsis: Documented the planning-only decision-contract commands and their
  strict non-secret, no-save, no-target boundary.
- `2026-12-23T19:18:24Z` — Requested by: user — Change: improve CLI install switches and examples —
  Synopsis: Added exact v2 install and scenario examples, separated compatibility profiles, and documented the v2 profile-catalog roadmap.
