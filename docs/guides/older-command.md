---
type: Guide
title: Complete installer command
description: How to install and use the complete aap-demo local-lab command.
tags: [bash, install]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
sources:
  - id: v2-to-main
    resource: https://github.com/RedHatOfficial/aap-demo/blob/main/docs/v2-to-main.md
    title: v2 to main
    author: human:aknochow
    last_modified: 2026-10-28T00:00:00Z
---

# Complete installer command

The checkout's complete installer owns the public `aap-demo` command. It
covers profile installation, day-to-day cluster care, add-ons, dashboards, and
the self-service portal without requiring a second command name. Its optional
Python planning interface is reached with `aap-demo v2 …`.

## Install it from a checkout

```bash
git clone https://github.com/RedHatOfficial/aap-demo.git
cd aap-demo
./install.sh
```

`./install.sh` links `~/.local/bin/aap-demo` to `aap-demo.sh`.

On a first interactive `create`, the command can prompt for a Red Hat Customer
Portal offline token, retrieve a fresh OpenShift pull secret through Red Hat,
and store both only in the encrypted Vault. This is the simplest path after a
clean install or `maintenance uninstall --apply --zero`; the prompt hides the
token and does not put it in shell history.

If you already downloaded a pull secret, the command also imports it from:

```bash
mkdir -p ~/.aap-demo
cp ~/Downloads/pull-secret.txt ~/.aap-demo/pull-secret.txt
```

Its kubeconfig is `~/.aap-demo/kubeconfig.microshift`. Unlike the new command, that file is not copied into
`~/.kube/config`. Updating this command is `git pull` and `./install.sh` again.

Noninteractive workflows cannot prompt for a token. Configure the encrypted
Vault interactively first, then use an existing pull secret or offline token;
do not put either secret in an environment variable, command line, or Git.

## Optional Python planning interface

If `aap-demo` was previously installed by pip or pipx, `./install.sh` moves
that Python entry point to `~/.local/bin/aap-demo-v2` before linking the
complete installer as `aap-demo`. It does not uninstall the Python package.

```bash
aap-demo v2 scenario list
aap-demo v2 scenario plan --scenario poc --product aap,satellite --openshift sno
```

These are planning commands only. Use the profile commands below to install a
local environment.

If you would rather call the script directly, `./aap-demo.sh` in a checkout is the same program.

## Complete demo profiles

The Bash command has composable create profiles. State the capability you want;
required components are included automatically:

```bash
aap-demo create --ansible              # AAP, product demos, Ollama, EDA, AO, Fleet
aap-demo create --satellite --sno      # --ansible plus the Satellite lab and demo
aap-demo create --lightspeed           # --ansible plus local-model Lightspeed
aap-demo create --lightwell --sno        # Lightwell on Single-node OpenShift; Satellite, Lightspeed, Gitea, Grafana
aap-demo create --lightwell --microshift # Same Lightwell profile on the smaller MicroShift cluster
aap-demo --gitea                       # Start only the retained Gitea VM outside CRC
```

`--full-demo` remains a compatibility alias for `--ansible`; it is not needed
alongside the newer profile flags.

### Complete local learning and observability bundle

To build the Lightwell foundation and then prepare Grafana, PQC readiness, and
the local-only ServiceNow demonstration assets in order, run:

```bash
aap-demo create --lightwell --sno \
  && aap-demo enable grafana \
  && aap-demo enable pqc-readiness \
  && SERVICENOW_AI_DEMO_PREPARE=true aap-demo enable servicenow-ai-remediation
```

The chain stops at the first failing command. It prepares no ServiceNow account,
ticket, activation, model call, or host change, and Grafana has no automatic
telemetry data source. See [Complete local learning and observability
lab](complete-local-learning-lab.md) for Dashboard locations, prerequisites, and
the separate approval boundaries.

On a Linux MicroShift host with an isolated NVIDIA device, inspect availability
with `aap-demo gpu status`. `aap-demo gpu enable --apply` changes PCI passthrough
and restarts CRC, so use it only after approving that host change.

For an independent Fedora 45 Git server with host NFS storage, use
`aap-demo --gittea` (also `--gitea` or `enable gitea`), or the dashboard's
**Local Gitea VM** install button. It does not need CRC running. See the
[Gitea guide](../../addons/gitea/README.md) for credentials, safe stop, storage
retention, and AAP CA requirements.

## Find examples in the terminal

```bash
aap-demo --help
```

The **Examples** section groups commands by task: a first deployment, an
all-in-one demo, optional addons, Fleet machines, Satellite integration, daily
use, diagnostics, and rebuilding. Each example explains what the command does.
Choose the group you need rather than pasting the whole section into a terminal.
Destructive examples have a warning before them.

If you have not renamed the bash command, use `aap-demo --help`. From a checkout,
`./aap-demo.sh --help` shows the same examples.

## Fleet on the older command

`aap-demo enable fleet` builds virtual machines with QEMU by default. The optional Python interface's Fleet is different:
those machines are pods inside the cluster. Pass `--backend kube-native` on the bash command only when you
mean the new kind.

## Dashboard demo menus

Start the local dashboard with `aap-demo dashboard`. From the implementation
checkout, `bash ./aap-demo.sh dashboard` uses that checkout's dashboard.

- **Overview** shows cluster, workload, and capacity summaries.
- **Demos** has separate Lightwell CI/CD, Satellite, and Product Demos submenus.
  Configure/remove buttons use the existing addon workflow; removal asks for
  confirmation. **Check integrations (read-only)** uses the existing inspection
  command and does not launch jobs, execute MCP tools, or call the model.
  **Enable guarded EDA demo** additionally asks you to confirm that external
  event-source prerequisites are ready. The confirmation applies only to that
  operation and does not create an event source or rulebook activation.
- **Add-ons** retains category-filtered feature management.
- **Services and Fleet** contains route links, Fleet terminals/power controls,
  and namespace health.

Demo buttons open AAP's native jobs/templates or AO's workflows/approvals.
Review inventory, credentials, inputs, and production approval there. Merely
opening a demo does not run it. The
[Lightwell guide](../../addons/lightwell/README.md) lists its prepared-service
requirements and the effects of deliberately running its PR simulation.

## Pause for travel without deleting data

Finish or record active installation and maintenance jobs before shutting down.
Stop only project-owned resources; do not power off a shared host or use
uninstall, clean, destroy, or forced VM termination for a travel pause.

For each running Fleet node, open `aap-demo fleet ssh <index>` and run:

```bash
sudo systemctl poweroff
```

Wait until every Fleet QEMU process has exited. The current Fleet stop helper
can terminate a running QEMU process; it does not guarantee a graceful guest
shutdown. Only after the guests have stopped, stop CRC:

```bash
aap-demo stop
```

Satellite is a separate VM and is not stopped by that command. For the managed
Linux libvirt lab, request and verify its graceful shutdown separately:

```bash
virsh -c qemu:///system shutdown satellite
virsh -c qemu:///system domstate satellite
```

Wait for `shut off`; a successful shutdown request alone is not confirmation.
Keep the host and its NFS exports available until Satellite is fully off.
Suspend any installed project watchdog before shutdown so it cannot attempt
recovery during the pause. Do not stop unrelated host services.

After travel, start the preserved Satellite VM, then resume the demo:

```bash
virsh -c qemu:///system start satellite
aap-demo start
aap-demo status
aap-demo diagnose
aap-demo check-integrations
```

From the implementation checkout, use `bash ./aap-demo.sh` instead of
`aap-demo`. Starting reconciles enabled integrations; it is not read-only.
Recheck Satellite health, both NFS mounts, Fleet access, and current integration
results before continuing an interrupted setup. Do not rerun full-demo merely
to resume stopped VMs: it can run Satellite maintenance.

## Uninstall the local environment

Preview the removal list before making changes:

```bash
aap-demo maintenance uninstall
```

To proceed, run the following command and type `UNINSTALL` when prompted:

```bash
aap-demo maintenance uninstall --apply
```

**This deletes the local deployment and its managed VM data.** It also stops
and removes the managed Satellite lab VM, disables its autostart, and deletes
its OS disk, even if an earlier uninstall already removed CRC and local settings.
A VM named `satellite` must match the lab provisioner's disk and network
interfaces before it can be removed. Failed VM cleanup stops the uninstall
rather than claiming success.

External Satellite servers, additional attached disks, host-side NFS/Pulp
content and backups, ISO files, and shared libvirt networks are preserved.
The encrypted credential Vault is kept for rebuilds unless you also request
`--reconfigure`, which removes only its `aap_demo` entries.
The source checkout and shared OS tools are not removed.

If the earlier uninstall removed the command's symlink, run the equivalent
`./aap-demo.sh maintenance uninstall --apply` from your checkout.

## Restart and check a full OpenShift lab

```bash
aap-demo start
aap-demo status
aap-demo diagnose
```

`start` resumes preserved Fleet nodes and reconciles enabled addon connections.
`diagnose` checks pod readiness, not just whether pods are running. When CPU
autoscalers exist, it also reports an unavailable metrics API or unknown CPU
samples; it does not enable cluster monitoring.
Full OpenShift owns its DNS Corefile and node container-signature policy through
operators; the MicroShift-specific direct-file workarounds are not applied there.
Addon wiring supplies route host aliases for AO where needed. A missing
MicroShift rewrite alone is therefore not a DNS failure on full OpenShift.
Test actual in-pod resolution and API connectivity when investigating an
integration problem.

Run `aap-demo check-integrations` for a repeatable inspection. It logs in to
AO for a short-lived access token and reads AO, AAP, and named Private
Automation Hub remotes/repository versions; it does not rewire services or
launch jobs. Certified Content and optional Validated Content are reported
separately, so a Validated entitlement gap does not mislabel a completed
Certified Content sync. It reports disabled addons, failed checks, and checks
that were not performed. AO's recorded validation and historical Satellite
sync and Fleet ping results are not proof that the connections work now. The
command does not execute MCP tools, query the LLM, or verify current Fleet
registrations. A failed check exits nonzero.

### Recovering a full-demo or Satellite build

The Bash full-demo and Satellite builder write a private progress file under
`~/.aap-demo/workflow-journals/` (or `$AAP_DEMO_DIR/workflow-journals/`).
Each attempt has its own file, and the command prints its path. It records
fixed phase names, timestamps, and outcomes, not arguments, command output,
credentials, or detailed errors. Files are retained until you remove them.
Full-demo credential setup occurs before journaling.

A `running` result is paired with a process identity in new journals. The
dashboard marks it **interrupted** only when that recorded process is no
longer present; it never stops or resumes a process from the journal. New
full-demo journals also retain a fixed list of safe phase names so progress
does not appear to end at the current phase. For a failed or interrupted phase, inspect the command output and current
cluster, VM, Satellite, and backup state before deciding whether to rerun.
The journal never resumes or skips a phase automatically; a normal rerun uses
the existing state checks, and some external operations can still have effects.

### Automatic Product Demos CPU recovery

When a retained optional workload leaves too little schedulable CPU for the
Product Demos execution job, a Satellite or Lightwell profile automatically
uses this scoped recovery. To opt out for one run:

```bash
AAP_DEMO_AUTO_SCALE_APD_CPU=false aap-demo create --lightwell --sno
```

The default checks the actual shortfall, reserves two CPUs for the host, stops
and restarts CRC with only the required additional vCPUs, then verifies Product
Demos capacity before continuing. It never deletes the cluster or scales down
workloads. To retain the opt-out for this older command, add
`AAP_DEMO_AUTO_SCALE_APD_CPU=false` to `~/.aap-demo/config`; an environment value
for one run takes precedence. If the host cannot preserve two CPUs, or capacity
is still insufficient after restart, Product Demos is recorded as **deferred**
and the rest of the requested profile continues. A local Project notification
and a warning in the dashboard Logs page name the deferral. Re-run
`aap-demo enable product-demos` after capacity is available; other Product
Demos errors still stop the workflow.

### Automatic AAP deployment CPU recovery

`AAP_DEMO_AUTO_SCALE_AAP_CPU=true` is enabled by default for the older Bash
command. During AAP deployment, if the Kubernetes scheduler reports Pending
AAP pods blocked specifically by CPU requests, the watcher makes one bounded
recovery attempt: it calculates the shortfall, reserves two host CPUs, restarts
CRC with only the additional vCPUs needed, and resumes the same deployment
monitor. It does not delete or scale down workloads.

The restart is bounded by `AAP_DEMO_CRC_STOP_TIMEOUT` (180 seconds by default).
If CRC reports a failed graceful stop but its local libvirt VM is still running,
the recovery force-stops that **local CRC VM only**, verifies it is off, and then
continues the resize. If it cannot verify that state, it leaves the CPU setting
unchanged and reports the evidence rather than waiting indefinitely.

Set `AAP_DEMO_AUTO_SCALE_AAP_CPU=false` for one run, or save the same safe
value in `~/.aap-demo/config`, to disable that automatic restart. If the host
cannot safely provide the required CPU, the command fails promptly with the
scheduler evidence instead of waiting for the 60-minute deployment timeout.
The dashboard and local Project notifications retain the failure or any later
optional-work deferral.

### Automatic Satellite Demo staging recovery

After Satellite itself is ready, the optional Satellite Demo content needs its
managed AAP project to finish staging. A full-demo profile performs the
idempotent core wiring first, then automatically enables Satellite Demo
content. This is also part of `aap-demo create --lightwell`: Lightwell selects
Satellite, and Satellite Demo is reconciled after Lightwell provisioning so
the AAP controller project is no longer racing initial setup. The profile
retries that temporary controller/SCM handoff. The Satellite add-on treats a
missing managed overlay project as a normal first-run condition, creates it,
and reuses an in-flight owned SCM sync after an interrupted attempt. Each
add-on staging invocation makes up to 12 attempts by default before returning
its recoverable result to the full-demo wrapper. If it still cannot
stage, the workflow records **Satellite Demo** as **deferred**, puts a clear
notice in the local Project notifications and dashboard Logs page, and
continues with the independent phases. Satellite installation remains
successful; no Satellite credentials are changed while staging is unavailable.

The defaults wait 10 seconds between full-demo attempts and 10 seconds
between the add-on's staging attempts. For a constrained troubleshooting run,
you can adjust the bounded values without changing the normal automatic path:

```bash
AAP_DEMO_SATELLITE_DEMO_RETRY_ATTEMPTS=3 \
AAP_DEMO_SATELLITE_DEMO_RETRY_SECONDS=10 \
APD_SATELLITE_STAGE_ATTEMPTS=12 \
APD_SATELLITE_STAGE_RETRY_SECONDS=10 \
aap-demo create --lightwell --sno
```

After AAP is ready, retry only the deferred optional content with
`aap-demo enable product-demo-satellite`. A Satellite Demo job that fails for
a reason other than temporary project staging remains a normal failure and
does not get mislabeled as a successful installation.

### Automatic Lightwell provisioning recovery

Lightwell is optional content in the complete local demo. Once its dedicated
Fleet application host and retained service configuration exist, the full-demo
profile retries Lightwell provisioning once after a 15-second wait. If both
attempts fail, Lightwell is recorded as **deferred**, a local Project
notification explains the targeted retry, and the independent system-info,
boot-recovery, and dashboard phases continue. AAP, AO, Fleet, and Satellite
remain available; this does not mark Lightwell as installed.

For a slower local host, the bounded retry behavior can be adjusted for one
run:

```bash
AAP_DEMO_LIGHTWELL_RETRY_ATTEMPTS=2 \
AAP_DEMO_LIGHTWELL_RETRY_SECONDS=15 \
aap-demo create --lightwell --sno
```

Review the terminal output for the failed provisioning boundary, then retry
only the feature with `aap-demo enable lightwell --prepare`.

### Deferred-work recovery in the dashboard

When a tracked workflow defers Product Demos, Satellite Demo, or Lightwell, the
dashboard **Overview** presents a **Deferred work** panel. Each entry names the
affected phase, gives a safe remediation summary, appears in **Logs** as a
warning, and offers one targeted retry button. The dashboard does not retry
automatically. Lightwell preparation keeps its separate confirmation because it
can create or configure the owned local learning-lab resources.

Workflow journals record only the phase, severity, and bounded diagnostic
category for those outcomes. They never copy command arguments, terminal
output, tokens, passwords, pull secrets, keys, or environment-specific details
into the dashboard. When a targeted retry succeeds, its recovery marker removes
that item from **Deferred work** and records the recovery in **Logs**; the
original deferred phase remains in the local journal as the historical record.

## What we are not doing

We are not turning the older command off, and we are not listing features as deprecated. When a feature
moves, its own page will say the new way to run it.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-30T00:09:09Z` — Requested by: user — Change: verify all integrations and correct capacity recovery —
  Synopsis: Documented the remote-specific PAH inspection and optional Validated Content boundary.
- `2026-12-07T16:47:16Z` — Requested by: user — Change: make the project fully automatic and idempotent — Synopsis: Explained bounded and verified recovery when CRC cannot stop its local VM gracefully for an automatic CPU resize.
- `2026-12-04T17:36:33Z` — Requested by: user — Change: automatically increase or free OpenShift Local CPU capacity for Product Demos — Synopsis: Documented the explicit, non-destructive CRC CPU recovery opt-in for retained workload capacity shortfalls.
- `2026-12-04T17:40:10Z` — Requested by: user — Change: let the install continue at lower capacity and notify the dashboard — Synopsis: Documented the CPU-only Product Demos deferral, local notification, and dashboard Logs warning.
- `2026-12-04T17:43:57Z` — Requested by: user — Change: add AAP_DEMO_AUTO_SCALE_APD_CPU=true by default — Synopsis: Made automatic, bounded CRC CPU recovery the default and documented the explicit opt-out.
- `2026-12-04T22:39:16Z` — Requested by: user — Change: prevent temporary Satellite Demo staging from stopping the full install — Synopsis: Documented bounded automatic staging retries, visible deferral, and the targeted retry command.
- `2026-12-05T02:22:06Z` — Requested by: user — Change: let the full install continue after Lightwell provisioning fails — Synopsis: Documented bounded Lightwell retry, visible deferral, and the targeted retry command.
- `2026-12-07T15:18:04Z` — Requested by: user — Change: improve deferred-work wiring and integration — Synopsis: Documented dashboard retry controls and safe structured diagnostics for optional deferred phases.
- `2026-12-07T15:33:51Z` — Requested by: user — Change: proceed with the remaining wiring improvements — Synopsis: Documented reconciliation of a successful targeted retry with the retained deferred-work audit trail.
- `2026-12-07T16:30:32Z` — Requested by: user — Change: automatically fix a CPU-blocked installation — Synopsis: Documented bounded AAP rollout CPU recovery, duplicate lifecycle protection, and the explicit opt-out.
- `2026-12-07T18:48:44Z` — Requested by: user — Change: enable Satellite automatically with `--lightwell` — Synopsis: Documented post-wiring automatic Satellite Demo reconciliation for the Lightwell profile.
- `2026-12-08T15:31:57Z` — Requested by: user — Change: add Dashboard guidance for Grafana, PQC,
  Gitea, Lightwell, and ServiceNow and provide one install command — Synopsis: Documented the ordered
  local learning and observability bundle and its explicit safety boundaries.
- `2026-12-08T17:56:25Z` — Requested by: user — Change: make Satellite Demo staging more idempotent — Synopsis: Documented first-run overlay-project creation, active-sync reuse, and the longer bounded transient staging recovery.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
- `2026-12-24T17:03:17Z` — Requested by: user — Change: retrieve a missing initial pull secret —
  Synopsis: Documented the interactive offline-token bootstrap and encrypted pull-secret retrieval path.
