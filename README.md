# AAP Demo

> Current local lab topology, as reported by the dashboard. This is a snapshot
> of the configured demo environment, not a default installation guarantee.

```mermaid
flowchart TB
  Host["Fedora host<br/>aap-demo"]

  Vault["Encrypted credential Vault"]
  CRC["CRC / MicroShift<br/>RUNNING"]
  AAP["AAP Controller<br/>running in CRC"]

  subgraph Fleet["Fleet QEMU nodes — RUNNING"]
    N1["Node 1 · SSH 2201"]
    N2["Node 2 · SSH 2202"]
    N3["Node 3 · SSH 2203"]
    N4["Node 4 · SSH 2204"]
  end

  subgraph Services["Configured demo services"]
    AO["Automation Orchestrator"]
    EDA["EDA"]
    MCP["MCP Server"]
    Ollama["Ollama"]
    Lightspeed["Ansible Lightspeed"]
    Demos["Product Demos"]
    PAH["Private Automation Hub"]
  end

  Gitea["Local Gitea / CI"]
  Lightwell["Lightwell CI/CD"]
  Satellite["Satellite scenario / manifest"]

  Host --> Vault
  Host --> CRC
  Host --> Fleet

  CRC --> AAP
  AAP --> EDA
  AAP --> MCP
  Ollama --> AO
  MCP --> AO
  EDA --> AO
  Ollama --> Lightspeed
  AAP --> Lightspeed
  AAP --> Demos
  AAP --> PAH

  Gitea --> Lightwell
  Fleet --> Lightwell
  AO --> Lightwell
  Satellite --> Demos
```

[![PyPI](https://img.shields.io/pypi/v/aap-demo)](https://pypi.org/project/aap-demo/)

Ansible Automation Platform, on your own computer, for demos and trying things out.

This is a local tool. Do not use it for a real production system. The published command is a release
candidate, a prerelease of 2.0.0. A finished 2.0.0 release is not out yet. The
[PyPI page](https://pypi.org/project/aap-demo/) and the badge above show the current version.

## Start

Here is the short path from a new computer to a page you can open.

You will need three things:

- Git and Python 3.9 or newer. The checkout installer supplies the complete
  `aap-demo` command; it retains an already-installed Python planning CLI as
  `aap-demo-v2` instead of replacing the complete installer.
- [OpenShift Local](https://console.redhat.com/openshift/create/local), so you
  have the `crc` command, plus `kubectl`.
- A pull secret from the
  [Red Hat console](https://console.redhat.com/openshift/install/pull-secret).
  The cluster uses it to download Red Hat images.

[Install](docs/guides/install.md) has more on getting the command and updating it.

Save the pull secret in the folder the command checks:

```bash
mkdir -p ~/.config/aap-demo
cp ~/Downloads/pull-secret.txt ~/.config/aap-demo/pull-secret.txt
```

A file named `pull-secret.json` in that same folder also works. To keep it somewhere else, see
[Save your pull secret](docs/guides/first-deploy.md#1-save-your-pull-secret).

Give the machine about 8 processors and 24 GB of memory. The first `create`
builds a virtual machine, so give it a few quiet minutes. Smaller sizes, and
the extra Linux packages, are in [First deploy](docs/guides/first-deploy.md).

Install the command, build the cluster, and install Ansible Automation Platform:

Download your pull secret to `~/Downloads/pull-secret.txt`, then run:

```bash
git clone https://github.com/shaddgallegos/aap-demo-satellite.git
cd aap-demo-satellite
./install.sh
aap-demo create --ansible --sno
aap-demo status
```

`aap-demo` is the complete installer: the profile creates the local cluster,
installs its selected AAP services, and then `status` prints its state and
routes. Use `aap-demo --help` to select a different profile. The optional
Python planning surface remains available as `aap-demo v2 …`; it is not a
second installer. [First deploy](docs/guides/first-deploy.md) walks through
each step.

To try AAP 2.6 instead of the usual 2.7 release:

```bash
aap-demo deploy --channel stable-2.6
```

With no `--channel` flag, `deploy` uses the default channel, `stable-2.7`. See
[Choose a version](docs/guides/choose-a-version.md).

Open the address `status` prints and sign in with the admin password on that
screen.

AAP runs without a subscription, but it needs one before it can add hosts. Nothing
is applied unless you choose to. [Subscription](docs/guides/subscription.md) shows
how to apply one, by signing in to AAP or by giving `aap-demo` a manifest file.

`aap-demo version` prints the version you installed.

Tomorrow, `aap-demo start` turns the cluster on and `aap-demo stop` turns it
off. [Daily use](docs/guides/daily-use.md) covers later days, including a page
that will not load.

## Addons to add additional functionality

```bash
aap-demo enable              # List all addons
aap-demo enable portal       # Installs Automation Portal
aap-demo enable portal-operator # Installs Operator-based Portal (Technology Preview; AMD64 only)
aap-demo enable setup-pah     # Configures Private Automation Hub Credentials
aap-demo enable eda           # Enables AAP Event-Driven Ansible (no sources or activations)
aap-demo enable mcp-server   # MCP server for AI assistants
aap-demo enable ao           # Automation Orchestrator (GA; no aapctl required — see addons/ao/README.md)
aap-demo enable lightspeed   # Ansible Lightspeed assistant, backed by the local Ollama LLM
aap-demo enable apme-eap     # Early Access Program only for APME
aap-demo enable local-cache  # Caches AAP containers locally so you don't re-download after destroy/create

# Ansible Product Demos - Official demo content from ansible/product-demos
aap-demo enable product-demos        # Five domains at once (includes base; Satellite opt-in)
aap-demo enable product-demo-satellite  # Satellite demos (requires a Satellite server)
aap-demo enable product-demo-infrastructure # Imports Infrastructure templates only (opt-in)
PRODUCT_DEMOS_ENABLE_EDA=true aap-demo enable product-demo-eda # Guarded EDA scenario
RHEL_LEAPP_UPGRADE_PREPARE=true aap-demo enable rhel-leapp-upgrade # Prepare Leapp assets only; no host is changed
aap-demo enable pqc-readiness # Prepare read-only PQC readiness assets; no host cryptography is changed
aap-demo enable fleet-reporting # Prepare reporting, dashboard, triage, and simulator assets; no host is changed

# Satellite lab
aap-demo enable satellite-manifest   # Attach eligible subscriptions, create + download a manifest
                                     # via the RHSM API (for satellite-lab/03-content-hammer.sh)
aap-demo fleet satellite-register # Register running Fleet nodes to the Satellite lab
                                     # (content from local Pulp; hosts appear in the Satellite inventory)
aap-demo disable addon_name  # Disables addon
```

### Common commands

```bash
# Complete installer profiles: run `aap-demo --help` first
aap-demo create --ansible    # AAP + Ollama/AO/MCP + Fleet nodes + dashboard
aap-demo create --satellite  # Builds and configures only the local Satellite lab
aap-demo create --ansible --satellite  # AAP demo plus Satellite and Satellite Demo content
aap-demo create --rhis                 # Local RHIS foundation; collects known approvals/credentials first
aap-demo create --lightspeed # Includes --ansible, then enables local-model Lightspeed
aap-demo create --lightwell  # Includes Ansible, Satellite, Lightspeed, and local Gitea prerequisites
aap-demo --gitea             # Start only the retained local Gitea VM outside CRC
aap-demo gpu status          # Check whether an NVIDIA GPU is exposed to MicroShift

# Optional Python planning interface (not a separate installer)
aap-demo v2 scenario list

# Cluster management
aap-demo status              # Show cluster status and routes; secrets stay hidden
aap-demo status --show-secrets # Reveal credentials interactively
aap-demo stop                # Stop the cluster
aap-demo start               # Resume the configured demo and wait for readiness
aap-demo ssh                 # SSH into the cluster node
aap-demo watch               # Monitor deployment progress
aap-demo destroy             # Delete entire cluster

# Maintenance
aap-demo maintenance         # Preview reclaimable VM runtime data
aap-demo maintenance --apply # Remove exited containers, unused images, and old caches/logs
aap-demo maintenance uninstall         # Preview complete environment removal
aap-demo maintenance uninstall --apply # Remove VMs, caches, trust, CLI, and residual state
                                       # (keeps the credential Vault for rebuilds)
aap-demo maintenance uninstall --apply --reconfigure
                                       # Also strip the aap_demo entries from the shared Vault
aap-demo clean               # Remove AAP deployment (keeps cluster)
aap-demo update              # Pull latest code and reinstall
aap-demo help                # Full command reference
```

Every `aap-demo create` profile reconciles the retained local Grafana
observability VM. For the ordered local learning bundle that adds PQC readiness
and the local-only ServiceNow demonstration assets after the Lightwell foundation,
see [Complete local learning and observability lab](docs/guides/complete-local-learning-lab.md).

`aap-demo create --full-demo` is a fail-fast demo bootstrap.
It creates a cluster sized for the included addons, deploys AAP 2.7, configures
Automation Hub (including both Pulp remote sync tasks), enables the offline-token keepalive, enables Ollama,
Event-Driven Ansible, and Automation Orchestrator, then enables Fleet, attaches the AAP subscription, and
reconciles three started and registered RHEL 9 nodes. Product Demos is installed
after licensing succeeds. A final strict `aap-demo wire` runs after all
components are present, then automatic boot recovery is installed and the
dashboard launches. Recovery installation and dashboard startup must both succeed
before full-demo reports success. Fleet image download
and AAP subscription attachment require Red Hat credentials. Full-demo checks
them first and starts the secure `fleet auth` prompts when they are missing or
invalid. Runs with `QUIET=true` remain noninteractive and require credentials to
be configured in advance. If the Automation Hub token is not configured,
setup-pah prompts for that distinct token. Customer Portal and Automation Hub
tokens remain separate in encrypted storage. Reruns reuse existing Fleet nodes
instead of creating duplicates. Use `--no-open` to run the dashboard without
opening a browser.

After a successful AAP deployment or cluster-backed add-on install, aap-demo
automatically starts (or reuses) the local dashboard and opens it when a desktop
browser is available. Use `AAP_DEMO_DASHBOARD_AUTOSTART=false` to opt out, or
run `aap-demo dashboard` later. Full-demo also installs a graphical-login
autostart entry on Linux when recovery is enabled.

The Satellite-only profile can also request three separate, minimal general VMs via
Satellite image provisioning. They are not Fleet nodes. Provide a Satellite
compute image explicitly; on the local KVM resource the domains appear in
Virt-Manager. See [Satellite general VMs](satellite-lab/README.md#general-satellite-provisioned-vms).

### Dashboard

`aap-demo dashboard` starts the localhost dashboard **in the background** and
returns to your terminal after its HTTP listener is ready. It opens your browser
unless you pass `--no-open`. Running the command again reuses the dashboard for
this checkout rather than starting a duplicate.

The Environment Overview shows the host OS, the CRC guest OS when available,
and the AAP subscription selected during automatic licensing. The small
**Restart dashboard** button reloads the dashboard server and reconnects the
page without restarting CRC, AAP or Fleet. Restart is blocked during an active
dashboard add-on operation.

The Guarded EDA Demo asks for an explicit confirmation before it imports its
templates. That confirmation applies only to the current dashboard operation;
it does not create or configure external event sources.

The default address is `http://127.0.0.1:8765`. Start another local dashboard
alongside it with `aap-demo dashboard --port 8766` (or set
`AAP_DEMO_DASHBOARD_PORT`). The default logs go to `~/.aap-demo/dashboard.log`
(or `$AAP_DEMO_DIR/dashboard.log`); another port uses its own
`dashboard-PORT.log`. It also starts automatically after `aap-demo create`,
`start` and `restart` (set `AAP_DEMO_DASHBOARD_AUTOSTART=false` to disable).
On Linux the first run also adds a desktop login entry
(`~/.config/autostart/aap-demo-dashboard.desktop`) so the dashboard opens after
reboot. For foreground debugging, run `python3 dashboard/server.py --no-open`.
Background mode does not install a boot/login service.

### OpenShift web console (single-node OpenShift preset)

MicroShift, the default preset, has no web console. For the full single-node
OpenShift console, create the cluster with the OpenShift preset:

```bash
CRC_PRESET=openshift aap-demo create --full-demo
```

The preset is saved as `CRC_PRESET` in `~/.aap-demo/config`, so later `start`,
`restart` and boot recovery keep using it. `create`, `start`, `restart` and
`create --full-demo` open the console automatically; run `aap-demo console` (add
`--no-open` to only print the URL) at any time. Set
`AAP_DEMO_CONSOLE_AUTOOPEN=false` to disable the automatic open. Routes use
`*.apps-crc.testing` on this preset instead of nip.io. It needs more RAM than
MicroShift (see ADR-020).

To pick the tier automatically from host hardware, use
`scripts/aap-demo-tier-select.sh`. It inspects vCPUs, RAM and root disk space,
then deploys SNO (`CRC_PRESET=openshift`, >= 8 vCPUs / 16 GB RAM / 100 GB disk)
or MicroShift (>= 2 vCPUs / 2 GB RAM / 10 GB disk). When both are supported it
shows an interactive menu; otherwise it falls back to MicroShift or exits with
the missing prerequisites. Use `--tier sno|microshift` to skip the menu,
`--yes` for non-interactive runs, and `--dry-run` to preview.

`aap-demo create` also prompts for the tier directly when the preset is not
already pinned: it prints whether the hardware supports SNO or only MicroShift
and asks for a y/n confirmation. For hands-free runs, pass `--sno` or
`--microshift` to choose the tier and skip the prompt (`--sno` fails fast with
the unmet requirements when the host is too small):

```bash
aap-demo create --ansible --satellite --sno        # hands-free SNO plus Satellite Demo
aap-demo create --lightwell --sno                  # Lightwell, Satellite, Lightspeed, Gitea, and local Grafana on SNO
aap-demo create --ansible --satellite --microshift # hands-free MicroShift plus Satellite Demo
```

### Automatic boot recovery

On Linux with CRC/libvirt, `aap-demo create --full-demo` automatically installs
a system service that resumes the latest CRC disks, settings, credentials and
demo configuration in place at boot. It starts AAP, enabled addons/Fleet and the
dashboard HTTP server before login; the browser opens at graphical login.
There is no manual checkpoint step before reboot and no automatic rollback to an
older backup. If recovery validation cannot complete, the finished demo remains
available and the dashboard's Project notifications records the retry command:
`aap-demo service install`.

```bash
aap-demo service install             # Retain only the latest completed state
aap-demo service install --force-stop --stop-timeout 120  # Linux: opt in to crash-consistent CRC fallback
aap-demo service retention 3         # Optionally keep three states instead
aap-demo restart                     # Save and restart the latest persistent demo
```

This uses full cold backups of CRC/Fleet disks, configuration and required
keys/credentials. It briefly stops the demo for each backup and requires host
disk space. While enabled, `start`, `restart` and `stop` route through systemd.
Starting uses the live persistent state and brings the demo fully online; it does
not overwrite newer state with a checkpoint. Install it separately with
`aap-demo service install` for an existing demo. Windows currently has only
login-time checkpoint recovery, not pre-login full-demo parity.
See [shutdown backups and boot recovery](docs/state-service.md)
for retention, security, recovery and disabling instructions.

## Guides

| I want to… | Read this |
| --- | --- |
| Install or update the command | [Install](docs/guides/install.md) |
| Put a cluster and AAP on this computer | [First deploy](docs/guides/first-deploy.md) |
| Choose AAP 2.6 or 2.7 | [Choose a version](docs/guides/choose-a-version.md) |
| Apply a subscription to AAP | [Subscription](docs/guides/subscription.md) |
| Start, stop, and check on it later | [Daily use](docs/guides/daily-use.md) |
| Add demo machines or other extras | [Add-ons](docs/guides/addons.md) |
| Add local observability | [Local Grafana observability](docs/grafana.md) |
| Keep using a feature the new command does not have yet | [The older command](docs/guides/older-command.md) |

## Look something up

| | |
| --- | --- |
| Every command | [Commands](docs/reference/commands.md) |
| Memory, disk, and where files are saved | [Settings](docs/reference/settings.md) |
| Exit statuses, deferred work, and product command boundaries | [Glossary: exit status and workflow outcomes](docs/glossary.md#exit-status-and-workflow-outcomes) |
| A copy-paste first run | [Example: first cluster](docs/examples/first-cluster.md) |

## About this project

- [What aap-demo is](docs/concepts/what-aap-demo-is.md)
- [How the new command and the older one fit together](docs/concepts/two-ways-to-run.md)
- [Notes for the move onto the main download](docs/v2-to-main.md)
- [Full README](docs/FULL-README.md) — complete documentation, architecture, and troubleshooting
- [Changelog](docs/CHANGELOG.md) — successful changes since the original 1.0.48 baseline
- [Remaining roadmap](docs/ROADMAP.md) — deferred work, unblock conditions, and required evidence
- [Design decisions](docs/adr/README.md)
- [Contributing](CONTRIBUTING.md)

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-07T18:35:34Z` — Requested by: user — Change: make `aap-demo create --satellite` create and configure only Red Hat Satellite — Synopsis: Distinguished the focused Satellite-only command from the explicit AAP-plus-Satellite demo profile.
- `2026-12-07T22:21:04Z` — Requested by: user — Change: add a Red Hat PQC proof of concept
  operated through Ansible, AO, Satellite, and Lightspeed — Synopsis: Added the friendly
  command entry point for the read-only PQC readiness asset pack.
- `2026-12-07T22:46:35Z` — Requested by: user — Change: add a retained Grafana node and dashboard
  observability view — Synopsis: Added the friendly observability entry point.
- `2026-12-07T23:26:35Z` — Requested by: user — Change: prevent boot recovery from blocking a
  completed full-demo — Synopsis: Documented the visible deferred-recovery boundary and retry path.
- `2026-12-08T15:31:57Z` — Requested by: user — Change: add Dashboard guidance for Grafana, PQC,
  Gitea, Lightwell, and ServiceNow and provide one install command — Synopsis: Linked the friendly
  quick start to the ordered complete local learning-lab guide.
- `2026-12-08T17:39:26Z` — Requested by: user — Change: add Red Hat and project exit codes to the glossary and install readmes — Synopsis: Linked the quick start to the exit-status and deferred-work reference.
- `2026-12-09T16:00:17Z` — Requested by: user — Change: make Grafana a standard part of every
  create scenario — Synopsis: Clarified that each create profile reconciles the retained local
  observability VM before continuing.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
- `2026-12-17T19:38:27Z` — Requested by: user — Change: allow multiple dashboards and open the ESD dashboard when complete — Synopsis: Documented the friendly command for a parallel local dashboard and its independent log.
- `2026-12-17T21:29:41Z` — Requested by: user — Change: collect ESD approvals and credentials before create —
  Synopsis: Documented the local ESD create profile and its upfront Vault-backed intake.
- `2026-12-18T15:19:10Z` — Requested by: user — Change: replace ESD with RHIS —
  Synopsis: Updated the quick-start display label to Red Hat Infrastructure Standard.
- `2026-12-23T19:18:24Z` — Requested by: user — Change: improve CLI install switches and examples —
  Synopsis: Distinguished current v2 installer commands from compatibility-only profile switches in the quick reference.
