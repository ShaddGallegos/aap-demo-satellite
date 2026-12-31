# Changelog

This changelog records the successful changes made after the original
`aap-demo 1.0.48` checkout at commit `39564b5` on 2026-10-16.

It is intentionally implementation-oriented so another engineer or AI can use it
as a patch specification. It describes the final working behavior, affected
surfaces, implementation sequence, and validation evidence. Failed intermediate
attempts are omitted unless they explain a requirement of the final fix.

## Unreleased - cumulative changes since `39564b5`

### Lightwell workflow ownership reconciliation

Lightwell now retrieves the detailed Automation Orchestrator record for a
same-named CI/CD workflow when the list API omits ownership labels. A rerun
therefore recognizes the exact workflow it previously created and reconciles it
without duplicating it. It still refuses to adopt, overwrite, activate, or
delete a workflow unless the detailed record carries both the
`lightwell-managed=true` marker and the pinned upstream reference. Focused
Lightwell workflow tests and Python compilation passed. On the local lab, the
verified legacy project workflow was migrated to those markers, published as
version 2 with a manual trigger, and reported no validation issues; no workflow
run or production deployment was launched.

Shared-lab SSH reconciliation now runs its Satellite guest script directly as
the already-authenticated `root` user instead of starting `sudo`. Fleet and CRC
guests retain their required `sudo` paths. This prevents Satellite identity
policy lookup from stalling the parent Lightwell/full-demo workflow after SSH
has connected. Focused lab-SSH, Fleet-stack, and full-demo simulations passed;
the prior stalled local create was stopped without teardown, and corrected
Lightwell preparation then completed successfully.

### Dashboard role-focus controls

The dashboard's Operator, Learner, and Observe controls now explain their
purpose on hover and keyboard focus, announce the selected focus, update the
role-specific next steps, and open the most relevant section available to the
current scenario. Scenario guidance is retained as context instead of masking
the selected role. The controls only change browser-local presentation and
navigation; they do not grant access, change a role, collect telemetry, run an
operation, or contact a service. Focused route and server tests passed.

### One complete public installer command

The checkout installer now makes the full, profile-capable Bash workflow the
public `aap-demo` command. If a prior pip or pipx Python entry point occupies
that name, installation preserves it as `aap-demo-v2`; the complete launcher
can use it through `aap-demo v2 …`. This removes the need for users to choose
between `aap-demo` and `aap-demo-v1` for installation. It does not remove the
Python package, alter a cluster, migrate state, or run a profile during
installation. Uninstalling the checkout launcher also preserves
`aap-demo-v2`.

### Kubernetes-compatible status inventory

Status and JSON inventory now discover whether the OpenShift Route API is
served before looking up the `oauth-openshift` route. On a healthy
Kubernetes-compatible cluster without that optional OpenShift API, OpenShift
credentials are simply omitted and the remaining inventory continues. When
the Route API is present, an actual OAuth-route discovery failure still fails
closed and is reported. The change is read-only; it does not add a Route API,
OAuth endpoint, credentials, or cluster resources.

### Scenario guide set

The documentation now has task-oriented guides for Demo, PoC, Consulting, AAS,
RHIS, and Education. Each explains its purpose, non-live planning commands,
local installation path, operations/reporting intent, and secret/customer-data
boundary. Generated customer or service reports remain planned work; the guides
do not imply a remote integration, acceptance result, or customer deployment.

### Ollama PVC reconciliation recovery

Ollama now accepts only whole GiB or TiB model-storage values, preventing valid
but unsafe Kubernetes quantities such as `1e3` from being mistaken for usable
model capacity. A retained legacy value is safely reset to the documented 10Gi
default when it was not explicitly supplied for the current run. On rerun, a
bound `ollama-data` PVC is retained while the surrounding workload resources are
reconciled, avoiding a false PVC-shrink failure when provisioner capacity is
larger than its request. Focused tests cover ambiguous-size rejection and the
retained-claim path. This does not resize, delete, or otherwise change existing
Ollama storage.

### Accurate integration evidence and retained CRC capacity

The read-only integration report now verifies the named Certified and Validated
Content remotes and their linked repository versions instead of treating the
newest unrelated Pulp task as the status of all Private Automation Hub content.
A successful Certified Content sync remains a pass when the optional Validated
Content entitlement is unavailable; the latter is an explicit not-tested
follow-up, never a hidden success. AAP diagnosis also ignores an immutable,
historical controller-migration failure only after the AAP custom resource has
already reconciled successfully.

CRC resume and automatic CPU-recovery paths now pass the configured CPU and
memory values explicitly to CRC at startup, so the retained libvirt VM matches
the reviewed allocation rather than silently retaining an older hardware
profile. Focused integration, core-command, full-demo, and diagnostic tests
cover these paths. They do not qualify Satellite/Fleet when those add-ons are
disabled, validate a Validated Content entitlement, or replace a capacity plan
for a separate VM topology.

### Emergency public-Galaxy collection intake hardening

Automatic public Ansible Galaxy collection downloads are now fail-closed. The
legacy preflight verifies a reviewed local `kubernetes.core` baseline instead
of installing a missing collection, and APME refuses to create or refresh its
local environment by downloading collections. A new no-network verifier checks
the versioned, content-hashed local collection lock. APME no longer seeds the
public Galaxy endpoint. A companion no-network inventory tool reports local
collection metadata, source, date, and content digests to support evidence
collection. This preserves existing local content and does not inventory AAP
execution environments, CI workers, or customer systems, or authorize any
collection replacement, mirror refresh, credential rotation, or remote
remediation.

### Local AI triage cold-start repair

Ollama reconciliation now requires a harmless local inference warm-up after the
model download and retains the model for up to 30 minutes, avoiding a cold-load
timeout on the first dashboard advisory request. The dashboard permits up to
three minutes for the local model to respond. It also withholds a model response
that proposes a network-facing or raw infrastructure command, replacing it with
a clearly-labelled local diagnostic fallback rather than presenting that action
to an operator. These are local advisory controls only; they do not add a hosted
provider, API key, remote target action, or automatic remediation.

### Dashboard menu visibility and navigation redesign

Every dashboard disclosure now has a shared high-layer, viewport-bounded menu
contract, so **Display options**, **More tools**, and future menus using the
same controls remain above later dashboard panels instead of being hidden behind
them. The Overview navigation is now divided into **Plan and learn** and
**Operate and review** groups. **Display options** also provides a browser-local
**Section selector** alternative, which exposes only the views permitted by the
current scenario. These presentation controls do not change scenario state,
authorization, credentials, telemetry, APIs, or external systems.

### Local correctness baseline and secret-safe test fixtures

The complete non-live validation suite now passes after applying the repository
shell formatter to four tracked scripts and removing credential-shaped literals
from the RHIS Gitea test fixtures. The fixtures still verify temporary,
mode-restricted HTTP and Git credential handling, while the secret scanner now
accepts the tracked test sources without a suppression. This is local test
evidence only; it does not prove live, provider, privileged, or customer-target
integrations.

### Lightspeed single-node readiness repair

The local Lightspeed profile now reserves 100m CPU for each of its API and
chatbot workloads, allowing both to schedule alongside a complete one-node
Lightwell deployment. The installer also follows the AAP 2.7 operator's
chatbot-first reconciliation order, so a genuine chatbot scheduling failure is
reported directly instead of as a missing API deployment.

### Responsive More tools navigation repair

The dashboard navigation now wraps at narrow widths and high zoom instead of
forcing the **More tools** disclosure into a separate, clipped row. The
disclosure remains a keyboard-operable native control; its bounded menu overlays
following content on every viewport rather than being trapped inside the
navigation strip. No dashboard action, data source, credential, or external
asset changed.

### AO demo-source recovery continuity

When a reviewed non-public source is already configured for the AAP
Orchestrator Demos project, a normal AO rerun now retains that source and its
configured revision instead of silently reverting to the public upstream
default. Template reconciliation now uses Controller's published-playbook list
and skips only paths absent from the pinned source, rather than failing after a
partial template creation. Direct AO workflow import remains independently
configurable with its readable upstream source. This preserves a successful
local recovery during a public dependency service outage while an explicit
repository argument can still select a new reviewed source. Focused
provisioning tests cover the preservation contract. An unavailable optional
control-plane project no longer cancels the already verified direct workflow
import path.

### Automation Orchestrator execution-plane database contract

The AO installer now creates the required execution-plane PostgreSQL credential
and database before it applies the Automation Orchestrator custom resource. The
CR explicitly references that credential, and readiness validation includes the
new database. This fixes an AAP 2.7 operator configuration rejection caused by
the absent legacy execution-plane secret while retaining the existing shared
PostgreSQL password, CA verification, and non-plaintext secret handling.

Focused manifest and replica-profile tests cover the secret reference and
execution-plane database declaration. Live AO reconciliation remains subject to
the existing cluster, image, and operator readiness checks.

### Managed Gitea endpoint reconciliation

The RHIS and automation-asset Gitea sync now resolves the managed Gitea HTTPS
endpoint from its validated local VM state instead of using a stale fixed
libvirt address. The same endpoint supplies the API URL, Git remote, and
temporary credentials for both the HTTP API and Git transport. The resolver
accepts only an HTTPS IPv4 address and a valid port from owned state, retains
CA verification, and refuses missing or invalid state rather than falling back
to an arbitrary endpoint. The Git transport now receives an isolated,
mode-0600 credential-store entry sourced from the same Vault value; prompts
are disabled and both temporary credential files are securely removed on exit.

Focused tests cover endpoint-aware temporary credentials, API and Git remote
construction, non-interactive repository synchronization, temporary-file
cleanup, and exclusion of the Vault password from output.

### Idempotent generated Gitea asset synchronization

The managed `aap-demo/aap-demo-automation` repository now reconciles an
existing generated `main` branch before publishing the next committed asset
snapshot. It compares the branch with the generated snapshot, skips an
unchanged revision, or adds a normal merge commit that retains prior generated
history and makes the source-authoritative snapshot the next branch state. It
does not force-push, prompt for a password, weaken TLS, or overwrite an
unrelated repository. A focused regression test covers the existing-branch
reconciliation sequence and non-interactive Git transport.

### Portable Private Automation Hub integration inspection

The read-only Private Automation Hub inspection now removes base64 line wrapping
from its generated Basic authorization value before handing it to the existing
stdin-based secure-curl configuration path. This keeps long administrator
passwords portable across base64 implementations and ensures the authorization
header remains a single header line rather than a curl process argument.

The focused mock-curl regression test covers long credentials, one-line header
configuration, and absence of the authorization header from curl arguments.

### Owner direct local and remote synchronization

An owner can now opt a checkout into direct synchronization with
`./scripts/enable-owner-direct-sync.sh`. Each successful commit pushes its
current named branch to the configured remote without a pull request. The
owner-aware commit guard preserves the normal contributor branch workflow
unless this local option is enabled. The hook never stages, creates, merges,
force-pushes, or overwrites a branch; a remote failure retains the local commit
and records only non-secret synchronization metadata in the Git directory.

### Grafana zero-reset SSH-key recovery

Grafana zero-reset cleanup now safely stops the verified, owned Grafana VM and
reconciles its managed `admin` SSH public key from the current Vault-held Fleet
key before starting the VM for cleanup. This recovers a retained VM after the
reset rotates that key, while retaining strict guest host-key validation and
verifying the existing guest SELinux file context. It does not alter host or
guest firewall or SELinux policy, adopt another VM, or change any other key.

### Gitea automation asset library

Provisioning or reconciling the managed local Gitea service now creates or
updates private `aap-demo/aap-demo-automation`. The generated library contains
the project's committed scripts, shared helpers, playbooks, roles, add-on,
configuration, Satellite, and Python automation assets. It uses the existing
Vault-backed Gitea credential and verified local CA path, and is idempotent on
an unchanged revision.

The export intentionally excludes source history, uncommitted files, local
state, Vault data, credentials, pull secrets, and generated runtime content.
It does not create an AAP project or credential, authorize a target, or run a
playbook.

### Python migration-registry increment

The repository now has a versioned migration contract for read-only
`aap-demo status`. It names both Bash and Python commands, the Python entry
point, inputs, outputs, state and side-effect boundaries, secret handling,
intentional differences, existing fixture tests, and remaining parity criteria.
The registry is documentation and test metadata only: it does not dispatch a
command, replace the Bash route, alter a cluster, or read a credential.

### Decision-contract renderer boundary

Every existing non-secret decision contract now explicitly declares `cli` as
its only renderer. The contract output and tests make it clear that a dashboard
form, AAP survey, AO review, or playbook renderer has not been supplied. This
metadata does not create a renderer, save input, approve work, or run an
external action.

### AI/MCP local status-schema increment

The repository now validates a deterministic local-only AI/MCP integration
status fixture. It permits explicit maturity, state, provider label, tool class
and count, authorization scope, evidence state, and safe-next-check metadata;
it rejects endpoint and credential-like values and requires
`external_actions: false`. It does not configure a model, provider, MCP server,
dashboard catalog, or tool permission.

### Browser-local dashboard presentation preferences

The dashboard now offers **Display options** for comfortable or compact density
and a preferred landing workspace. These values are stored only in browser-local
storage, have a visible reset control, and never alter authorization, scenario
state, reports, telemetry, dashboard APIs, credentials, or the encrypted Vault.

### RHOKP local dashboard workspace

Every scenario dashboard now exposes an **RHOKP** tab for the Red Hat Offline
Knowledge Portal. It shows local aap-demo guidance and a clear not-installed
state for any offline content bundle, with a safe route to local observability.
It neither fetches nor imports external content, uses credentials, or presents
unapproved Red Hat assets. The governed offline-content import remains open in
`RM-RHOKP-01`.

### RHOKP Vault-backed intake planning

`aap-demo contract fixture --kind rhokp-content-intake` now produces a
non-executing RHOKP collection decision record. It chooses only a named
authentication profile for existing Vault-held Red Hat CDN credentials, Red Hat
offline token, or Automation Hub token; it contains no secret value, endpoint,
or automatic download. The exact approved content collection and importer
remain open in `RM-RHOKP-01`.

### Clearer installer and scenario command help

The v2 CLI help and reference now separate implemented local AAP/capability
commands from the broader `aap-demo-v1` compatibility installer profiles.
They include concrete create, deploy, capability, scenario-planning, and
compatibility examples so v2 users do not receive unsupported profile-flag
errors. `RM-CLI-INSTALL-01` tracks the future generated v2 installer catalog;
this documentation change does not add a v2 RHIS, Satellite, or Lightwell
installer.

### First-run pull-secret bootstrap

An interactive Bash `create` now prompts for a Red Hat Customer Portal offline
token when no encrypted pull secret or token exists. It hides and stores the
token in the shared Vault, retrieves and validates a fresh OpenShift pull
secret through the existing Red Hat API flow, and continues the install.
Noninteractive runs still fail closed rather than accepting a secret in an
argument, environment variable, dashboard, or log.

### Selector overflow repair and AI/MCP integration direction

The **Choose a demo**, **How To**, and patch-learning selectors now use visible,
labelled native single-select controls instead of horizontally overflowing button
strips. Their browser-managed option lists overlay surrounding dashboard content,
retain keyboard operation, and leave the selected item visible at narrow widths
and high zoom. Selecting an item remains local navigation only.

Added open work for an AI/MCP integration catalog, policy-enforced per-session
tool gateway, grounded offline knowledge/evaluation, and AO workflow composition.
This records an improvement direction only; it does not enable an MCP server,
change a model, contact a provider, create a token, or grant a tool permission.

### Cross-product RBAC planning foundation

`aap-demo contract` now includes a `cross-product-rbac` planning contract. It
requires bounded, non-secret references for identity source, common role
catalog, native-product projection, membership lifecycle, service-identity
ownership, access review, break-glass policy, and audit evidence. It rejects
credential-like values and external actions and does not save a plan, read a
Vault, create an identity, or change AAP, AO, Satellite, Gitea, Grafana, RHIS,
or a dashboard permission.

The dashboard now labels its access area clearly and explains the planned
role/tenant boundaries without implying that browser visibility grants access.
New `RM-RBAC-01` and `RM-RBAC-02` make the common authorization model and
native-product role projection explicit prerequisites for the existing tenant
and scenario RBAC work.

### Dashboard boundary and responsive-navigation repair

The dashboard's **More tools** disclosure now closes after selecting an advanced
view or pressing Escape, restores keyboard focus to its summary, and becomes an
in-flow full-width control on narrow screens. This preserves a concise primary
navigation surface without hiding advanced tools or allowing their menu to
overflow the page.

Legacy-launcher delegation tests now explicitly disable dashboard autostart, so
their temporary environment cannot leave a background dashboard serving stale
test state on the normal local port. No dashboard operation, cluster, target,
credential, or external service was changed.

### Python-port foundation and CLI parity repair

The Python command now keeps command-only argument exceptions in a named,
reasoned registry, preventing intentional local dashboard, fixture, and
decision-contract flags from bypassing the schema-parity guard. The registry
restores the full unit-test baseline while requiring an explicit reason for each
future non-schema option.

Added a compatibility-first migration reference with capability-level contracts,
test evidence, and removal criteria. The Bash compatibility route remains
unchanged; no command, cluster, target, credential, or external service action
was migrated or run.

### Roadmap executor reassessment: dependency and refactor foundations

Reassessed five deferred dependency-lifecycle and refactor outcomes. No
resolver, package, service, add-on, Vault reference, API, dashboard state,
fixture, test seam, target, or external action ran. Their unchanged rows remain
open and were requeued after their documented dependency, operation, contract,
configuration, lifecycle, compatibility, and evidence-retention prerequisites
remained unmet.

### Roadmap executor reassessment: approval and install foundations

Reassessed five deferred approval, operation-contract, configuration, readiness,
and recovery outcomes. No Vault record, secret, target, plan, journal, install,
dashboard action, or external action ran. Their unchanged rows remain open and
were requeued after their documented scope, owner-policy, dependency, and
recovery-contract decisions remained unmet.

### Roadmap executor reassessment: observability and service lifecycle

Reassessed five deferred remote-observability and service-lifecycle outcomes.
No target, telemetry, container, credential, customer evidence, connection,
handoff, retained service, or decommission action ran. Their unchanged rows
remain open and were requeued after their documented target, consent, telemetry,
support, retention, acceptance, and teardown decisions remained unmet.

### Roadmap executor reassessment: documentation, local AI, and planning UX

Reassessed five deferred documentation, user-success, local-AI, navigation, and
RHIS planning outcomes. No model, user data, catalog, draft, export, target, or
external action ran. Their unchanged rows remain open and were requeued after
their documented content, policy, retention, model, accessibility, and
draft-boundary decisions remained unmet.

### Roadmap executor reassessment: installation and user experience

Reassessed five deferred installation and user-experience outcomes. No target,
service, browser action, evidence bundle, telemetry, customer data, or external
asset request ran. Their unchanged rows remain open and were requeued after
their documented acceptance, support, asset, role-task, retention, and browser
baseline decisions remained unmet.

### Local decision-contract foundation

`aap-demo contract` now lists, describes, renders fixtures for, and validates
five planning-only decision contracts: scenario isolation, PoC/Education lab,
AAS operations, RHIS artifact evidence, and Education workflow. Contracts
accept only defined non-secret decision references, selected values, bounded
retention, and—in the RHIS case—an immutable digest shape. Every record must
declare `external_actions: false`.

The command never saves input, reads a Vault, approves work, pulls a container,
connects to a target, or runs an installer. Dashboard forms, AAP surveys, AO
metadata, playbook renderers, and action adapters remain open under
`RM-CONTRACT-01`.

### Roadmap executor reassessment

Reassessed five deferred scenario and RHIS outcomes. No deployment, target,
container, credential, service, tenant, or customer-data action ran. Their
unchanged rows remain open and were requeued after their documented tenancy,
policy, artifact, owner, target, and data-lifecycle prerequisites remained
unmet.

### Staged refactor and Bash-to-Python migration plan

Added open roadmap work for dashboard/API decomposition, scenario-domain
separation, add-on manifest normalization, injectable operation adapters, and
incremental Bash-to-Python migration. The plan requires capability-level parity
contracts and non-live fixture evidence before a Python implementation becomes
the default. It retains `aap-demo-v1` and any required thin native bootstrap
wrapper until its corresponding Python capability has passed compatibility,
failure, recovery, idempotency, and secret-redaction checks.

This is planning only. It does not move an implementation, remove the Bash
path, alter a dashboard/API, or authorize a target or service action.

### Deployment and feature-operation contract audit

Documented the current decision surfaces for scenario configuration, RHIS
planning, add-ons, environment blueprints, Satellite Bootc, tenancy intake,
guarded remediation playbooks, and the synthetic service harness. The audit
confirms that only the tenancy intake has a checked-in AAP survey definition;
the other controls are bounded prompts, contracts, or playbooks and do not
imply a credential, target, or live action adapter.

Added the open `RM-CONTRACT-01` registry work so one reviewed, reference-only
operation contract can eventually render the applicable CLI plan, dashboard
form, AAP survey, AO review metadata, and playbook variables. The roadmap also
renames the duplicate RHIS catalog/lease row to `RM-ESD-04`, leaving
`RM-ESD-03` for the simulated/live execution contract. A focused document test
now rejects duplicate open roadmap identifiers.

### Synthetic scenario harness for roadmap work

The hidden roadmap executor now accepts `--synthetic-data` with any named
scenario and an optional allow-listed `--service-adapters=` selection.
`--demo --demo-data` remains a Demo shorthand. It writes deterministic synthetic
scenario records, a reference-only service-adapter manifest, and local Ansible
playbook/role scaffolds for AAP, AO, Satellite, Gitea, and Grafana validation.
Each adapter names its allow-listed object types and requires an approved target,
named encrypted-Vault credential reference, and service-owner boundary before
live mutation can ever be considered. The generated harness is private local
state, uses no credential value, declares `external_actions: false`, and remains
non-production test evidence.

It cannot create a service object, credential, repository, user, target, or
network connection. Future live materialization requires the approved
per-service adapter contract tracked as `RM-EXEC-01`.

### TENANCY intake assets for AAS

The repository now includes a runnable, validation-only `tenancy_intake`
Ansible role, a localhost playbook, an AAP survey definition, and an Automation
Orchestrator manual-review workflow. They collect a bounded request for one
customer, project, or user boundary plus the required initial tenant
administrator’s non-secret identity/access-request reference. The role rejects
external action, secrets, credential-like values, unsafe identifiers, and
incomplete decision references; it has no resource-creation task. The AO flow
is manual trigger → AAP validation → human approval or rejection and ends
without provisioning.

These assets are now the AAS tenancy-intake prerequisite. They do not implement
tenant isolation and cannot create an AAP organization, team, user, credential,
inventory, project, repository, connection, or customer-data store. The full
server-side authorization and lifecycle work remains `RM-TENANCY-01`.

### Scenario-focused dashboard navigation

The dashboard now selects primary navigation by the recorded scenario and
places optional engineering surfaces in a keyboard-operable **More tools**
disclosure. The landing workspace names the local state, first readiness
blocker, evidence timestamp when available, and one next safe action for Demo,
PoC, Consulting, AAS, RHIS, and Education. A scenario navigation change only
changes visibility and guidance; it does not approve, pull, connect, install,
configure, or otherwise act on a system.

### RHIS multi-system environment planner

The RHIS Install view now uses one scoped local scenario approval for the
non-executing catalog, then lets an operator select compatible systems for one
combined environment plan. The plan captures install/configure intent, release,
single-node or multi-node topology, cluster node count, node naming/addressing,
shared target/network/DNS/domain/account metadata, catalog variables, and only
the connection intents applicable to the selected systems. Multi-node clusters
require at least three nodes and selected components must include their catalog
dependencies.

The local `0600` planning document remains non-executing: it cannot pull or run
a container, connect to a target, look up a credential, or install software.
SSH and service-authentication inputs accept only `aap_demo.*` Vault-reference
names; password, key, token, and other secret-like data is rejected. Focused
dashboard unit, route, and secret-guardrail checks cover the composite plan and
secret-reference boundary.

### V2 dashboard launcher

`aap-demo dashboard [--port PORT] [--no-open]` now starts or reuses the
bundled local dashboard through the v2 CLI. It uses only `dashboard/server.py`
from the active editable checkout and reports the server's local result. The
command neither performs a cluster preflight nor changes a cluster, target, or
scenario state.

When a recorded scenario is present, the launcher chooses a stable local
workspace port rather than reusing another scenario's default dashboard:
Demo `8765`, PoC `8766`, Consulting `8767`, AAS `8768`, RHIS `8769`, and
Education `8770`. An explicit `--port` or `AAP_DEMO_DASHBOARD_PORT` still wins.
Port separation is local UI/process separation only; it does not claim network,
VM, service, identity, repository, Grafana, logging, or tenant isolation.

### Synthetic scenario fixtures

`aap-demo scenario fixture --scenario NAME` now renders deterministic,
non-secret scenario definitions for development and demo validation. It can
render every profile for a harness, or—only with `--record --yes`—write one
fixture to local scenario state so the existing dashboard and CLI validation
paths can run without an interactive survey. Fixture records use synthetic
data, a local simulated boundary, one-day retention, no export recipients, and
no credentials. They cannot authorize, install, reset, connect to, monitor, or
otherwise act on a target. The hidden roadmap-executor request can now save one
explicit fixture with `--development_fixture=SCENARIO`, retain that local-only
selection in its request provenance, and direct the operator to the normal
scenario validation path. It remains simulated evidence, not production
approval or live validation. The executor also accepts a short scenario choice
such as `--poc` and component choices such as `--lightwell`, `--aap`, and
`--satellite`; these only shape synthetic fixture-plan input and cannot install
or enable anything.

### Hidden roadmap-executor control

`aap-demo aap-roadmap-executor` now accepts a validated local batch request
from a source checkout; the earlier `--aap-roadmap-executor` form remains
available. `--items=NUMBER` selects a positive batch size and `--items=all`
records an unbounded sequential request. `--continue_on_failure=true` or
`false` and `--stop_for_approval=true` or `false` are recorded exactly; the
safe default is `true`. The command itself does not interpret roadmap prose,
edit arbitrary source, install dependencies, run a target, or perform a roadmap
item. It writes a local state record and a Git note attached to the current
commit.

When `--stop_for_approval=false`, the command records a **Total Admin Override
(TAO)** request for the invoking user and emits a visible warning. TAO skips
additional roadmap-workflow approval prompts, but it cannot bypass an enforced
technical control or authority that the local process cannot safely represent.
Item-specific, external, privileged, vendor, destructive, provenance, recovery,
and safety requirements therefore remain enforced. The command rejects
secret-like changelog text. Git notes are not included in a normal push, so the
note ref must be explicitly pushed alongside a branch when it is meant to be
shared.

### Roadmap executor authorization records

Local invocations append a non-secret user, UTC date, `changelog_item`, batch,
and request ID record here and create the matching local Git note. This is
provenance for a requested executor batch, not evidence that a roadmap item was
completed.

- `2026-12-20T18:19:23Z` — User: `sgallego`
  Changelog item: roadmap-executor local authorization request
  Requested items: `all`; continue on failure: `true`; stop for approval: `false`.
  Request: `6134b46760f8db72`.

- `2026-12-20T19:42:20Z` — User: `sgallego`
  Changelog item: roadmap-executor local authorization request
  Requested items: `all`; continue on failure: `true`; stop for approval: `false`.
  Request: `661426ee6beb7c56`.
  Development fixture: `poc` (synthetic, local-only, and non-production evidence).
  Development components: `lightwell` (synthetic plan only).

- `2026-12-22T18:03:23Z` — User: `sgallego`
  Changelog item: roadmap-executor local authorization request
  Requested items: `5`; continue on failure: `true`; stop for approval: `true`.
  Request: `3fa0ecac411ff3cb`.
  Development fixture: `none`.
  Development components: `none`.
  Synthetic scenario harness: `none`.

- `2026-12-22T21:40:51Z` — User: `sgallego`
  Changelog item: roadmap-executor local authorization request
  Requested items: `5`; continue on failure: `true`; stop for approval: `true`.
  Request: `d78efe5842787b73`.
  Development fixture: `none`.
  Development components: `none`.
  Synthetic scenario harness: `none`.

- `2026-12-22T21:42:49Z` — User: `sgallego`
  Changelog item: roadmap-executor local authorization request
  Requested items: `5`; continue on failure: `true`; stop for approval: `true`.
  Request: `4bdd485ecf9f2f5c`.
  Development fixture: `none`.
  Development components: `none`.
  Synthetic scenario harness: `none`.

- `2026-12-22T21:46:27Z` — User: `sgallego`
  Changelog item: roadmap-executor local authorization request
  Requested items: `5`; continue on failure: `true`; stop for approval: `true`.
  Request: `f07cad0e31601188`.
  Development fixture: `none`.
  Development components: `none`.
  Synthetic scenario harness: `none`.

- `2026-12-22T22:53:03Z` — User: `sgallego`
  Changelog item: roadmap-executor local authorization request
  Requested items: `5`; continue on failure: `true`; stop for approval: `true`.
  Request: `37efc1640cace327`.
  Development fixture: `none`.
  Development components: `none`.
  Synthetic scenario harness: `none`.

- `2026-12-23T17:22:38Z` — User: `sgallego`
  Changelog item: roadmap-executor local authorization request
  Requested items: `5`; continue on failure: `true`; stop for approval: `true`.
  Request: `e2e623b67523688d`.
  Development fixture: `none`.
  Development components: `none`.
  Synthetic scenario harness: `none`.

- `2026-12-23T18:06:15Z` — User: `sgallego`
  Changelog item: roadmap-executor local authorization request
  Requested items: `1`; continue on failure: `true`; stop for approval: `true`.
  Request: `17f6ceb3d152250e`.
  Development fixture: `none`.
  Development components: `none`.
  Synthetic scenario harness: `none`.

### User-success standard planning

The roadmap now requires a cross-surface user-success review for user-facing
dashboard, CLI, form, install, recovery, and documentation work. It adds open
outcomes for intuitive accessible interactions, task-oriented documentation and
learning material, and evidence-driven product-direction review. The local
Codex `aap-user-success-review` skill implements that review rule; it does not
observe users, model upgrades, or external products automatically, and it does
not change runtime behavior by itself.

### Install-experience planning

The open roadmap now orders a shared human install experience: a non-mutating
readiness and plan preview, phase-aware progress and safe resume, clear
dependency and optional-feature state, scenario-specific post-install
acceptance, and redacted recovery/support evidence. This is planning only; it
does not alter an installer, install dependencies, collect support data, or
enable an external connection.

### Remote-service lifecycle planning

The open roadmap now distinguishes the remote-system lifecycle required for
Consulting, RHIS, and SaaS work: explicit host-operated observability, RHIS
feature-consumption boundaries, customer-acceptance evidence, controlled
disconnect for Consulting and RHIS, and retained SaaS operations through
decommissioning. This is planning only; no remote monitoring, service
connection, retained support obligation, or decommission action was enabled.

### Shared enterprise context and local-AI controls

Every dashboard now presents a compact, responsive local context strip and a
recent-activity panel before its scenario-specific content. They distinguish
the selected workspace, local-only scope, observed control-plane health, and
current operation state without creating a new telemetry connection or
retaining additional operational data.

The Notifications assistant panel now gives an operator a clear **Enable local
AI** or **Disable local AI** button for the owned Ollama add-on. Enabling asks
for an explicit browser confirmation because it can obtain local-model
artifacts, then uses the existing add-on lifecycle; it does not select a
hosted provider, accept an API key, submit diagnostics, run a command, or
change a target automatically. Until the local assistant is configured, the
project-assistant triage submit action is unavailable with an actionable local
status. A custom endpoint remains restricted to loopback Ollama-compatible
addresses and still requires explicit evidence consent. Focused browser-route
and Python dashboard tests passed. A local read-only model-presence check and
one consented advisory-response smoke test against the installed
`qwen2.5:3b` project model also passed; that proves only the bounded local
request path, not an automated remediation or a supported production workflow.

### Shared scenario button controls

The shared Platform plans builder now uses the same accessible pressed-state
buttons for its single-choice foundation and local-cluster selections. This
gives Demo, PoC, Consulting, AAS, and Education workspaces the same control
treatment as RHIS. Optional-capability checkboxes remain checkboxes because
they deliberately support multiple choices. Selecting a button only updates a
local, non-secret plan draft; it does not save, deploy, or contact a target.

### RHIS catalog button controls

The RHIS overview approval and catalog-item decision controls now use compact,
accessible buttons instead of radio inputs. Each mutually exclusive choice
retains an explicit pressed state, keyboard focus treatment, and label; the
selected value is still rendered before the catalog plan dialog is enabled.
This changes presentation only: local approval retention, non-secret planning
data, and the prohibition on browser, image, container, and remote execution
are unchanged.

### RHIS create-time catalog approval handoff

`aap-demo create --rhis` now records RHIS intent and collects or reuses the
allow-listed `RM-AUTO-01` local catalog approval before its first workflow
phase. The RHIS dashboard reloads only the approval's redacted scope, expiry,
and local-only flag through the scenario CLI after a restart, so a successful
create intake no longer falls back to an unavailable approval contract. Missing,
malformed, or expired evidence remains fail-closed and prompts for a fresh
explicit local approval. This record is non-secret encrypted-Vault metadata and
does not authorize an image pull, container inspection or execution, Git write,
browser action, remote target, or credential use.

### RHIS infrastructure overview and status monitoring

The RHIS Overview is now a dedicated infrastructure health workspace. It shows
local control-plane pod readiness, admitted services, RHIS catalog coverage,
saved environment plans, lifecycle state, a component evidence matrix, and
observed managed-node/target cards. RHIS refreshes local redacted status every
15 seconds, while other dashboard workspaces retain their lower refresh rate.
The UI clearly separates **Observed** local evidence, **Prepared** environment
plans, and **Not deployed** components; an empty RHIS deployment now has a
useful readiness and next-action view instead of a blank surface. This does not
add remote target polling, container execution, metrics scraping, or a claim
that a planned RHIS component is deployed.

### RHIS release-aware planning catalog

The RHIS Install view now gives an approved user a release-aware, dependency
ordered planning catalog for the documented provisioner, IdM, Satellite, AAP,
Capsule, Image Builder, Quadlet-host, and managed-fleet flows. Catalog cards
present only typed, non-secret options and distinguish the upstream 2.5
mutable-tag reference, the documented AAP 2.6 inventory profile, and the
experimental AAP 2.7 adapter profile. A secondary dialog offers a release
selector plus text, hostname, numeric, single-select, and multi-select fields.
It validates the entire request server-side and idempotently saves a mode-0600,
non-secret `rhis-environments/<name>.env.yml` planning document. No dashboard
action clones a repository, resolves Vault secrets, pulls, inspects, or runs a
container, installs software, writes Git, or connects to a target. An exact
immutable image digest, provenance/signature, SBOM, scan disposition,
compatibility decision, and adapter/target authorization remain required before
any execution work.

### Automatic declared dependency bootstrap

Python-dependent Make targets now create and reconcile a local project virtual
environment before they run. The idempotent helper installs only dependencies
declared by this checkout, validates its Python version and required modules,
and re-runs when `pyproject.toml` changes. It deliberately does not use
privilege escalation or install OS packages, vendor clients, or undeclared
artifacts; those remain explicit preflight responsibilities. The bootstrap and
its Make wiring have a focused shell regression test. The Bash help-surface
test now avoids `pipefail`/SIGPIPE false negatives when it checks early help
entries, so it reports a real missing command rather than a pipeline artifact.

### Compatibility and quality audit

The complete non-live validation gate now passes with the legacy Bash launcher,
v2 Python CLI, dashboard, contracts, manifests, and secret checks exercised
together. The repository-wide Ruff check and formatter are clean after
removing stale blank/import spacing and wrapping long assertions and output
without changing behavior. The audit preserved actively tested legacy
migration and Bash compatibility paths rather than deleting them. The
development extra now pins the Python 3.9-compatible `build==1.4.4` frontend;
the wheel and sdist build successfully and the wheel installs and serves the
CLI help command in an isolated environment. Signing, SBOM/provenance, and
publication evidence remain release-readiness work.

### Accurate local storage diagnostics

`aap-demo diagnose` now accepts the cluster's declared default StorageClass
when TopoLVM is absent, so a healthy CRC host-path provisioner is reported as
valid rather than as a missing dependency. It also reads the current CRC
`diskUsage` field as well as the legacy `diskUse` field, restoring accurate
disk-capacity warnings. The focused CRC, diagnostic, and CLI-observe tests
passed. This does not install a storage operator, prune images, or enable CPU
metrics; those remain explicit environment changes.

### Local RHIS catalog planner

The RHIS Install view now provides a secondary configuration dialog after a
user approves a catalog card and selects install or configure intent. The
dialog renders only allow-listed, non-secret planning controls (hostname/text,
bounded number, and select fields), applies validation, and saves values only
for the active browser session. It cannot write a variable file, pull or run a
container, install software, or contact a remote server. A focused browser
route test verifies the dialog and a server test rejects secret-bearing
catalog fields. The remaining RHIS image-intake, container-manifest,
remote-target, execution, and rollback work remains open.

### RHIS scenario naming

The catalog scenario is now presented as **RHIS — Red Hat Infrastructure
Standard** across the public dashboard, scenario catalog, quick start, command
reference, and architecture. The CLI accepts `--scenario rhis`; the internal
local-state key remains stable for existing records. This does not alter
catalog, installation, credential, or external-action behavior.

### Local scenario lifecycle and readiness workspace

Every recorded scenario now returns a seven-stage lifecycle and explicit local
readiness summary to the dashboard. Non-ESD profiles render the stage and
readiness cards alongside their profile-specific capabilities; the ESD overview
shows its next blocked lifecycle stage beside catalog approval. The foundation
is derived from local scenario state, retains no additional data, contacts no
system, and marks the external action adapter and operational evidence as
unavailable rather than implying readiness. Focused scenario, dashboard server,
and browser-route tests cover the contract and display.

### Profile-specific scenario capability cards

The dashboard now renders the selected non-ESD scenario's own capability cards
rather than one generic simulated-profile message. The scenario model also
names a stable display title and three planned capabilities for each of Demo,
PoC, Consulting, AAS, ESD, and Education. The cards remain local planning
guidance: they do not create tenants, reset labs, install catalog items, retain
customer/learner data, or contact external systems. Focused scenario, dashboard
server, and browser-route tests cover the distinct profile payload and display.

### Scoped local roadmap approval contract

`aap-demo scenario approve --roadmap-id RM-AUTO-01` and the ESD dashboard now
share a versioned approval contract. It accepts only an exact allow-listed
scenario, `local` or `simulated` boundary, and affirmative decision; it stores
non-secret metadata under stable encrypted-Vault keys for 24 hours and rejects
unknown, global, expired, live, or non-affirmative values. The dashboard uses
the contract before rendering its local, non-executing ESD catalog. This does
not authorize an external action, and roadmap-executor consumption with
redacted evidence remains open work.

### Scenario selection help and profile differentiation

`aap-demo scenario describe --scenario NAME` now exposes the selected profile's
purpose, differentiator, safe next commands, and non-live boundary without
changing state. Scenario help now gives a short selection workflow, and the
profile catalog distinguishes Demo, PoC, Consulting, AAS, ESD, and Education by
their intended outcome rather than only their product lists. The new command
and parser/help behavior have focused unit coverage; it does not add a live
scenario, external connection, or credential action.

### Configuration storage contract

Every typed saved setting now declares its normalized config key, plaintext
non-secret classification, and `config.yaml` storage boundary in the packaged
schema. Schema validation, Python parity tests, and the settings-reference test
fail if a new setting omits that contract or its user-facing definition. The
reference now lists all 33 saved keys. Credentials, tokens, passwords, and
private keys remain outside that schema and belong only to named entries in the
encrypted Ansible Vault; the settings and Vault guides state this boundary.

### Versioned scenario approval survey

`aap-demo scenario configure` now presents a numbered survey: single-select
questions accept either their number or stable name, and multi-select questions
accept comma-separated numbers or names. The intake retains the existing
non-secret, encrypted-Vault and reference-only local-state boundaries; repeated
answers replace the same stable keys without contacting a target. Focused
scenario tests cover numeric selection, stable selections, invalid answers, and
the existing redaction boundary.

### Responsive dashboard and accessibility polish

The local dashboard now keeps its content readable when browser zoom or a narrow
viewport reduces available space: the header, actions, hero, and primary
navigation reflow without clipping, while long navigation remains deliberately
scrollable. Add-on and capability cards grow with their content instead of
hiding operational evidence in fixed-height inner scroll areas. Keyboard users
can now skip directly to the dashboard content, and focus and action-target
visibility are stronger. Existing explicit confirmations remain the prompts for
guarded operations; no new credential or destructive-action input was added.
Focused dashboard route and Python tests passed, as did the complete non-live
validation gate.

### Honest v2 command surface

The v2 parser no longer advertises `addon`, `playbooks`, `gui`, or
`completion` as commands that only fail at runtime. It rejects those unavailable
names at parsing time, while its help and command reference direct users to the
supported older-command path. Focused parser tests prove both the absence from
normal help and the refusal behavior.

### Versioned add-on capability registry

One packaged, versioned registry now classifies every advertised dashboard
add-on as `v2-native`, `v2-legacy`, or `legacy-only`. The v2 `enable` listing
and structured result, dashboard add-on and capability payloads, and the
read-only `aap-demo capabilities` command use that contract. A legacy-only v2
request names the supported `aap-demo-v1` alternative instead of presenting an
ambiguous generic failure. Validation proves the registry is unique, covers
the dashboard catalog and v2 implementations, ships in the wheel, and is
rendered by both command surfaces and the dashboard.

### Truthful operational evidence

Structured v2 status now labels local observations as configured, reachable, or
deferred instead of implying that a saved configuration proves health. The
dashboard applies the same evidence vocabulary to add-ons and also records
observed operation-verified, simulated, deferred, and failed evidence. Its UI
labels saved configuration “Configured only,” and reserves authenticated
evidence for the existing read-only integration check. Focused status,
dashboard, route, lint, and documentation tests cover the boundary.

### Reproducible Python package quality gate

The Python CI workflow now reports the measured test-coverage baseline without
introducing an arbitrary threshold. A dedicated Ubuntu job builds both source
and wheel distributions, installs the wheel in a fresh pipx environment, and
smoke-tests `aap-demo --help`. Local validation repeated that path in a new
temporary virtual environment after installing the missing `build`, coverage,
and pipx tooling: 1,103 tests passed with 88% coverage.

### Cross-platform pull-request checks

Pull-request metadata jobs now pass their repository-scoped GitHub token to
the GitHub CLI, so required-file and dependency checks can inspect the pull
request without an authentication failure. The Python 3.9 compatibility job
uses Ubuntu 24.04, where that interpreter is available, while current runners
continue to cover Python 3.13. New sourceable shell modules and isolated shell
tests retain executable bits required by the cross-platform permission check.

### Roadmap delivery sequence

The open roadmap now makes the requested improvement sequence explicit:
honest commands, one add-on capability registry, truthful operational evidence,
reproducible quality gates, approved RHIS supply-chain evidence, then
artifact-first ESD configuration and dependency-aware pre-flight work. This is
planning only; no integration or release capability is claimed as delivered.

### Validation wiring repairs

The complete non-live gate now verifies the RHIS Gitea temporary-netrc cleanup
across its subshell boundary, includes the shared dependency resolver in the
isolated Gitea lifecycle harness, and supplies explicit synthetic consent and
pull-secret fixtures before testing the full-demo Fleet-credential failure
boundary. Dashboard operation-state tests use deterministic synthetic IDs so
the secret scanner remains a meaningful guard rather than accepting a false
positive. No live services, credentials, or customer data were changed.

Cleared the remaining YAML style warnings by preserving the existing manifest
and Ansible semantics while wrapping long expressions, explicit examples, and
role-directory mappings for reviewability.

### Upfront local ESD create consent and prerequisites

`aap-demo create --esd` and `aap-demo create --rhis` now select the local ESD
foundation. The flow records the invoking user's scoped consent in the encrypted
Vault, then gathers known feature confirmations and Red Hat, Fleet, Automation
Hub, and registry prerequisites before any workflow phase. Uppercase
`scenario --RHIS` remains the non-live dashboard shortcut. The local profile
does not accept, retain, or use remote-RHIS target credentials.

The same exact-scope consent and early prerequisite boundary now applies to all
`create` profiles. CRC-backed profiles confirm that a Vault-backed pull secret
is available before CRC starts; Satellite-only keeps its focused manifest path.

### Roadmap executor deferred-item policy

The roadmap executor now records blocked or failed work, moves its unchanged
row to the terminal deferred section of the open roadmap, and then assesses the
next row. It still refuses automatic external retries and stops if a failure
leaves unsafe or unexplained partial state.

### Bounded executor batches and RHIS artifact intake guard

An explicitly invoked roadmap-executor session now processes up to five
consecutive rows sequentially, with each completed, blocked, or failed result
counting toward the bound. It requires documented, version-constrained local
tooling and stops for unsafe partial state. It also selects existing secret,
non-interactive configuration, and security guards by boundary.

The new artifact-provenance guard requires a reviewed immutable source revision
or image digest, compatibility and license evidence, and appropriate SBOM,
signature, vulnerability, and allow-list evidence before RHIS source, package,
chart, or container intake. It does not pull, run, install, publish, or execute
the artifact.

### Installed RHIS catalog and Vault-backed Gitea credential helper

The ESD Install view now checks only the allow-listed local
`localhost/rhis-provisioner-9-2.7:*` image with `podman image inspect` and,
when it is present, displays a non-secret, approval-required menu for the
pinned AAP, hub, Satellite, IdM, and managed-fleet workflows. The browser
cannot pull, create, run, or execute a container. The local RHIS Gitea helper
retrieves `aap_demo.gitea.admin_password` through the encrypted Vault and
provides it only in a temporary mode-0600 `.netrc` file for an approved local
operation; it never exposes the value through the dashboard, API, logs, or
command-line arguments.

The `aap-demo rhis-sync` command now uses that helper to inspect or create a
private local-Gitea repository, stage pending source changes, create a local
commit, and push the selected branch using the local Gitea CA. It does not use
`status --show-secrets`, disable TLS verification, or put the password in a Git
remote. ESD catalog cards now offer explicit radio selections for approve or
disapprove and for install or configure intent. These selections are retained
only in the current dashboard session and never execute a container or install
operation from the browser.

While the installed image has no decision, its overview approval radio group
uses a high-visibility pulsing cue and explicitly says approval is required.
The cue stops as soon as an operator selects either decision, and respects the
browser reduced-motion preference.

### Experimental AAP 2.7 RHIS provisioner build and private source mirrors

Created the private `aap-demo/rhis-provisioner-27` Gitea fork on its
`aap-2.7-experimental` branch, plus nineteen private RHIS builder source
mirrors. The build contract pins every selected builder source to an immutable
commit, uses the AAP 2.7 supported RHEL 9 execution environment, routes AAP
integration through platform gateway, and records the installed Automation
Orchestrator `2026.8.1797504103` baseline without creating a direct RHIS-to-AO
API dependency.

The verified local builds are `rhis-base-9-2.7:0.1.3` and
`rhis-provisioner-9-2.7:0.1.2`; the provisioner contains the pinned source
trees and its runtime reports Ansible Core 2.16.20 with the required AAP and
community collections. The temporary Gitea credential was used only for
host-side staging and is not in either image. Two failed pre-release build
attempts exposed and resolved the unsupported `dnf` assumption and an Ansible
loop-result field mismatch. SBOM, signature, vulnerability evidence, reviewed
catalog extraction, and the upstream-use approval remain open roadmap work.

### Focused ESD dashboard workspace

The simulated Enterprise Software Delivery profile now identifies itself to the
dashboard and switches it to a dedicated RHIS delivery workspace. Its visible
navigation is limited to Overview, Observability, Install, and Notifications;
the general lab plans, demos, add-ons, fleet, and capability controls are not
presented as ESD actions. The Install page clearly reports that no RHIS
provisioner container is installed and therefore no container-derived catalog
is available. It does not pull, run, or inspect an arbitrary container.

### Concurrent local dashboards

`aap-demo dashboard --port PORT` now starts or reuses a dashboard instance by
its localhost port, so multiple views can coexist. Non-default instances use
their own health endpoint and `dashboard-PORT.log`; the default keeps
`dashboard.log`. The simulated ESD shortcut accepts the same port selection,
so `aap-demo scenario --RHIS --port 8766` opens its ESD view without replacing
the default dashboard.

### Explicit local dependency resolution

Added `aap-demo dependencies check|install TARGET` and a shared resolver for
the dashboard and supported add-on host-tool profiles. It reports missing tools
before the service starts and can install only named packages through `dnf`,
`apt-get`, or Homebrew when the operator explicitly requests installation (or
sets `AAP_DEMO_AUTO_INSTALL_DEPENDENCIES=true`).

The resolver deliberately does not download CRC, `oc`, or an external service
client: those artifacts need a vendor-supported source and version decision.
The roadmap retains the wider work of declaring every command, package version,
Python dependency, and external-service prerequisite.

### Cooperative dashboard cancellation

The authenticated dashboard cancellation endpoint now requests cancellation
without killing an in-flight subprocess. Blueprint operations stop only before
or after an individual CLI command; single-command add-on operations stop only
before launch or after exit. The persisted operation state records
`cancellation_requested` and then `cancelled` at the safe boundary. Explicit
retry, retention, and recovery remain open work.

### Redacted operation retention

Terminal dashboard operation metadata is now archived locally with mode-0600
permissions and pruned after 30 days or the newest 100 records per scope. The
archive uses the same redacted schema and excludes output and messages.

### Dashboard and CLI operation-state foundation

Added an owner-approved local operation/state contract and a shared redacted
operation record. Confirmed dashboard add-on and environment-blueprint actions
now validate their state transitions and persist only an opaque ID, scope,
action, state, attempt, safe error category, next action, and UTC timestamps
with owner-only file permissions. Dashboard output and messages remain outside
the record.

`aap-demo status --json` now exposes the same validated metadata in its
read-only `operation` field and returns `null` for a missing, malformed,
oversized, or symlinked record. Focused dashboard transition/redaction tests
and Bash reader/module-boundary tests passed. Cancellation, retry, historical
retention, and interrupted-operation recovery remain open roadmap work; no
operation API, remote control plane, or live operation was added.

### Bounded roadmap execution tooling

Added a user-invocable roadmap executor skill and compatible agent. They select
one eligible roadmap item at a time, require focused local tests, record a
redacted execution outcome, and stop on a failed test, missing tool, unresolved
decision, or unapproved live/external action. The new execution log starts
empty and is review evidence, not a scheduler or an authorization mechanism.

### Product-coherence roadmap and scenario-dashboard planning

Added the RHIS scenario-dashboard reference architecture: a non-production
design for a role-scoped dashboard, versioned configuration catalog,
pre-flight, secret-reference-only rendering, Git review, execution correlation,
observability, teardown/TTL controls, and one-playbook simulated-demo mode.
It does not implement a dashboard or authorize RHIS/customer deployment.

Reordered the remaining roadmap by precedence and expected product impact.
Open work now starts with operation-state safety, honest command discoverability,
unified add-on capability status, operational evidence, quality/packaging gates,
and RHIS provenance before dashboard or live integration expansion. The roadmap
now explicitly contains open work only: completed entries are removed and their
implementation and validation are recorded here instead.

### Automation Hub sync visibility and guarded demo services

`setup-pah` now validates the Vault-backed Automation Hub token, updates the
Certified and Validated Content remotes, and waits for each Pulp task. A Pulp
task failure, including an SSO `400` from an invalid token, stops the workflow
at the actual failure instead of surfacing later as a Product Demos job error.
The dashboard catalog, quick start, settings reference, and add-on guides now
explain that `ah_offline_token` in `~/.ansible/conf/env.yml` is distinct from
Customer Portal/CDN credentials.

Remote and repository Pulp references are now resolved against the AAP route
exactly once, so an idempotent rerun updates existing `rh-certified` and
`rh-validated` remotes instead of requesting a duplicated API path. Initial
content synchronization reports its live Pulp task and elapsed time every 30
seconds and waits for 30 minutes by default; operators can adjust the bounded
timeout with `PAH_SYNC_TIMEOUT_SECONDS`.

Certified Content remains required. If a valid Automation Hub token lacks the
separate Validated Content entitlement, its `401`/`403` is now a visible
warning and the demo proceeds with Certified Content instead of failing its
entire installation. Before making that distinction, a remote `401`/`403`
securely reprompts once for a replacement token, validates it against Red Hat
SSO, saves it only when valid, and retries the remote configuration.

The dashboard also presents Event-Driven Ansible as an explicit dependency for
Automation Orchestrator and Lightwell, explains its non-destructive default,
and describes the Satellite image-provisioned general-node option. The APD job
monitor reads controller job events before its legacy pod fallback so a failed
base install reports the failing task instead of only framework noise.

### Satellite content synchronization

Satellite reconciliation now creates or reuses the daily `aap-demo-all-content`
sync plan and attaches it to every content product in the selected organization.
The same stage configures and synchronizes the Red Hat Flatpak remote and a
Satellite Ansible Collections repository backed by Automation Hub. The
collection remote uses the encrypted `ah_offline_token`, rather than a Customer
Portal/CDN credential, so Collections no longer remain empty after content
synchronization.

Satellite provisioning now creates local RHEL 9.5 and RHEL 10.0 Kickstart
installation media from the published Pulp paths. The OpenSCAP proxy and
default SCAP content are reconciled automatically; policy assignment remains a
deliberate host-version-specific action. Fleet registration posts refreshed
package and enabled-repository facts so Satellite Errata reporting can populate.

Every Satellite reconciliation now also repairs owned provisioning primitives
on an existing server: the `demo.lab` DNS Capsule, `satlab` DNS/DHCP/TFTP/
HTTPBoot associations, Remote Execution Capsule selection, the local
`aap-demo-general-small` libvirt compute profile, and Satellite Ansible role
imports. The limited settings baseline keeps Lab and Default Organization fact
defaults, private-IP Remote Execution, supported synced-content templates, Red
Hat Inventory upload, and Lightspeed recommendation synchronization enabled.
It deliberately leaves authentication, email, root-password, automatic
discovery, and privacy policy choices untouched.

### Vault-only retained credentials

The subscription attachment add-on now reads Red Hat CDN credentials from
`aap_demo.redhat.cdn_username` and `aap_demo.redhat.cdn_password` in the
encrypted shared Vault. Interactive entry writes those keys directly; the
former plaintext `~/.aap-demo/redhat-subscription-credentials` fallback is
removed. The request body is supplied to curl on stdin rather than as a command
argument.

Satellite no longer contains shared password defaults. Separate generated,
retained Vault values cover the Satellite administrator, the Satellite VM root
account, and demo hosts provisioned by Satellite. The build supplies them only
at runtime, and installer output no longer prints a password. Focused Vault and
Satellite lifecycle tests verify the no-default contract.

Full-demo, deploy, and redeploy reports now use redacted system-information
mode. The default report generator is redacted as well, preventing automatic
workflows from retaining credentials in `docs/`.

### Local Lightwell prerequisite preparation

Added explicit `enable lightwell --prepare`: retained OpenFlake/PostgreSQL,
an unprivileged repository-scoped runner, original private metadata-only CI,
owned AAP inventory/credentials, strict SSH and supported CA trust, and a
dedicated AO caller using short-lived tokens. Explicit preparation validates
and activates the guarded native AO version instead of leaving a disabled
draft; publication uses an expected-version check and launches no workflow.
The VM-only HTTPS firewall rule
preserves unrelated host rules. Full-demo can reconstruct a missing dedicated
4 GiB Fleet node without adopting unmarked nodes; application setup remains
deliberate. Fleet now retains per-node memory across restart.

Live checks passed two real CI runs, authenticated OpenFlake, trusted
runner-to-AO HTTPS, native AO token exchange/read access, and isolated
application setup job 83 after entitlement and RHC enrollment. Kernel evidence
identified the original package-manager OOM; scoped expansion to 4 GiB and an
ordinary restart verified the repair. Repeated preparation reused identities.
Corrected the dashboard/guide: upstream opens a PR for manual merge, not
automatic merge. No PR simulation, production approval, full lab reinstall,
commit, push, or publication is implied.

The AO importer now refuses ambiguous or incomplete project, service-account,
and workflow selections before mutation. The read-only integration inspection
uses strict TLS for login and API reads and does not refresh or write a
kubeconfig. On 2026-11-18 it passed AO/AAP/MCP/Ollama and Fleet-ping inspection;
Satellite inventory sync remained disabled because its addon was not enabled.
It launched no job, PR, merge, promotion, or remediation.

Long-running journaled workflows now print a phase start and completion line
with elapsed time. Interactive terminals also show a spinner for the current
phase; non-interactive output remains stable and line-oriented. Set
`AAP_DEMO_PROGRESS=off` to suppress the spinner.

`create --ansible` names the original AAP/AO/MCP/Fleet demonstration profile;
`--full-demo` remains its compatibility alias. Create profiles now resolve
dependencies: `--satellite` and `--lightspeed` include `--ansible`, while
`--lightwell` includes Ansible, Satellite, Lightspeed, and retained Gitea. It
creates or reuses exactly one marked 4 GiB Fleet application host, then prepares
the local Gitea/OpenFlake/AAP/AO requirements. It does not install a real Red
Hat Lightwell product or launch a CI/CD job.

Managed lifecycle qualification now preserves off-VM state-service recovery
checkpoints when uninstalling the service configuration. A new Satellite VM is
assigned a unique host Pulp export under `/var/lib/satlab/instances`; the build
refuses to use an existing export when its managed VM is absent, preventing an
old Pulp tree from being combined with a new Satellite database. Focused mocked
uninstall and Satellite lifecycle tests cover both safeguards. Managed uninstall
also disables recovery without invoking its checkpoint-on-stop hook; the
explicit uninstall then owns removal of the managed CRC/Fleet resources. The destructive
two-profile rebuild qualification remains pending live prerequisite checks.

### Independent Fedora Gitea with host NFS

Added [local Gitea](../addons/gitea/README.md), available through `--gittea`,
`--gitea`, `enable gitea`, and dashboard install/start/retaining-stop controls.
The optional full-demo phase starts its independent Fedora 45 VM before CRC.
Pinned artifacts, guest-agent public-key verification, strict HTTPS, encrypted
credentials, VM ownership checks, a reserved address and a dedicated
root-squashed NFS export protect service/data reuse.

Repositories and file data use host NFS; SQLite remains local with consistent
NFS snapshots hourly and on stop. Default uninstall retains this service;
credential-stripping reconfiguration is refused while the VM exists.
Live checks passed private Git clone/push, repeated enable and dashboard
stop/start with unchanged repository commit, VM UUID, CA and credentials.
Native Git read access from the AAP execution environment passed with explicit
CA trust. Those Git-only checks did not establish CI/CD or full lab reinstall;
the later prerequisite qualification above records the additional evidence.

### Native connector repair and optional CI/CD simulation

Repaired Satellite proxy-to-self SSH authorization without replacing existing
keys. Native connector invocation 2 succeeded; `rhcd` is active/enabled, its
worker exists, and the connector identity is populated. The new
`--cloud-connector-only` action reuses healthy configuration and verifies the
exact native task without replaying maintenance. Cloud acceptance and Fleet
reporting remain unverified.

Added the optional [Lightwell simulation addon](../addons/lightwell/README.md),
pinned SCM templates, an authenticated AO workflow with rejecting human
approval and tool-free AI notes, and dashboard service/function links.
`--full-demo --sno --satellite --lightwell` now supports implicit `create`.
Nothing launches jobs automatically. Prepared Gitea/OpenFlake services,
credentials, runner, repository, and a dedicated application host are required.
Mocked tests do not establish live service health. CRC is reachable again.
The later managed preparation above supplies local services, inventory and
credentials. Full uninstall/reinstall still needs recovery/entitlement gates
and explicit teardown approval; no lab resources were removed for that test.

The dashboard now separates Overview, Demos, Add-ons, and Services/Fleet, with
Lightwell, Satellite, and Product Demos submenus. Configure/remove buttons reuse
guarded addon operations; a new allowlisted button runs only the existing
read-only integration check. Native application buttons navigate to jobs,
workflows, and approvals without launching anything. Scoped tests cover menu
isolation, unsafe action rejection, session/origin protection, and unconfigured
demos. Browser checks verified navigation, cancel-without-mutation, Satellite
links, and a real read-only check. No CI/CD deployment was launched.

### Travel handoff - 2026-11-17

Satellite 6.18.11 now has a valid native RHSM identity. Authenticated discovery
resolved a stored organization mismatch without exposing credentials. The
owner-matched cached manifest was imported using the manifest-only workflow;
three subscriptions are listed. A private pre-registration RHSM backup and
the existing Pulp/backup NFS data were retained.

This is partial operational progress, not completed cloud integration. Native
cloud-connector job 1 failed, `rhcd` is inactive, Fleet registration and content
bootstrap remain unfinished, and cloud reporting has not been verified.
See [the remaining roadmap](ROADMAP.md#deferred-work) and
[travel pause instructions](guides/older-command.md#pause-for-travel-without-deleting-data).
On 2026-11-18, Satellite and all three Fleet guests were verified off after
graceful shutdown. CRC's graceful stop failed and the VM remained running.
No forced shutdown was attempted; the shared host was left running.

Publication remains blocked by intermittent native Lightspeed HTTP 502/504
responses, Portal runtime validation, and unfinished Satellite setup. The
pending implementation is uncommitted and unpushed; the release worktree still
has an unfinished merge with no unmerged paths. No release is authorized.

### 68. Discover Satellite links without the manifest addon

The Routes and Namespaces inventory discovers the Satellite VM independently
of `satellite-manifest` addon state. Supplying an existing manifest no longer
hides the running VM's dashboard link. Failed HTTPS responses remain pending;
missing or stopped VMs do not produce an active route. Isolated inventory and
dashboard rendering tests cover this path without contacting local libvirt.

### 67. Recover the native offline repository selection failure

Live Satellite maintenance exposed RHSM's unregistered multi-enable bug: native
setup reported success but left only the target maintenance repository enabled.
The wrapper recognizes that specific state after a failed upgrade, enables the
four required repositories separately, verifies them, and repeats native checks
before one resume attempt. Other failures stop normally. No vendor files,
forced removals, skipped checks, or automatic release-pin changes are involved.
Isolated regressions cover recovery, unrelated and registered-host failures,
failed or ineffective repository changes, and a failed retry.
The host-entitlement fallback also retains mode `0600` on copied private keys
instead of changing every PEM file, including keys, to world-readable mode.

### 66. Configure the managed AI assistants separately

The Lightspeed addon configures the OpenAI-compatible chatbot Secret and native
gateway/controller MCP sidecars through the owning AAP resource. It preserves
separate code-generation settings, waits for both rollouts, and disables through
the parent rather than deleting an operator-owned child. It no longer launches
database ownership repair pods. Isolated tests exercise configuration, secret
escaping, failure propagation, and removal.

The x86 Portal can opt into chart 2.2.11's Developer Lightspeed sidecar with local
Ollama. Isolated configuration tests and an offline render of that chart cover the
new path. Explicitly opt-in live tests cover MCP authentication rejection,
temporary read-only token cleanup, actual Hub repository tool execution, and a
local response from AO's selected model. Those checks passed locally; full
Lightspeed/Portal application flows remain required before release.
Deployment discovery now uses the configured rollout timeout with native
`kubectl wait --for=create`, instead of a separate hard-coded five-minute poll.
An isolated case verifies missing deployments stop before rollout checks.
An additional opt-in live check verifies native Lightspeed authentication and a
no-tools conversation through the AAP gateway, without broadening the read-only
MCP token. Native assistant MCP tool execution and Portal remain separate gates.
Offline scanning flagged the test's Kubernetes Secret resource name, not a
credential. That single file/type/hash was reviewed as a false positive; no real
credentials were added or moved.

### 65. Stop Satellite builds on SSH trust failures

The Satellite builder distinguishes host-key verification failures from transient
SSH startup failures. It stops before provisioning or retry sleeps, preserves saved
trust, and gives fingerprint-verification guidance. A detected initial trust
failure is recorded in the workflow journal. Isolated tests cover changed-key and
verification errors, plus retrying a connection that is still starting.

### 64. Isolate the Linux CRC daemon regression

The Linux create test uses a local socket fixture and mocked curl/systemctl
commands instead of reaching the real user systemd instance. It verifies
that a ready daemon needs no recovery and that create reaches the expected
missing-pull-secret check, rather than passing on an earlier failure.
Live validation exposed the missing systemctl isolation when the test
restarted the host's CRC sockets and interrupted API access.

### 63. Stop the CRC watchdog during full uninstall

Linux uninstall disables the managed watchdog timer, stops an in-flight
watchdog service, and removes both user units before removing local VM state.
Stop failures abort cleanup rather than leaving a recovery process able to
restart CRC during the next build. Isolated tests cover cleanup and stop
failure handling; live lifecycle testing exposed the leftover timer.

### 62. Correct live MicroShift validation checks

The AO inventory-proxy inspection supplies the selected integration ID and
management credential ID required by the installed API. An authenticated
live request returned five inventories after the fix.

AAP pod diagnostics exclude failed attempts only when their controlling
Job UID matches a Job with `Complete=True`. Failed or missing Jobs still
report a failure, and unreadable Job status produces an explicit warning.
This avoids flagging a successfully retried migration as an active outage.

### 61. Discover local CRC from desktop-launched dashboards

POSIX dashboard commands retain the inherited PATH's precedence and append
`~/.local/bin`, `~/.crc/bin/oc`, and `/usr/local/bin` when missing. Graphical
sessions can therefore find an existing user-installed CRC without requiring
a reinstall. Native Windows command discovery is unchanged.

### 60. Review secret-scan findings without external verification

The release scan disables online credential verification. All 28 additional
findings were individually reviewed as non-secret identifiers, placeholders,
or synthetic test content, and recorded as exact file/type/hash baseline
exceptions. No live credentials were found among those findings, and the
local encrypted Vault was not changed. The linting guide describes Vault-backed
handling and rotation for actual credentials.

### 59. Console route and MicroShift catalog detection

The dashboard links to the discovered OpenShift console route instead of the
OAuth endpoint. Status and inventory retain the OAuth route and now include
the console route when present.

The catalog signature workaround uses API discovery to distinguish full
OpenShift from MicroShift, and confirms the CRC guest's MicroShift service
before changing its policy. Discovery or guest verification failures stop the
workaround; full OpenShift policy remains operator-managed.

### 58. Protect the shared Fleet SSH identity and verify peer host keys

The shared Fleet SSH private key lives in the encrypted credential Vault.
Existing plaintext keys are imported and read back for identity verification
before the legacy private-key file is removed. Missing keys are generated only
when no Fleet nodes need an existing identity; unreadable Vaults and mismatched
copies fail closed. Bash Fleet SSH callers materialize mode-600 temporary key
files and clean them up after use, while protected guest copies remain for
cross-guest SSH. Bash lab connections use trust on first use and reject later
unexpected host-key changes. See [settings](reference/settings.md) for storage,
migration, and recovery details.

**Validation:** Isolated tests cover Vault migration/readback, preservation of
existing identities, temporary-key cleanup, and SSH policy options. Real SSH
host-key exchanges and live Vault migration have not been tested.

### 57. Diagnostics, integration inspection, and recovery progress

The Bash diagnostic checks AAP pod readiness and reports missing CPU metrics
or unknown HPA CPU samples without enabling monitoring. The live idempotency
helper fails on incomplete discovery, failed resource reads, invalid or empty
snapshots, and changes in discovered resource coverage. Optional APIs absent
from discovery are reported and excluded.

The Bash `check-integrations` command inspects enabled AO integrations,
authenticated AAP inventory access, and historical Satellite sync and Fleet
ping results without running jobs or tools. Recorded validations and past
jobs do not prove current end-to-end health; current Fleet registration, tool
execution, and LLM responses remain untested by this command.

Full-demo and Satellite builds record private, non-secret phase progress.
Journals do not automatically resume or skip operations. See the
[recovery guidance](guides/older-command.md) before retrying an interrupted run.
Six operational skills and three optional Copilot agents are documented in the
[assistant guide](guides/assistant-skills.md).

**Validation:** Focused mocked tests, ShellCheck, and live read-only
diagnostic and integration inspections passed. The live idempotency helper
was not run against repeated cluster operations. CPU metrics remain disabled;
the optional agents' VS Code picker discovery and behavior have not been
verified.

### 56. Satellite upgrade recovery, operator ownership, and OpenShift access

**Supported Satellite maintenance.** Stage both `satellite-maintain` and
`rubygem-foreman_maintain` from the next maintenance repository with
`foreman-protector` disabled only for that package-staging transaction.
The native maintenance tool still owns server updates, backups, prechecks,
and sequential minor upgrades. Do not automatically pin the RHEL minor:
the vendor's upgrade checks require the latest supported RHEL content.
Verified live: Satellite 6.17 → 6.18 → 6.19, ending at 6.19.6 on RHEL 9.9,
with retained backups on the host-backed NFS mount.

**Full OpenShift operator ownership.** The registry signature workaround
now leaves MCO-owned container policy untouched on full OpenShift.
CoreDNS setup also preserves the operator-owned Corefile; diagnosis no longer
mistakes the absent MicroShift rewrite for a full OpenShift DNS failure.
AO route host aliases remain reconciled by the existing wiring workflow.
The affected node policy was restored to its exact rendered MachineConfig
content, and the master pool and machine-config/DNS operators are healthy.
MicroShift retains its existing signature-policy and DNS behavior.

**Satellite activation keys.** Remove the obsolete Hammer `--auto-attach`
option under Simple Content Access. Key preparation writes progress to
standard error and returns only the exact key name on success. Fleet
registration now propagates remote failures and rejects unexpected output,
without stripping spaces from legitimate key names. Live addon enable and
subsequent reconciliation succeeded: all three Fleet nodes registered,
Satellite inventory synchronized, and Fleet/APD Ansible pings passed.

**OpenShift login access.** Status now lists the discovered OAuth route under
**Routes**, and the shared inventory includes it in dashboard/report routes
without exposing unrelated system routes. Interactive
`aap-demo status --show-secrets` includes `kubeadmin` and the CRC password
under **Credentials**. Normal inventory omits the password; redacted reports
mask it. Missing credentials produce guidance, and OAuth discovery errors
propagate. MicroShift does not gain an OAuth login.

**Validation:** Focused Fleet activation-key, Satellite registration,
Satellite demo, maintenance, registry-policy, startup, system-info,
secret-handling, and core CLI regression tests passed. Changed shell files
passed ShellCheck and syntax checks; related Markdown and diff checks passed.
Live AO validation succeeded for AAP, MCP, and Ollama, including authenticated
AAP proxy access and the default `qwen2.5:3b` model. Interactive status and
password-free JSON inventory were verified without logging credentials.

**Known limits:** CRC monitoring remains disabled by user choice, so the MCP
and AO worker HPAs cannot compute CPU-based replica counts. Diagnosis reports
a missing TopoLVM warning with working NFS storage. Historical external-demo
inventory failures are not evidence of working AWS/Insights/PanOS/ContainerLab
integrations. No live uninstall or destructive rebuild was performed.

### 55. Hands-free `--sno` / `--microshift` flags and SNO deployment fixes

`aap-demo create` now accepts `--sno` and `--microshift` for non-interactive
tier selection, complementing the interactive prompt from entry 54. `--sno`
sets `CRC_PRESET=openshift` and `--microshift` sets `CRC_PRESET=microshift`;
both export the preset and set `AAP_DEMO_TIER_PROMPT=false` so the tier prompt
is skipped (the flags are the hands-free path for `create --full-demo
--satellite --sno`). When SNO is requested but the host does not meet the
minimums, `includes/crc-create.sh` now fails fast with the specific unmet
requirements and points at `--microshift`, rather than OOM-starving a full
control plane. Help text documents both flags.

**Lightspeed on SNO.** The `lightspeed` addon's postgres StatefulSet runs with
`capabilities: drop: ["ALL"]` and no `runAsUser`/`fsGroup`, so on SNO (random
UID via the `anyuid` SCC) it could not write the root-owned PVC — CrashLoopBackOff
with "mkdir: cannot create directory '/var/lib/pgsql/data/userdata': Permission
denied". The operator's `postgres_data_volume_init` init container is gated to
`not is_openshift`, so it does not help on SNO. `addons/lightspeed/deploy.sh`
now detects the permission crash and fixes the PVC ownership with a one-off
privileged pod (`chown -R 26:26`), then restarts postgres. Verified live on
SNO: `aap-lightspeed-api` + `aap-lightspeed-postgres-15` Running, route
`https://aap-lightspeed-aap-operator.apps-crc.testing` returns 200, and the
Lightspeed API reaches the in-cluster Ollama `qwen2.5:3b` endpoint.

**Validation:** `bash -n` + `shellcheck` clean on `aap-demo.sh`,
`includes/crc-create.sh`, `includes/help.sh`, `addons/lightspeed/deploy.sh`;
`test-cli-parsing.sh` passes; flag parsing verified to set `CRC_PRESET` and
skip the prompt. Live: `create --full-demo --satellite --sno` completed
end-to-end (exit 0) on OpenShift 4.22.14 SNO — AAP UI 200, OpenShift web
console 200, Ollama serving, 3 fleet nodes registered, Satellite UI trusted,
all full-demo addons enabled. The observed `machine-config` degradation was
subsequently traced to node policy drift and repaired; it is not an expected
or cosmetic condition (see entry 56).

### 54. Hardware-aware SNO/MicroShift tier prompt in create

`aap-demo create` now prompts the user to choose a deployment tier based on
what the host hardware supports, instead of silently defaulting to MicroShift.
A new `_prompt_tier_choice` in `includes/crc-create.sh` runs after host
resource detection (CPUs/RAM/disk) and before the preset is locked in.

When the host meets the SNO minimums (≥8 vCPUs, ≥16 GB RAM [32 GB
recommended], ≥100 GB disk — the same thresholds as
`scripts/aap-demo-tier-select.sh`), it prints "This hardware will support
SNO" with both tiers listed and asks "Use Single Node OpenShift? [y/n]
(default: y)". When the host falls short, it prints "The hardware will support
MicroShift" with the unmet SNO requirements and asks "Continue with
MicroShift? [y/n] (default: y)"; answering `n` aborts so the user can free
resources or pin `CRC_PRESET`.

The prompt is skipped (preserving prior behavior) when `CRC_PRESET` is already
set, when `QUIET=true`, when `AAP_DEMO_TIER_PROMPT=false`, or on a
non-interactive TTY — so scripts and `--full-demo` non-interactive runs are
unaffected. The chosen tier is exported as `CRC_PRESET` and persisted to
`~/.aap-demo/config` via the existing `_save_config_key`. Host resource
detection (`_detect_host_resources` + disk) moved above the preset block so
the prompt has the numbers it needs.

**Validation:** `bash -n` and `shellcheck` clean; detection logic verified for
both SNO-capable and under-resourced hosts; prompt gating verified to skip on
pinned preset / quiet / non-interactive; `test-cli-parsing.sh` and
`test-portability.sh` pass; full shell suite 105/106 (the one failure is the
pre-existing `test-core-commands.sh` `status_executes`, unrelated).

### 53. Satellite CA trust, fleet→Satellite registration, and AAP Lightspeed on Ollama

Three lab integrations completed and automated.

**Satellite CA trust on the host.** The Satellite VM serves a self-signed cert
from its own Katello CA (`CN=satellite.demo.lab`), so browsers and CLI tools
rejected it with `ERR_CERT_AUTHORITY_INVALID`. New
`includes/satellite-ca-trust.sh` fetches the CA from the Satellite's
unauthenticated `/pub/katello-server-ca.crt` (validating it is a `CA:TRUE`
cert, not a leaf) and imports it into the dual stores per ADR-015: the OS
store (`update-ca-trust` / `update-ca-certificates`) for curl/hammer/ansible,
and the NSS stores (`~/.pki/nssdb`, `~/.local/share/pki/nssdb`, Firefox
profiles) for Chrome/Chromium/Firefox. Import is idempotent (SHA-256
fingerprint match against the installed anchor) and skipped when
`AAP_DEMO_TRUST_CA=false`. A `_stage_ca_trust` stage in
`build-and-configure.sh` runs it as the invoking user (not root) so browser
trust lands in the right NSS DB. New `test/test-satellite-ca-trust.sh` (6
cases: fingerprint format, CA accept / non-CA reject, already-trusted match /
mismatch, skip flag).

**Fleet nodes register to the Satellite.** New `aap-demo fleet
satellite-register` (`includes/fleet-satellite.sh` +
`satellite-lab/07-fleet-activation-key.sh`) registers every running fleet node
to the Satellite instead of directly to Red Hat, so content is served from the
local Pulp and hosts appear in the Satellite inventory. The Satellite-side
script creates a `fleet-rhel9` activation key bound to the content view that
actually has repositories (RHEL9, falling back to RHEL10) in the org that owns
it — the lab publishes RHEL content views in **Demo Org**, while the manifest
lives in **Default Organization**. Per node, registration (1) installs
`katello-ca-consumer` to trust the Satellite CA, (2) registers with
`subscription-manager --activationkey`, and (3) registers Insights / connects
`rhc`. Two node-specific fixes were required: fleet nodes are cloned from one
image and share a DMI UUID, which Satellite rejects as a duplicate (HTTP 422),
so each node writes a unique `dmi.system.uuid` rhsm fact before registering;
and a stale Insights `.registered` file from a pre-Satellite direct attempt
makes `--register` refuse with "Machine-id found", so it is cleared first.
Credentials and the AK name cross SSH via stdin, never argv. New
`test/test-fleet-satellite.sh` (7 cases).

**Ansible Lightspeed in AAP, backed by Ollama.** New `lightspeed` addon
(`addons/lightspeed/deploy.sh`) deploys the Lightspeed intelligent assistant
into the existing `aap-operator` namespace, wired to the local Ollama LLM
(`qwen2.5:3b`) instead of a cloud model. It creates a model-configuration
Secret pointing at the in-cluster Ollama OpenAI-compatible endpoint
(`http://ollama.aap-demo-ollama.svc.cluster.local:11434/v1`, `model_type:
wca-onprem`, which requires a `username` key even though Ollama ignores it),
then an `AnsibleLightspeed` CR (`lightspeed.ansible.com/v1alpha1`) that the
ansible-lightspeed operator reconciles into the Lightspeed API + postgres. The
addon depends on `ollama` in `config/addons-dashboard.json` and is registered
in `AVAILABLE_ADDONS` and the `enable` argument parser. Verified live:
`aap-lightspeed-api` and `aap-lightspeed-postgres-15` pods Running, route
`https://aap-lightspeed-aap-operator.apps.127.0.0.1.nip.io` returns 200.

**Known manual step — Insights cloud confirmation.** Fleet nodes upload
Insights data to the Satellite's `rh_cloud` connector, but the Satellite only
forwards it to Red Hat after the org has a Hybrid Cloud branch ID
(`foreman-rake rh_cloud:hybridcloud_register`). That task requires a
**cert-based Hybrid Cloud API token** from console.redhat.com → Integrations →
Satellite (the Vault's offline OAuth token returns 401 "Certificate required"),
so it cannot be fully automated; until it is run, `insights-client --status`
reports "Insights API could not be reached" on the nodes even though they are
correctly registered to the Satellite.

**Validation:** `test-satellite-ca-trust.sh` 6/6, `test-fleet-satellite.sh`
7/7; `bash -n` and `shellcheck` clean on all touched scripts. Live: 3/3 fleet
nodes registered and visible in `hammer host list`; Lightspeed API + route
serving; Satellite UI trusted (302) with no browser warning. The pre-existing
`test-core-commands.sh` `status_executes`/`status_format` failure (exit 255)
reproduces with these changes stashed and is unrelated.

Current comparison point:

- Baseline: `39564b5`
- Latest committed state inspected: `7cbc0c2`
- Additional working-tree implementation and documentation changes are included
  below. Entries 35-37 record the Fleet updates completed on 2026-10-23.
- The earlier cumulative file/line counts predate these Fleet changes and are
  omitted rather than presented as current totals.

### 52. Satellite lab: post-boot RHSM registration, entitlement fallback, and demo-content wiring

The Satellite lab now builds end-to-end on a host whose RHSM account has a
Satellite infrastructure subscription, and the Satellite demo content installs
against it without manual credential edits.

Registration moved out of the kickstart `%post` (a bad credential hung the
install silently with no TTY) into a post-boot SSH stage
(`_stage_register` in `build-and-configure.sh`). It tries, in order: an
existing registration, existing entitlement certs, `RHSM_ORG_ID` +
`RHSM_ACTIVATION_KEY`, `RHSM_USERNAME` + `RHSM_PASSWORD`, and finally the
**host's entitlement cert** copied to the VM (the same CDN cert-auth pattern
`00a-fetch-rhel-iso.sh` uses for the ISO). `_stage_repos` enables and verifies
each required repo individually and confirms the `satellite` package is visible
with `dnf list` (not `list available`, which false-fails once the package is
installed). The orchestrator authorizes the Satellite's foreman SSH key in the
invoking user's `authorized_keys` (the host's sshd refuses root login via the
`99-csb-remote-access.conf` policy), and the Libvirt compute resource connects
as that user (`qemu+ssh://<user>@host/system`), never root.

The Satellite VM uses `satellite.demo.lab`; the cluster's CoreDNS now maps that
FQDN to the VM's real IP (a `hosts` block in `configure_coredns`, applied only
when the Satellite VM is running) so AAP controller pods resolve it — the
`apps.127.0.0.1.nip.io` wildcard cannot be used because it resolves to the
pod's own loopback. The lab org is now `Default Organization` (was `Demo Org`)
to match the upstream product-demos Satellite content, and the manifest is
imported there.

`product-demo-satellite` now wires the APD **Satellite Credential** and
**Satellite Inventory** to the real server (`SATELLITE_URL` /
`SATELLITE_USERNAME` / `SATELLITE_PASSWORD`, defaulting to the lab's
`https://satellite.demo.lab` admin) before/after the install, and re-runs
`SETUP | Satellite` against the wired server. The SETUP bootstrap creates
RHEL 7/8 content views from upstream host_vars, which do not apply to this
RHEL 9/10 lab, so its failure is a warning, not an addon failure — the
`SATELLITE | *` / `LINUX | * with Satellite` templates are installed and work
against the lab's RHEL 9/10 content.

Hammer option fixes for Satellite 6.17: `--httpboot-id` (numeric capsule ID,
not a hostname), `--root-password` (not `--root-pass`), `--display-type VNC`
(uppercase), `--unlimited-hosts` (a bare flag, no value), and dropped the
nonexistent `--enable-foreman-plugin-bootc` (image-mode support ships in core).
Subnet, hostgroup, activation-key, and compute-resource creation are now
idempotent so re-runs converge instead of failing on "already taken".

`create --full-demo` now defaults the CRC VM to 32 GB (`CRC_MEMORY=32768`)
unless the caller pinned memory — AAP + AO + Ollama + Fleet + product demos
OOM-starved the AO UI pod at the 16 GB default. The fleet step resolves the
`rhel9` managed image and passes `FLEET_IMAGE` + `FLEET_NODE_COUNT=3` to
`enable fleet` (which creates the nodes itself in current upstream), and skips
re-enabling when the nodes already exist so re-runs do not create duplicates.

**Validation:** new `test/test-satellite-register.sh` (6 cases: registration
short-circuits, activation-key preference, username/password and host-cert
fallback order, missing-cert guidance); `test-full-demo.sh`,
`test-cli-parsing.sh`, `test-dashboard.py` pass; full shell suite 104/104 and
Python suite 1058/1058 pass; `bash -n` and `shellcheck --severity=warning`
clean on all touched scripts. Live: `create --full-demo --satellite` completes
end-to-end — AAP Successful (27/27 pods), AO 8/8, three Fleet nodes registered,
Satellite serving HTTPS at https://satellite.demo.lab, and the Satellite demo
templates installed.

### 51. Fully automatic Satellite lab: ISO download, reliable install, dashboard visibility

The satellite-lab is now fully automatic end-to-end. `00a-fetch-rhel-iso.sh`
downloads the RHEL 9.x DVD ISO from the Red Hat CDN using the host's RHSM
entitlement certificate — no portal login or manual download. The kickstart
writes persistent NetworkManager keyfiles in `%post` so the static IPs survive
the post-install reboot (the `network --device=<MAC>` lines only configure the
install environment), injects the invoking user's SSH public key for root
(passed through sudo via `SATELLITE_SSH_PUBKEY`, since sudo changes `$HOME` to
/root), and hashes the root password (`rootpw --iscrypted`, SHA-512) instead of
rendering it plaintext. The Satellite VM gets a VNC graphical console
(`--graphics vnc --video vga`, dual `console=tty0 console=ttyS0`) so
virt-manager shows a live console, and `build-and-configure.sh` starts the VM
when the install leaves it shut off. The dashboard now surfaces the Satellite
lab in Routes (pending during the build, admitted once it serves HTTPS) and as
an external `satellite-lab` entry in Namespaces. Fleet nodes get VNC displays
(5911+, offset to avoid colliding with the Satellite VM).

Note: a CDN/network install source is not used — the boot ISO carries no
packages and the CDN does not publish a `.treeinfo`-bearing install tree, so
Anaconda cannot set up a network software source. The DVD ISO (full BaseOS +
AppStream tree) is the reliable automated path.

**Validation:** kickstart validated with pykickstart; the DVD downloads via the
entitlement cert (11 GB, valid bootable tree); the VM installs, registers with
RHSM, mounts the host NFS `/var/lib/pulp`, and is reachable over key-based SSH;
test-cli-parsing, test-full-demo, test-system-info-document, and
test-dashboard.py pass; `bash -n` and `shellcheck --severity=warning` clean.

### 50. Add per-node fleet power control (CLI + dashboard)

Fleet nodes can now be power-controlled individually. The new
`fleet_node_power <index> <start|stop|restart>` in `addons/fleet/fleet.sh`
drives a single node; `aap-demo fleet node <index> <start|stop|restart>`
exposes it in the CLI (the arg parser now keeps `start`/`stop`/`restart` as
fleet args when the fleet command is selected, instead of treating them as
top-level commands). The dashboard fleet node cards gained start/stop/restart
buttons backed by a new `POST /api/fleet/<index>/power` endpoint (with the same
origin + session-token validation as the other mutating endpoints). Stop now
also clears the node PID and marks the meta `STATUS=stopped`, and
`fleet_stop_all` keeps node metas in sync, so the dashboard reflects the real
power state.

**Validation:** `test/test-fleet-cli.sh` extended with power-control cases
(index/action validation, missing node, stop marks stopped, restart runs
stop+start); stop/start/restart verified live against the fleet nodes both via
the CLI and the dashboard API; test-fleet-access, test-fleet-auth,
test-cli-parsing, and test-dashboard.py pass; `bash -n` and
`shellcheck --severity=warning` clean.

### 49. Add a self-healing CRC vsock forward watchdog

The recurring "VM running but MicroShift/SSH unreachable" fault — the CRC
daemon's vsock forward (port 2222) dropping under load or after a daemon
restart — is now self-healing. `scripts/aap-demo-crc-watchdog.sh` detects the
dropped forward (VM running + SSH refused) and recovers with the least
disruptive action that works: restart `crc-daemon.service` first, then a full
`crc stop`/`start` only as a last resort. A systemd user timer runs the check
every minute, installed automatically by `aap-demo service install` and removed
by `aap-demo service disable`. Concurrent runs are serialized with a lock;
state is written to `~/.aap-demo/crc-watchdog.state`; retry counts and sleep
are tunable via `AAP_DEMO_WATCHDOG_*`. Documented in `docs/state-service.md`.

**Validation:** `test/test-crc-watchdog.sh` covers healthy (no-op), dropped
forward (daemon-restart recovery), and VM-stopped (no-op) scenarios with stubbed
crc/ssh/systemctl; the timer verified live (installed, enabled, ran on schedule,
reported healthy). test-state-service, test-dashboard-autostart, and
test-maintenance pass; `bash -n` and `shellcheck --severity=warning` clean.

### 48. Extract status/diagnose, help, and fleet handlers from aap-demo.sh

Continued the `includes/` modularization: moved `cmd_status`, `cmd_diagnose`,
and `_show_fleet_status` into `includes/cmd-status.sh`; `show_help` into
`includes/help.sh`; and `cmd_fleet` into `includes/cmd-fleet.sh` (all
double-source-guarded, following the cmd-dashboard.sh/maintenance.sh pattern).
`aap-demo.sh` drops from 4,121 to 3,125 lines and is closer to
parse-and-dispatch only. `test/test-fleet-access.sh` now sources
`_show_fleet_status` from its new home. Note: `addons/ao-eap` is a tracked
symlink to `addons/ao` (the CLI also normalizes the `ao-eap` alias), so there
is no duplicated AO addon to remove.

**Validation:** `bash -n` and `shellcheck --severity=warning` clean on all
touched files; test-cli-parsing, test-full-demo, test-fleet-access,
test-fleet-auth, test-maintenance, test-state-service,
test-system-info-document, and test-dashboard.py all pass; `aap-demo help`,
`status`, `status --json`, `diagnose`, and `fleet list` verified live against
the running cluster. (test-core-commands, test-live-idempotency, test-ollama,
test-storage-capacity, and test-ao-live-smoke fail identically before and after
this change — they are cluster/live-dependent and unrelated.)

### 47. Add `--satellite` full-demo flag and NFS-backed Satellite storage

`aap-demo create --full-demo --satellite` builds and configures the Satellite
lab when the Satellite VM does not yet exist, then installs the Satellite Demo
content. The new `satellite-lab/build-and-configure.sh` orchestrates the lab
non-interactively from the host (network → manifest via the satellite-manifest
addon → VM provision → installer → content → provisioning → integrations),
idempotently skipping completed stages. The Satellite VM now uses a minimal
40 GB OS disk with `/var/lib/pulp` mounted from the host over NFS; the new
`satellite-lab/00b-host-nfs-storage.sh` configures the export, firewalld rules
(when active), and the SELinux `virt_use_nfs`/`nfs_export_all_rw` booleans (when
Enforcing), and the kickstart mounts the export with `_netdev` in `%post`. The
full-demo Satellite logic uses overridable helpers
(`_full_demo_satellite_vm_exists` / `_full_demo_satellite_build`) so tests can
drive both the build and skip paths.

**Validation:** `test/test-full-demo.sh` extended with `--satellite` ordering
and skip cases; `test-cli-parsing.sh`, `test-maintenance.sh`, `bash -n`, and
`shellcheck --severity=warning` all pass; the host NFS export verified live
(`exportfs`/`showmount` answer, nfs-server + rpc.mountd active).

### 46. Add the satellite-manifest addon and adapt satellite-lab for CRC user-mode networking

The new `satellite-manifest` addon (`aap-demo enable satellite-manifest`, also
available as "Build satellite" on the dashboard Add-ons page) creates and
downloads a Red Hat Satellite subscription manifest programmatically via the
RHSM management API, removing the manual portal download from the
satellite-lab content stage. It reuses the credential Vault's Red Hat offline
token (the same `rhsm-api` exchange the fleet addon uses) to find-or-create the
allocation, trigger the export job, poll to completion, and download a signed
`manifest.zip` to `~/.aap-demo/satellite/manifest.zip`. The RHSM allocations
API requires the account to hold the "View/Renew Subscription Information"
permission; the addon detects the 401/403 case and prints guidance to grant the
role (console.redhat.com → Settings → User Access) instead of failing
cryptically. `_rhsm_api` returns the HTTP status on the first stdout line so
callers capture it through the command-substitution subshell.

The `satellite-lab/` scripts assumed a bridged libvirt `crc` network, which
does not exist on hosts running CRC with the MicroShift preset (QEMU user-mode
networking + vsock). The lab is adapted to attach the Satellite VM's first NIC
to the libvirt `default` network (NAT to host/upstream) and reach AAP/CRC
through the host's forwarded ports; the isolated `satlab` network still hosts
Satellite-owned DHCP/PXE for fleet provisioning. `00-network-setup.sh`,
`01-provision-satellite-vm.sh`, `satellite-vm.ks`, `02-satellite-installer.sh`,
`06-integrations.sh`, and the README architecture/teardown were updated.

**Validation:** manifest flow verified live (allocation found/created, export
job completed, signed Candlepin `manifest.zip` downloaded); `satlab` network
defined/started/autostarted alongside `default`; kickstart rendering verified
against the Vault's RHSM credentials; `test-dashboard.py`,
`test-cli-parsing.sh`, `bash -n`, and `shellcheck --severity=warning` all pass.

### 45. Keep the CRC VM reachable during boot recovery

Boot recovery failed on an already-running VM because two steps dropped the CRC
daemon's vsock SSH forward (port 2222), leaving the VM unreachable and failing
the disk-usage check: `state_boot` restarted `crc-daemon.service`
unconditionally, and `_start_crc_cluster` always ran `crc start` (which restarts
the daemon on a running VM). Now `state_boot` only restarts the daemon when the
VM is not running, `_start_crc_cluster` reuses a running, SSH-reachable VM
instead of restarting it, and the storage disk check retries the SSH probe to
ride out the brief forward lag after a genuine `crc start`.

**Validation:** `test/test-state-service.sh` (updated for the conditional
daemon restart), `test/test-crc-storage.sh`, `test/test-crc-create-stability.sh`,
`bash -n`, and `shellcheck --severity=warning` all pass; boot recovery service
installs and validates successfully on a running VM.

### 44. Preserve the credential Vault across uninstall/rebuild cycles

`aap-demo maintenance uninstall` no longer removes the `aap_demo` section from
the encrypted credential Vault (`~/.ansible/conf/env.yml`). The Vault and its
password file (`~/.ansible/conf/.vaultpass.txt`) are shared with other products
and projects, so uninstall now preserves them intact and a later
`create --full-demo` reuses the stored pull secret and tokens without
re-prompting. A new opt-in flag, `aap-demo maintenance uninstall --reconfigure`,
strips only the aap-demo entries (`aap_demo` and `ah_offline_token` keys) so
the next `create` starts fresh; the Vault files themselves are never deleted,
even when no aap-demo data remains. `aap_demo_vault_remove_managed` in
`includes/credential-vault.sh` no longer deletes an emptied Vault file, the
uninstall preview reports exactly which Vault content each mode keeps or
removes, and `--reconfigure` is rejected outside `maintenance uninstall`.

**Validation:** `test/test-credential-vault-migration.sh` and
`test/test-maintenance.sh` updated and passing — default uninstall leaves the
Vault untouched, `--reconfigure` strips only the aap-demo keys, the shared
password file is never modified, and `--reconfigure` is rejected outside
`maintenance uninstall`. `bash -n`, `shellcheck --severity=warning`, and
`test/test-cli-parsing.sh` all clean.

### 43. Modularize preset detection and dashboard/console handlers

`includes/preset.sh` is now the single source of truth for CRC preset
resolution (`aap_demo_detect_crc_preset`: env var → `~/.aap-demo/config` →
`crc config get preset` → `microshift` default) and for preset-derived domain
knowledge: `aap_demo_route_domain` (`apps-crc.testing` on OpenShift,
`apps.127.0.0.1.nip.io` on MicroShift) and
`aap_demo_microshift_kubeconfig_vm_path`. The duplicate detector in
`aap-demo.sh` was removed and `_detect_crc_preset` in `includes/infra-crc.sh`
delegates to the canonical helper. `aap-demo.sh`, `includes/crc-create.sh`,
`includes/addon-wire.sh`, and `includes/infra-crc.sh` consume the helpers
instead of hardcoding domains and VM paths.

`cmd_dashboard`, `cmd_console`, `_aap_demo_auto_console`, and
`_aap_demo_auto_dashboard` moved from `aap-demo.sh` into the new
`includes/cmd-dashboard.sh` module (double-source guarded), leaving the entry
point closer to parse-and-dispatch only.

**Validation:** `bash -n` and `shellcheck --severity=warning` clean on all
touched files; test-cli-parsing, test-full-demo, test-state-service,
test-dashboard-autostart, test-ovn-readiness, test-tier-select,
test-crc-create-stability, test-crc-storage, test-crc-pull-secret,
test-crc-daemon, test-crc-version-check, and test-dashboard.py all pass;
`aap-demo console --no-open` and `aap-demo dashboard --no-open` verified live
against the running OpenShift-preset cluster.

### 42. Add hardware-aware SNO/MicroShift tier selection

Added `scripts/aap-demo-tier-select.sh`, which inspects host vCPUs, RAM, and
root disk space and deploys Single Node OpenShift (`CRC_PRESET=openshift`,
>= 8 vCPUs / 16 GB RAM / 100 GB disk) or MicroShift (>= 2 vCPUs / 2 GB RAM /
10 GB disk). When both tiers are supported it shows an interactive menu with
specs, footprint, and UI availability; otherwise it falls back to MicroShift
with a warning or exits 1 listing the missing prerequisites. Supports
`--tier sno|microshift`, `--yes`, and `--dry-run`, color-coded output, and
distinct exit codes (0 success, 1 insufficient resources, 2 invalid input,
3 deploy failure).

**Validation:** `test/test-tier-select.sh` covers menu choices, invalid-input
retry, forced tiers, exact-minimum boundaries, fallback warning,
insufficient-resource error text, and dry-run; shellcheck clean; real dry-run
on a 16 vCPU / 125 GB host selects SNO.

### 41. Support the OpenShift preset with web console

`CRC_PRESET=openshift` is now an opt-in single-node OpenShift tier.
`includes/crc-create.sh` selects and persists the preset, uses the
CRC-generated kubeconfig and `apps-crc.testing` domain on OpenShift, and skips
MicroShift-only steps (nip.io baseDomain rewrite, CoreDNS patch,
metrics-server, inotify sysctls). New `aap-demo console [--no-open]` command
prints/opens the OpenShift web console and is auto-opened after
create/start/restart/full-demo on the OpenShift preset
(`AAP_DEMO_CONSOLE_AUTOOPEN=false` disables). `_wait_for_ovn_ready` handles
OpenShift's `ovnkube-control-plane` topology (no `ovnkube-master` daemonset).
ADR-020 is updated to partially accepted (opt-in only).

**Validation:** live OpenShift-preset cluster created and AAP operator CSV
reached Succeeded; `test/test-ovn-readiness.sh` covers both OVN topologies;
`aap-demo console --no-open` prints the console URL and masked credentials.

### 40. Restore latest CRC state on boot and auto-open the dashboard

The Linux boot service now resumes the latest CRC disks, settings, credentials
and demo configuration in place at boot instead of restoring an older
checkpoint: `state_boot` restarts the CRC daemon, starts the cluster and the
dashboard HTTP server before login, and warns about (then clears) a stale
shutdown-pending marker. The browser opens at graphical login via
`~/.config/autostart/aap-demo-dashboard.desktop`, installed on the first
create/start/restart. `create --full-demo` installs boot recovery and fails if
recovery installation or dashboard startup fails. Windows gains a native
dashboard command, `status --json`, and dashboard auto-open after login-time
state restore; pre-login recovery remains Linux-only.

**Validation:** test-state-service, test-dashboard-autostart, test-full-demo,
test-windows-platform (292 checks), test-windows-dashboard, and
test-dashboard.py pass.

### 39. Gate CI on clean Python dependencies and core smoke tests

Added a gating `python-cli-smoke` job to the existing lint workflow. It sets
up the tested Python 3.11 runtime, installs the root Python manifest and declared
Ansible collections into the job environment, checks dependency consistency,
imports, and Ansible CLI startup, then runs isolated Vault, Fleet, RHC, CLI,
secret-handling, and dashboard tests. Each failure stops the job. The new job
does not use live credentials, enroll systems, or require a cluster.

**Validation:** Executed the job's dependency installation, collection
installation, checks, and exact test command sequence in a disposable Python
3.11 virtual environment. Both RHC tests and all 24 dashboard tests passed.
Workflow YAML parsing and `git diff --check` passed.

The existing `ansible-lint` job remains advisory pending a separate cleanup of
its current baseline.

### 38. Declare core Python dependencies for manual setup

Added a root `requirements.txt` declaring `ansible-core>=2.16,<3`,
`PyYAML>=6.0.1,<7`, and `kubernetes>=28.0.0`. These provide the Ansible CLI/Vault
tools, YAML credential handling, and the Kubernetes client without installing the
full optional Ansible distribution. Collections remain in `requirements.yml`.

README and full documentation describe Python 3.11 virtual-environment setup,
separate collection installation, dependency checks, and shell activation.
`.venv/` is ignored by Git. APME's addon-managed environment, dashboard npm
dependencies, and system prerequisites remain separate and unchanged. The
manifest declares compatibility ranges, not an exact dependency lock.
Validation exposed stable `ansible-core` 2.21.5 failing CLI startup under the
host's Python 3.15, so the setup explicitly uses the Python 3.11 CI baseline
rather than claiming pip resolution guarantees interpreter compatibility.

**Validation:** A disposable Python 3.11 environment resolved and installed the
manifest successfully (`ansible-core` 2.19.14). `pip check`, PyYAML/Kubernetes
imports, all three Ansible CLI startup checks, and the existing Vault migration
test passed. The temporary environments were removed; system packages and the
shared credential store were not changed.

### 37. Add explicit Red Hat connection for Fleet systems

**Type:** Feature / explicit opt-in system enrollment

`aap-demo fleet rhc-connect` enrolls running Fleet VMs with retained Vault CDN
credentials, using SSH stdin and interactive PTYs instead of password arguments.
It connects RHSM, Insights reporting, and Remote Host Configuration, reuses
complete enrollment, and explicitly verifies all three components. RHC's
zero-exit/partial-Insights case is handled with `insights-client --register`;
failures remain failures until final connection status verifies.

Enrollment is manual only, not triggered by normal lifecycle operations.
CRC is explicitly deferred because its OSTree appliance lacks RHC/Insights
packages; no host/cluster package layering is attempted. Documentation explains
reporting/remote-management consent and the distinction between account-linked
system inventory and individual demo-user tracking.

Credentials remain in the shared encrypted Vault. They are supplied to RHC's
interactive prompts over encrypted SSH stdin, not command-line arguments,
plaintext credential files, or printed authentication output. Enrollment has
bounded timeouts, reaps its PTY child process, skips stopped nodes, and returns
failure when any running node cannot be verified. If RHSM and remote management
are already connected, only incomplete Insights enrollment is retried.

**Validation:** All three existing Fleet VMs were enrolled and verified as
connected to RHSM, Insights, and Remote Host Configuration. Insights reports
were uploaded, and three distinct RHSM system identities were confirmed without
printing identifiers or credentials. A subsequent command run recognized all
three as already connected. Seven Python tests and a focused shell test cover
interactive credential delivery, secret non-disclosure, timeout cleanup,
partial registration, idempotency, stopped-node exclusion, and failure
propagation. CLI parsing, completion, secret-handling, syntax, and ShellCheck
checks passed. CRC remains unregistered and unchanged, as explicitly deferred.

**Files:** `scripts/fleet-rhc-connect.py`, `includes/fleet-rhc.sh`, `aap-demo.sh`,
`scripts/aap-demo-completion.bash`, `test/test-fleet-rhc.py`,
`test/test-fleet-rhc.sh`, `test/test-cli-parsing.sh`,
`test/test-bash-completion.sh`, `README.md`, `docs/FULL-README.md`.

### 36. Exchange Fleet public keys and reconcile full-stack hosts

Each Fleet admin now has a unique, retained Ed25519 key; only public keys are
exchanged. Managed SSH aliases select the correct gateway/forwarded port and pin
host keys collected over the bootstrap connection. Managed hosts blocks contain
IP, FQDN, and shortname entries for Fleet, development host, cluster machines,
and application routes. Localhost, IPv6, and unmanaged entries are preserved;
ambiguous names, malformed markers, and failed discovery fail explicitly.
Lifecycle and registration reconcile additions/removals without VM restarts.

Admin sudo now uses `admin     ALL=(ALL)       ALL`, validated by `visudo`, and
admin is removed from `wheel`. The shared AAP credential and inventory use the
existing `ansible` bootstrap account, preserving unattended automation without
copying per-node admin passwords into inventory variables. Only Fleet VMs are
configuration targets; cluster/host configuration is not changed.

Fleet FQDNs use `fleet.aap-demo.test` by default. Because the VMs retain isolated
QEMU networks, their hosts entries share the development host's gateway address;
SSH aliases select each forwarded port. This does not provide unique guest
addresses or direct connectivity for arbitrary protocols. Cluster machine
entries retain discovered internal addresses, and Kubernetes services/pods
continue using cluster DNS. Host-address or route changes require a subsequent
reconciliation; no background hosts watcher is installed.

Existing private keys are preserved, and missing public-key files are recovered
from their matching private keys. Managed hosts and authorized-key blocks
preserve unrelated entries while removing stale managed records. Fleet
add/start reconciles access for all running nodes before exchanging public keys.
Unchanged sshd configuration no longer triggers unnecessary daemon reloads.

**Validation:** All nine SSH paths across the three running nodes succeeded with
distinct admin key fingerprints and strict host verification. Passwordless admin
sudo was rejected, hosts names resolved, application ingress returned HTTP 200,
and AAP ping succeeded using the updated bootstrap credential. Focused tests
cover managed-block preservation, stale-node removal, discovery failure, and
SSH key collection without consuming inventory-loop input.
Both shortname and FQDN SSH paths passed, real admin passwords authorized sudo
on all three nodes, and repeated live reconciliation preserved hosts files,
public keys, and authorized-key contents. Mocked lifecycle tests cover add,
start, and removal without deleting or rebuilding live VMs.

### 35. Reconcile Fleet inventory and expose secure node access

Fleet now provisions and reconciles an `admin` account with a unique Vault-backed
password and the managed SSH key, including existing nodes without a rebuild.
Interactive `status --show-secrets` displays each node's host SSH endpoint,
guest IP, username, and password. Default JSON/dashboard inventory omits passwords.

AAP registration updates existing Fleet hosts and machine credentials instead
of skipping them, and fails when its verification ping fails. Product Demos
installation and addon wiring reconcile existing Fleet nodes into AAP.

The dashboard Routes panel includes per-node SSH links to a localhost browser
terminal using pinned local xterm assets and a server-side SSH PTY. Same-origin
and session checks protect terminal creation/input/output; private keys and login
passwords are not sent to the browser. Sessions are bounded and expired/closed
on disconnect, inactivity, or dashboard restart.

**Validation:** All three existing nodes accepted admin password SSH and AAP
ad-hoc ping succeeded. Interactive status was checked without printing passwords.
Browser SSH executed `whoami` and `hostname` as admin. Isolated Fleet, dashboard,
inventory, CLI, and shell lint checks cover reconciliation and redaction.

### 34. Add validated Automation Hub token setup and four-day cron

**Type:** Feature / reliability

The shared password defaults to `~/.ansible/conf/.vaultpass.txt`. Existing
password contents are preserved across setup, token updates, and uninstall;
an empty existing password file is rejected rather than overwritten. New
password files are created exclusively to avoid overwriting another product's
concurrent creation. Missing passwords for existing encrypted Vaults remain
an explicit recovery error.

`aap-demo credentials keepalive setup` now validates an existing Hub token before
prompting, stores replacements as `ah_offline_token` in the shared encrypted
Vault, and installs an idempotent `0 0 */4 * *` user cron job. Older
`aap_demo.galaxy.offline_token` credentials remain readable. Unrelated Vault
secrets and cron jobs are preserved.

SSO validation requires HTTP 200 and a nonempty JSON `access_token`. Rejected
tokens are securely re-prompted; network, server, malformed-response, and Vault
decryption failures stop without substituting credentials. Cron reads the token
dynamically and sends it over stdin, keeping it out of process arguments,
crontabs, and logs. The existing daily scheduler remains available.

**Validation:** Isolated token-authentication, keepalive/cron, Vault migration,
credential cleanup, secret-handling, and shell-completion tests cover the new
flow. Real user credentials and crontabs are not used by these tests.

### 33. Recover a missing OpenShift pull secret automatically

**Type:** Failure fix / feature

**Problem:** Complete uninstall correctly removed the managed pull secret, but a
later `aap-demo create` stopped before CRC startup even when the encrypted Vault
still contained a valid Red Hat Customer Portal offline token.

**Synopsis:** Added secure pull-secret recovery using Red Hat's official APIs.
The offline token is exchanged with the `rhsm-api` OAuth client, the resulting
short-lived bearer token is used to generate the OpenShift pull secret, and the
validated Docker authentication document is written directly to encrypted
Vault storage. The workflow corresponds to Red Hat Solution
[4844461](https://access.redhat.com/solutions/4844461).

**Implementation / patch steps:**

1. Add `aap_demo_pull_secret_fetch_redhat` to the credential Vault abstraction.
2. Keep the offline token, bearer token, and pull secret out of process
   arguments through stdin and the shared secure curl wrapper.
3. Require a non-empty JSON `auths` object before accepting the API response.
4. Save the result as `aap_demo.redhat.pull_secret` in the encrypted Vault.
5. Make CRC creation attempt recovery before reporting that the pull secret is
   unavailable.
6. Add `test/test-pull-secret-recovery.sh` for success and invalid-response
   behavior.

**Validation:** The live Red Hat API flow returned HTTP 200 with a Docker
authentication document; no secret value was printed. Mocked recovery tests,
credential tests, and CRC pull-secret tests passed.

### 32. Harden path portability and repeat-run convergence

**Type:** Bug fix / reliability

**Problem:** `AAP_DEMO_DIR` and `AAP_DEMO_CONFIG` were supported by some core
paths, but CRC settings, Fleet, AO, portal, cache, token, and generated-state
paths could still bypass them and write to `~/.aap-demo`. Namespace creation
also ignored every error, not only the harmless already-existing case, and the
operator pull secret was deleted before being recreated.

**Synopsis:** Standardized managed state and config overrides across Bash core
and addon processes. Converted namespace and operator pull-secret creation to
repeatable `kubectl create --dry-run=client -o yaml | kubectl apply -f -`
convergence so reruns do not create a secret gap and real API failures surface.

**Implementation / patch steps:**

1. Export `AAP_DEMO_DIR`, `AAP_DEMO_KUBECONFIG`, `AAP_DEMO_CONFIG`, and
   `AAP_DEMO_CONFIG_FILE` to child addon processes.
2. Route CRC preferences, Fleet disks/images, AO state, portal/cache state,
   Automation Hub files, CA material, and generated addon files through the
   configured state directory.
3. Route all persistent setting reads/writes through the configured config path.
4. Replace ignored namespace-create failures with dry-run/apply convergence.
5. Apply the operator pull secret atomically instead of delete-then-create.
6. Reject unknown portal host/cluster architectures instead of silently using
   the x86 image profile.
7. Route Fleet AAP Basic authentication through the shared secure curl wrapper
   and propagate HTTP failures.
8. Add `test/test-portability-contract.sh` and document the supported
   repeat-run, path, platform, architecture, namespace, and CI behavior.

**Validation:** Bash syntax and affected CRC, Fleet, portal, AO, authentication,
and reliability tests passed. The portability contract test verifies inherited
custom paths and rejects namespace creation that hides API failures.

### 1. Add safe runtime maintenance

**Type:** Feature

**Problem:** Long-running CRC environments accumulated exited CRI-O containers,
unused images, package metadata, and old journal data. Users had no supported way
to preview or reclaim that space.

**Synopsis:** Added read-only maintenance reporting and an explicit apply mode.
The operation avoids running containers, active images, namespaces, PVCs, AAP
resources, and the optional local image cache.

**Implementation / patch steps:**

1. Add `includes/maintenance.sh` with `cmd_maintenance`, `disk_snapshot`, and
   `print_report`.
2. Make `aap-demo maintenance` preview reclaimable data without mutation.
3. Make `aap-demo maintenance --apply` remove exited CRI-O containers, prune
   unused images, clear DNF metadata, vacuum journals older than seven days, and
   run filesystem trim.
4. Route maintenance through the shared mutation lock in
   `includes/operation-lock.sh`.
5. Add Bash, Zsh, and PowerShell command/help surfaces.
6. Add `test/test-maintenance.sh` for preview, apply, safety, and failure paths.

**Primary files:** `includes/maintenance.sh`, `aap-demo.sh`,
`powershell/native/Private/Commands.ps1`, `scripts/aap-demo-completion.bash`,
`scripts/aap-demo-completion.zsh`, `test/test-maintenance.sh`.

**Validation:** Mocked maintenance tests passed. A live cleanup completed without
removing running workloads and reported the actual reclaimed space.

### 2. Add complete environment uninstall

**Type:** Feature

**Problem:** Removing the launcher did not remove CRC, Fleet disks, caches,
generated state, shell integration, or host recovery services.

**Synopsis:** Added a complete, fail-closed uninstall under the maintenance
command while preserving the source checkout, shared tools, and unrelated data
in the encrypted credential Vault.

**Implementation / patch steps:**

1. Add `aap-demo maintenance uninstall` as a non-destructive preview.
2. Add `aap-demo maintenance uninstall --apply` for actual removal.
3. Require the literal confirmation `UNINSTALL` interactively, or
   `AAP_DEMO_UNINSTALL_CONFIRM=UNINSTALL` for unattended execution.
4. Stop the dashboard and remove CRC/MicroShift, Fleet VMs and images, CRC
   caches, generated state, persistent image storage, temporary swap, local CA
   trust, MCP registration, shell blocks, symlinks, completions, generated
   reports, and temporary logs.
5. Validate every resolved deletion path before removing it.
6. Stop if CRC deletion fails rather than deleting the remaining host state and
   creating a partially successful result.
7. Remove Linux/macOS recovery services, configuration, and retained backups.
8. Remove the `aap_demo` Vault namespace while preserving unrelated keys; remove
   the Vault and password file when no unrelated content remains.
9. Delete `~/.aap-demo` rather than recreating an empty state directory.
10. Preserve the repository, shared tools/packages, unrelated Vault data, and
    libvirt membership.
11. Remove only installer-owned shell blocks.

**Primary files:** `includes/maintenance.sh`, `install.sh`, `aap-demo.sh`,
`powershell/native/Private/Commands.ps1`, `test/test-maintenance.sh`.

**Validation:** Mocked end-to-end uninstall tests passed, including recovery
service/backups and Vault namespace removal. The workflow preserves the source
checkout and unrelated encrypted credentials.

### 3. Preserve 100 GiB for container images

**Type:** Failure fix

**Problem:** A 100 GiB CRC disk with 70 GiB assigned to persistent volumes left
only about 29 GiB for the root filesystem and container images, causing image
pull and pod-eviction failures.

**Synopsis:** Changed capacity planning so fresh environments preserve at least
100 GiB for root and container-image storage.

**Implementation / patch steps:**

1. Raise the fresh default CRC disk to 180 GiB while retaining the 70 GiB LVMS
   persistent-volume allocation.
2. Replace interactive disk choices with 180, 220, 270, and 320 GiB.
3. Clamp undersized saved values during fresh creation.
4. Add addon-aware recommendations so larger addon selections receive a larger
   planning warning.
5. Raise the optional persistent CRI-O image-store default and minimum to
   100 GiB.
6. Apply the same capacity rules to Bash and PowerShell.
7. Update the storage model, status text, dashboard guidance, ADRs, and tests.

**Primary files:** `config/storage-capacity.json`,
`includes/storage-capacity.sh`, `includes/crc-create.sh`,
`includes/persistent-crio-store.sh`,
`powershell/native/Private/Create.ps1`, `test/test-storage-capacity.sh`,
`test/test-persistent-crio-store.sh`.

**Validation:** Storage-capacity and persistent-store tests passed. A real fresh
creation used the new disk plan and completed MicroShift setup.

### 4. Grow an existing CRC disk at the 90 percent threshold

**Type:** Feature

**Problem:** Capacity recommendations protected new VMs but did not recover an
existing CRC filesystem that later became full.

**Synopsis:** Added supported, retryable disk growth during `aap-demo start`.
When `/var` reaches 90 percent utilization, the tool adds 20 percent capacity
after verifying host space and stopping CRC gracefully.

**Implementation / patch steps:**

1. Add `includes/crc-storage.sh`.
2. Read `/var` capacity from inside CRC and validate all numeric fields.
3. Trigger only at an exact usage threshold of at least 90 percent, unless a
   previous resize is pending.
4. Derive the current disk allocation from CRC machine metadata.
5. Round a 20 percent increase up to whole GiB and verify sufficient host space.
6. Persist both `CRC_DISK` and a private pending-resize marker before restart.
7. Stop CRC without force, update `crc config set disk-size`, restart, and verify
   both disk metadata and guest filesystem growth.
8. Keep the pending marker when interrupted or incomplete so the next start can
   retry safely.
9. Implement equivalent checks in PowerShell.

**Primary files:** `includes/crc-storage.sh`, `aap-demo.sh`,
`powershell/native/Private/Start.ps1`, `test/test-crc-storage.sh`.

**Validation:** Tests cover the exact 90 percent threshold, 20 percent rounded
growth, host-capacity rejection, saved settings, interruption, and retry.

### 5. Add one-command full-demo provisioning

**Type:** Feature

**Problem:** Building the complete demonstration required many manually ordered
commands and made interruption or rerun behavior difficult to reason about.

**Synopsis:** Added `aap-demo create --full-demo` as a fail-fast, idempotent
orchestrator.

**Implementation / patch steps:**

1. Add `cmd_full_demo` to `aap-demo.sh`.
2. Preflight Fleet/Customer Portal credentials before expensive mutations and
   launch the existing secure `fleet auth` configuration when they are missing
   or invalid in an interactive run.
3. Reuse a running cluster or create CRC/MicroShift with addon-aware sizing.
4. Deploy AAP without the old implicit AO shortcut.
5. Configure Private Automation Hub and enable offline-token keepalive.
6. Enable Ollama and Automation Orchestrator with Ollama as the provider.
7. Enable Fleet, create only the number of RHEL 9 nodes needed to reach three,
   start preserved nodes, and register them in AAP.
8. Enable Product Demos after licensing is available.
9. Run final strict addon wiring, regenerate system information, release the
   mutation lock, and then launch the dashboard.
10. Support `--no-open`.
11. Make PowerShell reject this Fleet-dependent mode with a clear platform
    message rather than partially executing it.
12. Keep `QUIET=true` runs noninteractive and fail with a setup command instead
    of attempting to read credentials.

**Primary files:** `aap-demo.sh`, `test/test-full-demo.sh`,
`scripts/aap-demo-completion.bash`, `scripts/aap-demo-completion.zsh`,
`powershell/aap-demo.ps1`.

**Validation:** Ordering and rerun tests passed. Live execution successfully
created AAP, three Fleet nodes, addon wiring, and the dashboard.

### 6. License AAP before Product Demos

**Type:** Failure fix

**Problem:** Product Demos attempted to launch jobs before AAP had an attached
subscription and failed with “AAP does not have a registered subscription.”

**Synopsis:** Reordered full-demo so Fleet registration performs automatic
subscription attachment before Product Demos are enabled.

**Implementation / patch steps:**

1. Keep setup-pah, token keepalive, Ollama, and AO before Fleet.
2. Run `fleet start` and `fleet register` before `enable product-demos`.
3. Treat Fleet registration and licensing failure as fatal.
4. Keep the final strict `wire` after Product Demos so all integrations converge.
5. Encode the exact order in `test/test-full-demo.sh`.

**Primary files:** `aap-demo.sh`, `test/test-full-demo.sh`,
`addons/product-demos-base/README.md`.

**Validation:** Full-demo ordering tests passed. Product Demos could proceed
after the live subscription was attached.

### 7. Automatically select and attach an entitled subscription

**Type:** Error-handling fix

**Problem:** Fleet registration stopped when the Red Hat account returned
multiple matching AAP subscriptions.

**Synopsis:** Made subscription selection deterministic and user-correctable:
reuse a saved valid ID, otherwise choose the first entitled subscription.

**Implementation / patch steps:**

1. Request subscriptions from AAP's credential-scoped
   `/config/subscriptions/` endpoint using the Customer Portal credentials.
2. Validate that the response is non-empty JSON and surface returned API errors.
3. Prefer `aap_demo.redhat.aap_subscription_id` when it still appears in the
   response.
4. Otherwise select the first entry containing a `subscription_id`.
5. Save the selected ID in the encrypted Vault.
6. POST only that ID to `/config/attach/`.
7. Verify attachment success and return a nonzero result on API failure.
8. Store the non-secret display name separately for status/dashboard use.

**Primary files:** `addons/fleet/fleet-aap.sh`,
`includes/credential-vault.sh`, `test/test-fleet-subscription.sh`,
`docs/adr/026-fleet-addon.md`.

**Validation:** Tests passed for first-entitlement selection, saved-ID reuse,
missing APIs, and persistence. Live AAP attached “Red Hat Developer Subscription
for Individuals.”

### 8. Display the attached AAP subscription

**Type:** Feature

**Problem:** Automatic licensing succeeded but users could not see which
subscription was selected.

**Synopsis:** Added the selected non-secret subscription name to shared system
inventory, generated system information, and the dashboard OS/platform line.

**Implementation / patch steps:**

1. Persist the display name to
   `~/.aap-demo/fleet/aap_subscription_name` using an atomic private temporary
   file.
2. Add `host.aap_subscription` to `includes/system-inventory.sh`.
3. Render it in `dashboard/static/app.js`.
4. Include it in generated system documentation.
5. Keep the subscription ID encrypted and never expose it as the display value.

**Primary files:** `addons/fleet/fleet-aap.sh`,
`includes/system-inventory.sh`, `includes/system-info-document.sh`,
`dashboard/static/app.js`, `test/test-dashboard.py`.

**Validation:** Fleet subscription and dashboard tests passed; live inventory
showed the attached subscription name.

### 9. Repair modern CRC daemon lifecycle handling

**Type:** Failure fix

**Problem:** CRC 2.64 failed with connection resets/refusals because the code
checked the obsolete `~/.crc/crc-http.sock`, while modern CRC uses
`~/.crc/sockets/crc-http.sock` and systemd user socket activation. An unmanaged
daemon could also hold the vsock.

**Synopsis:** Replaced unmanaged daemon startup with systemd-aware recovery and
API readiness checks.

**Implementation / patch steps:**

1. Add `_crc_daemon_api_ready`, `_crc_stop_unmanaged_daemons`, and
   `_crc_daemon_ensure` to `includes/crc-create.sh`.
2. Recognize the current CRC socket directory.
3. Detect systemd user units `crc-daemon.service`, `crc-http.socket`, and
   `crc-vsock.socket`.
4. Find stale unmanaged daemon PIDs precisely and terminate only those exact
   processes.
5. Reset failed units, restart socket activation, and wait for the daemon API.
6. Fail with concrete diagnostics if the API never becomes ready.
7. Do not launch a competing manual `crc daemon` when managed units exist.

**Primary files:** `includes/crc-create.sh`, `test/test-crc-daemon.sh`.

**Validation:** CRC daemon tests passed. The live orphan process was removed,
all user units became active, and real cluster creation proceeded.

### 10. Hand CRC a secure real pull-secret file

**Type:** Failure fix

**Problem:** CRC 2.64 does not interpret `--pull-secret-file -` as stdin and
failed noninteractively with “cannot ask for secret, crc not launched by a
terminal.”

**Synopsis:** Added a runtime-only, mode-0600 pull-secret file for CRC start.

**Implementation / patch steps:**

1. Read the pull secret from the encrypted credential Vault.
2. Create a uniquely named file under the user's runtime directory with
   restrictive permissions.
3. Pass the actual path to `crc start --pull-secret-file`.
4. Register cleanup for normal exit and HUP, INT, and TERM.
5. Never retain the temporary file under `~/.aap-demo`.
6. Preserve the existing retry and diagnostic behavior without printing the
   secret.

**Primary files:** `includes/crc-create.sh`,
`includes/credential-vault.sh`, `test/test-crc-pull-secret.sh`.

**Validation:** Pull-secret security tests passed. A real noninteractive create
completed and no temporary pull-secret file remained.

### 11. Consolidate retained credentials in one encrypted Vault

**Type:** Security fix

**Problem:** Credential state was split across legacy Vault names and plaintext
files, making backup, lookup, and secret hygiene inconsistent.

**Synopsis:** Standardized retained credentials under `aap_demo` in encrypted
`~/.ansible/conf/env.yml`, protected by
`~/.ansible/conf/.vaultpass.txt`.

**Implementation / patch steps:**

1. Update `includes/credential-vault.sh` to use the standard paths.
2. Create the directory as mode 0700 and both files as mode 0600.
3. Generate a strong Vault password when no password file exists.
4. Preserve unrelated YAML already stored in `env.yml`.
5. Migrate legacy `env-aap-demo.yml`, MicroShift-named Vaults, and supported
   plaintext credential files atomically.
6. Store values under namespaced keys including:
   - `aap_demo.redhat.offline_token`
   - `aap_demo.redhat.cdn_username`
   - `aap_demo.redhat.cdn_password`
   - `aap_demo.redhat.account_number`
   - `aap_demo.redhat.aap_subscription_id`
   - `aap_demo.galaxy.offline_token`
   - `aap_demo.redhat.pull_secret`
   - `aap_demo.ao.initial_admin_password`
7. Remove managed plaintext pull-secret and AO password files after successful
   import.
8. Extend `.gitignore` for local Vault/password/export paths.

**Primary files:** `includes/credential-vault.sh`,
`addons/ao/lib/admin-password.sh`, `.gitignore`,
`test/test-credential-vault-migration.sh`.

**Validation:** Migration tests passed. Live Vault entries decrypted correctly,
permissions were verified, and no managed plaintext credential remnants remained
under `~/.aap-demo`.

### 12. Hide credentials from normal status and generated output

**Type:** Security fix

**Problem:** Bash and PowerShell status/watch/deploy paths printed AAP and addon
passwords to ordinary terminal output, logs, and redirected output.

**Synopsis:** Made normal status secret-free and added an explicit,
interactive-only credential display.

**Implementation / patch steps:**

1. Remove password values from normal `status`, watch, deploy completion, AO,
   Portal, and PowerShell output.
2. Display a consistent “Credentials: hidden” message with the reveal command.
3. Add `aap-demo status --show-secrets`.
4. Require both stdin and stdout to be terminals for secret display.
5. Reject redirected or piped secret output.
6. Keep generated system information redacted by default.
7. Direct automation to Kubernetes Secrets rather than parsing human status
   output.
8. Update help, completion, skills, quickstarts, addon docs, and ADR language.

**Primary files:** `aap-demo.sh`, `scripts/watch-aap.sh`,
`powershell/native/Private/Status.ps1`,
`powershell/native/Private/Watch.ps1`, documentation and skill files,
`test/test-secret-handling.sh`.

**Validation:** Secret-handling tests passed. Normal status no longer displays
passwords, while interactive `--show-secrets` retrieves the expected credentials.

### 13. Keep secrets and payloads out of child-process arguments

**Type:** Security fix

**Problem:** AO, OPA, Portal, Product Demos, and Fleet paths passed Basic auth,
authorization headers, passwords, tokens, or JSON bodies in process arguments
visible through process inspection.

**Synopsis:** Added a secure curl wrapper and inherited-file-descriptor patterns.

**Implementation / patch steps:**

1. Add `includes/secure-curl.sh`.
2. Intercept sensitive curl options and move their values into protected
   configuration or file-descriptor input.
3. Pass AO tokens/passwords to Python through inherited descriptors rather than
   command arguments.
4. Pipe JSON request bodies through stdin or descriptors.
5. Update AO, OPA, Portal, Product Demos, Fleet, and MCP/setup paths to use the
   shared secure behavior.
6. Preserve response and exit-code semantics so errors remain visible.
7. Add process-argument inspection tests for auth values and payloads.

**Primary files:** `includes/secure-curl.sh`, `addons/ao/deploy.sh`,
`addons/ao/scripts/import-demos.py`,
`addons/ao/scripts/provision-aap-demos.py`, `addons/fleet/fleet-aap.sh`,
`addons/portal/deploy.sh`, `addons/product-demos-base/lib.sh`,
`test/test-secret-handling.sh`.

**Validation:** Security tests confirmed credentials and request bodies were
absent from child argv.

### 14. Correct secure curl stdin body forwarding

**Type:** Bug fix

**Problem:** The first secure wrapper treated `--data-binary @-` as the literal
body `@-`, so AAP received an invalid subscription request.

**Synopsis:** Made the wrapper consume stdin and forward the actual body securely.

**Implementation / patch steps:**

1. Detect `--data`, `--data-raw`, or `--data-binary` values that equal `@-`.
2. Read the original caller's stdin before launching the child curl.
3. Place the captured body in protected descriptor/config input.
4. Preserve binary/body bytes and curl's original response code.
5. Extend tests to inspect both argv secrecy and the body received by a mock
   endpoint.

**Primary files:** `includes/secure-curl.sh`,
`test/test-secret-handling.sh`, `addons/fleet/fleet-aap.sh`.

**Validation:** The focused stdin-body test passed. Live subscription attachment
then succeeded.

### 15. Keep Customer Portal and Automation Hub tokens separate

**Type:** Bug fix

**Problem:** Two different Red Hat offline tokens were treated as potentially
interchangeable. A Customer Portal token could be accepted for a Private
Automation Hub flow and fail later with HTTP 400.

**Synopsis:** Enforced separate sources, OAuth validation, storage keys, and
purposes for the two token types.

**Implementation / patch steps:**

1. Use the Customer Portal token from
   `https://access.redhat.com/management/api` with OAuth client `rhsm-api`.
2. Use the Automation Hub token from
   `https://console.redhat.com/ansible/automation-hub/token` with OAuth client
   `cloud-services`.
3. Store them as `aap_demo.redhat.offline_token` and
   `aap_demo.galaxy.offline_token`, respectively.
4. Validate an Automation Hub token before configuring PAH remotes.
5. Delete a rejected Hub token from the Vault so the next run prompts for the
   correct value.
6. Never copy or reuse one token as the other.
7. Update help and authentication documentation with both URLs and purposes.

**Primary files:** `includes/galaxy-auth.sh`,
`addons/setup-pah/deploy.sh`, `includes/credential-vault.sh`,
`docs/collection-authentication.md`, `test/test-galaxy-auth.sh`.

**Validation:** Token-separation and rejection tests passed. The rejected live
Hub token was removed while the valid Customer Portal token remained usable.

### 16. Make Vault deletion fail safely

**Type:** Error-handling fix

**Problem:** Deleting an invalid stored token could silently fail because
`aap_demo_vault_delete` did not initialize validated Vault/Python tools and did
not check the YAML update result.

**Synopsis:** Made Vault deletion use the same validated toolchain and atomic
error handling as Vault reads and writes.

**Implementation / patch steps:**

1. Call `_aap_demo_vault_require_tools` before decrypt/update operations.
2. Check the Python/YAML transformation exit status.
3. Write through a protected temporary file.
4. Replace the encrypted Vault only after transformation and re-encryption both
   succeed.
5. Return nonzero and preserve the original Vault on any failure.

**Primary files:** `includes/credential-vault.sh`,
`test/test-credential-vault-migration.sh`, `test/test-galaxy-auth.sh`.

**Validation:** Vault deletion and invalid-Hub-token cleanup tests passed.

### 17. Preserve Vault ownership during root state restore

**Type:** Failure fix

**Problem:** The root-owned backup service restored
`~/.ansible/conf` as `root:root` mode 0700. The user could no longer read the
Vault and full-demo reported credentials as unconfigured.

**Synopsis:** Preserved the installing user's ownership and required private modes
during backup and restore.

**Implementation / patch steps:**

1. Record the managed user and home ownership in the state-service configuration.
2. Avoid applying root staging-directory ownership to the restored user
   directory.
3. Restore the Vault directory and files with the intended user's UID/GID.
4. Reassert directory mode 0700 and file mode 0600.
5. Update the installed root helper as part of service installation.
6. Add regression assertions for ownership and permissions.

**Primary files:** `scripts/aap-demo-state.sh`,
`powershell/native/Private/StateService.ps1`,
`test/test-state-service.sh`.

**Validation:** Ownership regression tests passed. The live directory was
repaired and Vault/Fleet authentication worked again.

### 18. Survive broken executables in an active virtual environment

**Type:** Failure fix

**Problem:** An activated project `.venv` shadowed working host tools with a
Python interpreter lacking PyYAML and a broken `ansible-vault` executable.

**Synopsis:** Credential handling now validates tool candidates instead of
blindly trusting the first PATH match.

**Implementation / patch steps:**

1. Enumerate candidate Python interpreters.
2. Select the first interpreter that can import the required YAML module.
3. Enumerate candidate `ansible-vault` executables.
4. Probe each candidate before use and skip broken shadow executables.
5. Cache only a verified pair for the current process.
6. Return an explicit dependency error if no working tools exist.
7. Add test fixtures that prepend intentionally broken executables to PATH.

**Primary files:** `includes/credential-vault.sh`,
`test/test-credential-vault-migration.sh`.

**Validation:** Broken-shadow tests passed. `aap-demo fleet auth status` worked
inside the active `.venv`.

### 19. Add offline-token keepalive

**Type:** Feature

**Problem:** Red Hat offline tokens can expire after extended non-use, causing
future demo setup to fail unexpectedly.

**Synopsis:** Added an opt-in daily validation scheduler for Linux and macOS.

**Implementation / patch steps:**

1. Add `scripts/aap-demo-token-keepalive.sh`.
2. Add CLI actions:
   - `aap-demo credentials keepalive enable`
   - `aap-demo credentials keepalive status`
   - `aap-demo credentials keepalive run`
   - `aap-demo credentials keepalive disable`
3. Install a persistent systemd user timer on Linux.
4. Install a LaunchAgent on macOS.
5. Read tokens from the encrypted Vault on every run.
6. Exchange and immediately discard short-lived access tokens.
7. Log only provider, timestamp, return code, and safe status.
8. Notify for rejected credentials while treating transient network failures as
   retryable.
9. Remove scheduler artifacts during complete uninstall while preserving the
   Vault.

**Primary files:** `scripts/aap-demo-token-keepalive.sh`, `aap-demo.sh`,
`includes/maintenance.sh`, `test/test-token-keepalive.sh`.

**Validation:** Keepalive tests passed. Live execution reported the Customer
Portal token as valid and safely skipped an unconfigured Hub token.

### 20. Fix nested command parsing

**Type:** Bug fix

**Problem:** Nested words such as `credentials keepalive status`, `enable`, and
`disable` could be interpreted as top-level commands during global argument
parsing.

**Synopsis:** Scoped parsing so nested command arguments remain attached to their
parent command.

**Implementation / patch steps:**

1. Determine the top-level command before interpreting nested action words.
2. Preserve `status`, `enable`, `disable`, and Fleet/auth actions in
   `EXTRA_ARGS`.
3. Validate flags only for the command that owns them.
4. Add parser regression cases for keepalive and Fleet nested commands.

**Primary files:** `aap-demo.sh`, `test/test-cli-parsing.sh`,
`test/test-core-commands.sh`.

**Validation:** CLI parser tests passed for top-level and nested command forms.

### 21. Add contextual shell completion

**Type:** Feature

**Problem:** The existing Bash completion did not understand most commands,
addons, nested actions, or option values.

**Synopsis:** Replaced static completion with context-aware Bash completion and
updated Zsh coverage.

**Implementation / patch steps:**

1. Complete top-level commands and aliases.
2. Complete addon names for enable/disable.
3. Complete Fleet, credential keepalive, maintenance, and service subcommands.
4. Complete command-specific options including contexts, branches, paths, and
   images.
5. Keep completion side-effect free and tolerant of partially typed input.
6. Install it under
   `~/.local/share/bash-completion/completions/aap-demo`.
7. Add focused completion assertions.

**Primary files:** `scripts/aap-demo-completion.bash`,
`scripts/aap-demo-completion.zsh`, `test/test-bash-completion.sh`.

**Validation:** Bash completion tests passed for commands, addons, nested
actions, and option values.

### 22. Make installation configure PATH and completion idempotently

**Type:** Bug fix

**Problem:** Installation created `~/.local/bin/aap-demo`, but the current or
future shell might not have `~/.local/bin` on PATH. Completion also did not load
reliably after reinstall.

**Synopsis:** Added installer-owned Bash configuration blocks and matching
uninstall cleanup. No virtual-environment changes are needed.

**Implementation / patch steps:**

1. Export `~/.local/bin` for the installer process.
2. Add a guarded, marked PATH block to `~/.bashrc`.
3. Add a guarded, marked Bash-completion loader.
4. Avoid duplicate blocks on repeated installation.
5. Explain that the already-running parent shell must run `source ~/.bashrc` or
   start a new shell.
6. Remove only the marked blocks during installer or full uninstall.
7. Verify downloaded `oc`/`kubectl` archives with published checksums.
8. Add install/reinstall/uninstall tests.

**Primary files:** `install.sh`, `includes/maintenance.sh`,
`test/test-install.sh`.

**Validation:** Installer tests and an uninstall-to-reinstall workflow passed.
`aap-demo` became available after sourcing `.bashrc`.

### 23. Add cold backup and boot recovery on Linux

**Type:** Feature

**Problem:** A complete local demo could be lost or become difficult to recover
across shutdown, disk corruption, or CRC state drift.

**Synopsis:** Added an optional systemd-backed cold state service with verified,
transactional backups and restore-before-start behavior.

**Implementation / patch steps:**

1. Add `aap-demo service install|uninstall|status|backup|backups|retention`.
2. Add `includes/state-service.sh` for CLI dispatch.
3. Add root runner `scripts/aap-demo-state.sh`.
4. Stop Fleet and CRC cleanly before disk capture.
5. Copy CRC metadata/disks, Fleet overlays, `~/.aap-demo`, libvirt XML/UEFI
   state, and the encrypted credential Vault.
6. Flatten QCOW2 backing chains so a backup does not depend on mutable base
   images.
7. Stage, checksum, verify, and publish a backup atomically as `latest`.
8. Keep the previous completed backup when a new backup fails.
9. Restore and verify before starting CRC, AAP, addons, Fleet, and wiring.
10. Use the shared operation lock to prevent lifecycle races.
11. Support configurable retention.
12. Provide an explicit Linux-only forced CRC power-off fallback that is
    disabled by default and recorded as crash-consistent.

**Primary files:** `includes/state-service.sh`,
`scripts/aap-demo-state.sh`, `docs/state-service.md`,
`test/test-state-service.sh`.

**Validation:** Tests cover cold backup, checksums, flattened disks, retention,
failed-backup preservation, restore, locks, unit ordering, and force-stop policy.

### 24. Add explicit macOS checkpoint and login recovery

**Type:** Feature

**Problem:** Linux systemd shutdown semantics do not exist on macOS, and abrupt
host shutdown cannot guarantee a final cold backup.

**Synopsis:** Added an explicit checkpoint-before-reboot model and LaunchAgent
login recovery for macOS.

**Implementation / patch steps:**

1. Add `scripts/aap-demo-macos-state.sh`.
2. Reuse the state-service CLI contract where platform semantics permit.
3. Require an explicit checkpoint rather than claiming guaranteed shutdown
   backup.
4. Handle CRC/vfkit/raw disk state and restore at login.
5. Validate host architecture and supported file layouts.
6. Add macOS installation, state, start, and storage tests to CI.
7. Document limitations clearly in `MAC_Quickstart.md` and
   `docs/state-service.md`.

**Primary files:** `scripts/aap-demo-macos-state.sh`, `install.sh`,
`MAC_Quickstart.md`, `.github/workflows/test.yaml`,
`test/test-macos-state.sh`.

**Validation:** Hermetic macOS tests run on `macos-latest`. Live CRC recovery on
macOS remains explicitly documented as requiring real-host qualification.

### 25. Add native Windows lifecycle and recovery

**Type:** Feature

**Problem:** The PowerShell CLI lacked equivalent operation locking, start
readiness, checkpoint/restore, and scheduled recovery behavior.

**Synopsis:** Added native PowerShell lifecycle support with Hyper-V-aware state
management and both Windows PowerShell 5.1 and PowerShell 7 validation.

**Implementation / patch steps:**

1. Add `powershell/native/Private/OperationLock.ps1`.
2. Add `powershell/native/Private/Start.ps1` for cluster, storage, AAP, addon,
   and route readiness.
3. Add `powershell/native/Private/StateService.ps1` for backup, restore,
   retention, journal, and scheduled-task management.
4. Wire the modules through `AapDemo.psm1` and `powershell/aap-demo.ps1`.
5. Use explicit checkpoint/login recovery rather than claiming guaranteed
   shutdown capture.
6. Add WSL routing guidance so WSL uses the Windows-hosted CRC instead of
   creating a conflicting second installation.
7. Add parser and isolated behavior tests for Windows PowerShell and PowerShell
   7.

**Primary files:** `powershell/native/Private/OperationLock.ps1`,
`powershell/native/Private/Start.ps1`,
`powershell/native/Private/StateService.ps1`,
`test/test-windows-platform.ps1`, `Windows_Quickstart.md`,
`WSL_Quickstart.md`.

**Validation:** Windows syntax parsing and isolated tests run on
`windows-latest` under both PowerShell implementations.

### 26. Make start and restart restore the complete demo

**Type:** Feature

**Problem:** Starting CRC alone did not prove that Kubernetes, AAP, routes,
addons, Fleet nodes, and integrations were usable after sleep, reboot, or
restore.

**Synopsis:** Added bounded, fail-fast resume logic for the entire configured
environment.

**Implementation / patch steps:**

1. Add `includes/demo-start.sh`.
2. Wait for Kubernetes `/readyz`.
3. Verify installed infrastructure namespaces and workload generations.
4. Resume AAP instances with `spec.idle_aap=true`.
5. Require AAP terminal conditions and gateway API readiness.
6. Wait for enabled addon namespaces, including AO/CNPG, Portal, APME, and
   Ollama.
7. Start preserved Fleet VMs.
8. Re-run strict addon wiring.
9. Recheck workloads after wiring-triggered rollouts.
10. On timeout, print relevant resources, scheduling messages, recent events,
    and a concrete diagnose/retry action.

**Primary files:** `includes/demo-start.sh`, `aap-demo.sh`,
`includes/kubernetes-readiness.sh`, `test/test-start.sh`.

**Validation:** Start tests cover idle AAP, missing enabled addons, readiness
timeouts, wiring failures, Fleet startup, and successful convergence.

### 27. Improve dashboard lifecycle and environment visibility

**Type:** Feature

**Problem:** The dashboard did not expose enough capacity/recovery context and
could not restart itself safely after repository updates.

**Synopsis:** Added storage planning, subscription context, safer operation
coordination, and dashboard restart support.

**Implementation / patch steps:**

1. Add actual and recommended VM disk values to shared inventory.
2. Render disk utilization with warning and critical states.
3. Explain the 90-percent automatic growth policy without presenting planning
   recommendations as resize triggers.
4. Render the attached AAP subscription display name.
5. Add `/api/restart` guarded by the active-operation lock/state.
6. Reject restart while an addon operation is running.
7. Restart the dashboard process and have the UI wait for a new health
   generation.
8. Keep API errors explicit and redact command output before returning it.

**Primary files:** `dashboard/server.py`, `dashboard/static/app.js`,
`dashboard/static/app.css`, `dashboard/static/index.html`,
`includes/system-inventory.sh`, `test/test-dashboard.py`.

**Validation:** Dashboard unit tests passed, including health, authorization,
operation conflict, addon action, restart, static content, and subscription
rendering. The live dashboard returned HTTP 200.

### 28. Add cross-platform quickstarts and portability CI

**Type:** Feature

**Problem:** Installation guidance mixed Linux, macOS, Windows, and WSL
assumptions, while CI primarily exercised Linux.

**Synopsis:** Split platform setup into dedicated guides and added macOS/Windows
portability jobs.

**Implementation / patch steps:**

1. Add `Linux_Quickstart.md`, `MAC_Quickstart.md`,
   `Windows_Quickstart.md`, and `WSL_Quickstart.md`.
2. Add a platform capability table to the main README.
3. Make `scripts/local-prereq.sh` reject macOS and WSL for the native-Linux
   bootstrap path.
4. Add `.gitattributes` rules enforcing LF for shell and PowerShell sources.
5. Add macOS CI for installer, storage, start, checkpoint, and ShellCheck.
6. Add Windows CI for syntax plus isolated tests under PowerShell 5.1 and 7.
7. Install cold-state test dependencies in Ubuntu CI.

**Primary files:** platform quickstarts, `.gitattributes`,
`.github/workflows/test.yaml`, `scripts/local-prereq.sh`.

**Validation:** The cross-platform jobs and isolated test suites passed in their
respective CI environments.

### 29. Remove obsolete local SELinux build artifacts

**Type:** Cleanup

**Problem:** Generated `my-snapupdatens.pp` and source
`my-snapupdatens.te` artifacts were tracked even though they were not part of
the supported installation or current recovery design.

**Synopsis:** Removed the obsolete generated policy artifacts from the project.

**Implementation / patch steps:**

1. Delete `my-snapupdatens.pp`.
2. Delete `my-snapupdatens.te`.
3. Keep supported host configuration in explicit installer/state-service paths.

**Primary files:** removed `my-snapupdatens.pp` and `my-snapupdatens.te`.

**Validation:** Shell, lifecycle, and state-service test suites continued to pass
without the files.

### 30. Align help, skills, and documentation with secure behavior

**Type:** Documentation fix

**Problem:** Documentation still said ordinary status showed passwords, pull
secrets lived permanently in plaintext, tokens could be reused, and users had
to select AAP subscriptions manually.

**Synopsis:** Updated CLI help and applicable Markdown to match the implemented
security and automation behavior.

**Implementation / patch steps:**

1. Document `status --show-secrets` and its interactive-only restriction.
2. Document the encrypted Vault and separate token sources/purposes.
3. Document installer-managed PATH and Bash completion.
4. Document full-demo ordering and automatic subscription selection.
5. Document encrypted pull-secret and AO-password retention.
6. Replace examples that scraped passwords from normal status with Kubernetes
   Secret access for automation.
7. Update Fleet, AO, Product Demos, authentication, PowerShell, assistant skill,
   ADR, and quickstart documentation.
8. Preserve historical repository references where they still match the actual
   code default.

**Primary files:** `aap-demo.sh`, `README.md`, `docs/FULL-README.md`,
`Linux_Quickstart.md`, `docs/collection-authentication.md`,
`addons/product-demos-base/README.md`, `addons/ao/README.md`,
`powershell/README.md`, `SKILL.md`, `.claude/CLAUDE.md`,
`.claude/skills/aap-demo/SKILL.md`, related ADRs.

**Validation:** CLI parsing/help tests, Bash completion tests, Markdown lint, and
`git diff --check` passed.

### 31. Add an evidence-based project roadmap

**Type:** Documentation feature

**Problem:** The project had many advanced capabilities but no ordered evolution
plan or measurable criteria for deciding what to improve next.

**Synopsis:** Added a roadmap that prioritizes modularization, addon/state
contracts, resumable orchestration, live release qualification, user experience,
platform parity, and release hardening.

**Implementation / patch steps:**

1. Add `ROADMAP.md` with current strengths and scaling risks.
2. Define Now, Next, and Later milestones.
3. Give every milestone measurable exit criteria.
4. Add an architecture decision gate that recommends modularization before any
   language rewrite.
5. Add release metrics, contribution guidance, and explicit non-goals.
6. Link the roadmap from `README.md`.

**Primary files:** `ROADMAP.md`, `README.md`.

**Validation:** Markdown lint and `git diff --check` passed.

## Consolidated validation evidence

The changes above were validated through a combination of focused automated
tests and live local-environment checks.

### Automated validation

- Core CLI commands: 24 passing checks during the implementation cycle.
- CLI parsing and rendered help.
- Bash contextual completion.
- Maintenance preview/apply and full-uninstall mocks.
- Full-demo ordering, fail-fast behavior, and rerun behavior.
- CRC daemon lifecycle and socket recovery.
- CRC temporary pull-secret security.
- CRC storage planning and automatic-growth policy.
- Persistent CRI-O image storage.
- Credential Vault migration, update, deletion, permissions, and broken-tool
  fallback.
- Secure curl argv and stdin-body handling.
- Customer Portal/Automation Hub token separation.
- Offline-token keepalive scheduling and logs.
- Fleet authentication, image handling, subscription selection, and AAP
  registration.
- Product Demos API handling.
- AO password, provider, SCC, catalog, import, and wiring behavior.
- Start/resume convergence and failure diagnostics.
- Linux state backup/restore, checksums, retention, locks, and failures.
- macOS checkpoint behavior.
- Windows PowerShell 5.1 and PowerShell 7 isolated lifecycle/state tests.
- Dashboard suite: 20 passing tests in the final documentation cycle.
- Bash syntax, targeted ShellCheck, Python tests, Node syntax, Markdown lint, and
  `git diff --check`.

### Live validation

- Repaired stale CRC/libvirt state and recreated MicroShift.
- Repaired an orphan CRC daemon and verified systemd user socket units.
- Completed real noninteractive CRC creation using the encrypted pull secret.
- Verified Kubernetes node readiness, storage classes, DNS, and NFS.
- Observed AAP progressing through image pulls and database migrations to
  successful readiness.
- Attached the live AAP subscription
  “Red Hat Developer Subscription for Individuals.”
- Created and started three RHEL 9 Fleet VMs.
- Registered Fleet inventory, credential, and hosts in AAP.
- Ran a successful Fleet ad-hoc ping.
- Verified the dashboard was reachable and displayed the subscription.
- Verified the Customer Portal token keepalive exchange without logging secrets.
- Verified normal status hides passwords and interactive secret display works.

## Reimplementation order for a future patch

If these changes must be replayed onto another baseline, apply them in this
dependency order:

1. Credential Vault and secure HTTP primitives.
2. Secret-safe status/output changes.
3. CRC daemon and pull-secret startup fixes.
4. Storage capacity model and existing-VM growth.
5. Maintenance and complete uninstall.
6. Start/resume readiness helpers.
7. State-service backup/restore and operation locks.
8. Fleet subscription attachment and display-name inventory.
9. Token validation and keepalive.
10. Full-demo orchestration and Product Demos ordering.
11. Installer PATH/completion and contextual completion.
12. Dashboard enhancements.
13. PowerShell/macOS parity.
14. CI, tests, quickstarts, ADRs, help, roadmap, and this changelog.

After each stage, run the smallest related tests before continuing. Run the full
non-live suite, linting, and a disposable live qualification flow before treating
the replayed patch as complete.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-30T20:00:00Z` — Requested by: user — Change: add scenario guides —
  Synopsis: Indexed six scenario-specific, safe-path documentation pages and recorded report generation as open work.
- `2026-12-30T19:07:46Z` — Requested by: user — Change: repair failed Ollama PVC reconciliation —
  Synopsis: Rejected ambiguous model-storage quantities, recovered legacy retained values, and retained bound claims on rerun.
- `2026-12-30T00:09:09Z` — Requested by: user — Change: verify all integrations and correct capacity recovery —
  Synopsis: Recorded remote-specific PAH evidence, historical migration handling, and explicit CRC resource startup.
- `2026-12-28T00:30:00Z` — Requested by: user — Change: repair local dashboard AI triage —
  Synopsis: Recorded the local model warm-up, bounded residency, response limit, and unsafe-command guard.
- `2026-12-27T23:15:00Z` — Requested by: user — Change: keep every dashboard menu visible —
  Synopsis: Recorded the shared viewport-safe dashboard-menu contract and grouped/selector navigation.
- `2026-12-27T22:53:32Z` — Requested by: user — Change: complete the local code-quality baseline —
  Synopsis: Recorded formatter and secret-fixture repairs with a passing complete non-live validation gate.
- `2026-12-27T21:16:00Z` — Requested by: user — Change: repair Lightspeed single-node rollout —
  Synopsis: Reduced schedulable CPU reservations and matched the AAP 2.7 reconciliation order.
- `2026-12-27T20:24:04Z` — Requested by: user — Change: repair More tools navigation —
  Synopsis: Restored wrap-safe primary navigation and an unclipped advanced-tools disclosure.
- `2026-12-27T17:56:39Z` — Requested by: user — Change: complete failed Lightwell AO recovery —
  Synopsis: Recorded preservation of a verified reviewed AO project source across normal reruns.
- `2026-12-27T17:12:52Z` — Requested by: user — Change: repair failed Lightwell AO phase —
  Synopsis: Added the required AO execution-plane database and credential contract with regression coverage.

- `2026-12-26T19:30:55Z` — Requested by: user — Change: repair repeated Lightwell Gitea installation failure — Synopsis: Recorded generated-asset branch reconciliation without force-pushes or interactive credential prompts.

- `2026-12-26T04:40:30Z` — Requested by: user — Change: repair Lightwell Gitea phase failure — Synopsis: Recorded endpoint reconciliation and non-interactive, temporary Git credential handoff for managed Gitea asset synchronization.

- `2026-12-26T04:26:20Z` — Requested by: user — Change: repair Gitea asset-sync endpoint wiring — Synopsis: Replaced the stale fixed Gitea address with validated managed state for the netrc, API, and Git remote, with focused endpoint and credential-redaction coverage.
- `2026-12-25T21:45:17Z` — Requested by: user — Change: audit idempotency, setup tests, and integration wiring — Synopsis: Hardened portable PAH authorization rendering, added a long-header non-disclosure regression test, and recorded the remaining owned-lab qualification and SSH-trust boundaries.
- `2026-12-25T19:26:55Z` — Requested by: user — Change: automatically synchronize owner commits to local and remote repositories — Synopsis: Added the opt-in owner direct-sync hook, matching main-branch guard, local test, and documented no-force-push recovery boundary.
- `2026-12-25T04:11:55Z` — Requested by: user — Change: repair Grafana zero-reset cleanup SSH authentication — Synopsis: Reconciled the verified retained Grafana VM's owned admin key before cleanup after Fleet-key rotation, with focused regression coverage and no security-policy relaxation.
- `2026-12-17T17:28:51Z` — Requested by: user — Change: reorganize and add product improvements to the roadmap in order of precedence and impact — Synopsis: Recorded the scenario-dashboard design and the reordered open-work policy in the unreleased changelog.
- `2026-12-17T17:41:11Z` — Requested by: user — Change: create a skill and agent to cycle roadmap
  items with testing and failure logging — Synopsis: Recorded the delivered bounded executor, agent,
  and redacted execution-log capability.
- `2026-12-17T18:41:30Z` — Requested by: user — Change: proceed with the authorized roadmap item —
  Synopsis: Recorded the proposed operation-state contract and its owner-review boundary.
- `2026-12-17T18:53:40Z` — Requested by: user — Change: approve the operation-state contract and proceed — Synopsis: Recorded the delivered redacted dashboard/CLI operation-state foundation and its focused local validation.
- `2026-12-17T19:07:30Z` — Requested by: user — Change: resolve or install service dependencies — Synopsis: Recorded the delivered explicit host dependency resolver while retaining the complete catalog as open work.
- `2026-12-17T19:19:01Z` — Requested by: user — Change: proceed — Synopsis: Recorded cooperative dashboard cancellation and its no-child-process-termination boundary.
- `2026-12-17T19:21:41Z` — Requested by: user — Change: proceed — Synopsis: Recorded bounded redacted terminal-operation retention.
- `2026-12-17T19:38:27Z` — Requested by: user — Change: allow multiple dashboards and open the ESD dashboard when complete — Synopsis: Recorded port-scoped local dashboard instances, independent logs, and the ESD port option.
- `2026-12-17T19:50:40Z` — Requested by: user — Change: make ESD distinct with focused navigation and a container service catalog — Synopsis: Recorded the dedicated ESD workspace and its explicit no-container catalog state.
- `2026-12-17T19:55:22Z` — Requested by: user — Change: update the RHIS provisioner to AAP 2.7,
  mirror it to Gitea, and catalog its components — Synopsis: Recorded the private provisioner and
  nineteen builder-source mirrors, the AAP 2.7/AO compatibility contract, successful local base and
  provisioner images, and the resolved build failures while retaining provenance and catalog evidence as open.
- `2026-12-17T20:41:41Z` — Requested by: user — Change: automate Gitea credentials and populate the
  RHIS installation catalog — Synopsis: Recorded the Vault-backed temporary credential helper and the
  non-executing, allow-listed local RHIS catalog menu with its approval boundary.
- `2026-12-17T20:49:17Z` — Requested by: user — Change: add explicit ESD approval and action controls —
  Synopsis: Added session-only approval/disapproval and install/configure radio controls, plus the
  Vault-backed local-Gitea repository creation, commit, and push command.
- `2026-12-17T20:51:40Z` — Requested by: user — Change: make the pending pinned-image approval obvious —
  Synopsis: Added an accessible high-visibility pulse to the pending approval radio group and stopped
  it once a decision is selected.
- `2026-12-17T20:57:15Z` — Requested by: user — Change: requeue blocked or failed roadmap items —
  Synopsis: Recorded the executor policy that defers blocked or failed rows and continues safely.
- `2026-12-17T21:29:41Z` — Requested by: user — Change: collect ESD approvals and credentials before create —
  Synopsis: Recorded the upfront local ESD consent and Vault-backed prerequisite intake.
- `2026-12-17T21:34:09Z` — Requested by: user — Change: use the same approval action for all scenarios —
  Synopsis: Recorded the shared per-create-profile consent and early prerequisite check.
- `2026-12-17T21:59:37Z` — Requested by: user — Change: check the project for accuracy, blockers,
  broken code, problems, and errors and fix them — Synopsis: Recorded the repaired non-live test
  wiring, secret-scan-safe synthetic test identifiers, and YAML lint cleanup.
- `2026-12-17T22:22:37Z` — Requested by: user — Change: add all proposed project improvements to the roadmap —
  Synopsis: Recorded the dependency-ordered open-work sequence without claiming implementation.
- `2026-12-17T22:29:54Z` — Requested by: user — Change: run the next five roadmap components —
  Synopsis: Recorded the completed honest v2 command surface and versioned add-on registry, with focused
  parser, CLI, dashboard, shell, package, lint, and documentation validation; also recorded the truthful
  operational-evidence categories, configuration-is-not-verification behavior, and reproducible Python
  coverage, wheel-build, pipx-install, and console-entry-point gate.
- `2026-12-18T02:52:26Z` — Requested by: user — Change: recommend and institute skills or guardrails
  before continuing — Synopsis: Recorded the bounded five-row executor behavior and non-executing RHIS
  artifact provenance intake guard.
- `2026-12-18T03:15:52Z` — Requested by: user — Change: push the changes to the local repository and
  GitHub — Synopsis: Recorded the CI portability fixes discovered during pull-request validation.
- `2026-12-18T03:49:43Z` — Requested by: user — Change: improve dashboard layout, zoom behavior,
  prompts, and professional UI polish — Synopsis: Recorded responsive, overflow-safe, and keyboard
  accessibility improvements while preserving the existing guarded-action prompts.
- `2026-12-18T04:32:29Z` — Requested by: user — Change: automate approvals with an agnostic,
  idempotent survey — Synopsis: Recorded the versioned non-secret scenario survey and its stable,
  encrypted, reference-only rerun behavior.
- `2026-12-18T04:39:54Z` — Requested by: user — Change: normalize project variables,
  automation, and idempotency — Synopsis: Recorded the machine-checked typed-setting catalog,
  storage classification, and encrypted-Vault boundary for secret values.
- `2026-12-18T05:04:46Z` — Requested by: user — Change: improve help and differentiate
  scenarios — Synopsis: Recorded the new read-only profile-description command, scenario-help
  workflow, and deliberate future-scenario boundary.
- `2026-12-18T14:51:14Z` — Requested by: user — Change: Proceed with RM-AUTO-01 —
  Synopsis: Recorded the completed local approval-contract increment and the remaining executor
  handoff boundary.
- `2026-12-18T15:01:19Z` — Requested by: user — Change: proceed and do all —
  Synopsis: Recorded the rendered scenario capability cards and their local-only boundary.
- `2026-12-18T15:10:31Z` — Requested by: user — Change: please proceed —
  Synopsis: Recorded the shared local lifecycle/readiness dashboard increment and its
  no-action boundary.
- `2026-12-18T15:19:10Z` — Requested by: user — Change: replace ESD with RHIS —
  Synopsis: Recorded the public Red Hat Infrastructure Standard rename and internal-state
  compatibility boundary.
- `2026-12-18T15:42:49Z` — Requested by: user — Change: implement RHIS catalog selection
  and per-component configuration — Synopsis: Recorded the session-only RHIS configuration
  planner and its explicit no-container/no-remote-action boundary.
- `2026-12-18T15:58:52Z` — Requested by: user — Change: fix available diagnose warnings —
  Synopsis: Recorded accurate default-storage and CRC disk-use diagnostics without changing
  cluster storage, images, or monitoring operators.
- `2026-12-18T16:15:02Z` — Requested by: user — Change: audit compatibility, remove obsolete
  duplication, and update features — Synopsis: Recorded full validation and style cleanup, plus a
  pinned Python 3.9-compatible build frontend and local artifact smoke test.
- `2026-12-18T16:24:10Z` — Requested by: user — Change: always resolve required dependencies —
  Synopsis: Recorded the automatic, idempotent bootstrap for declared Python dependencies while
  preserving explicit host and vendor dependency boundaries, plus the reliable Bash help check
  discovered during full validation.
- `2026-12-18T17:06:52Z` — Requested by: user — Change: implement release-aware RHIS catalog
  and environment files — Synopsis: Recorded the guarded local catalog, typed environment-file
  flow, and the remaining immutable-artifact and execution-adapter boundary.
- `2026-12-18T17:38:02Z` — Requested by: user — Change: improve the RHIS dashboard overview
  and monitoring — Synopsis: Recorded the dedicated local RHIS status surface and its explicit
  observed/prepared/not-deployed evidence semantics.
- `2026-12-18T19:07:52Z` — Requested by: user — Change: automate RHIS catalog approval during
  create — Synopsis: Recorded the fail-closed, redacted encrypted-Vault handoff from RHIS create
  intake to the restarted dashboard without granting any external execution authority.
- `2026-12-18T21:10:21Z` — Requested by: user — Change: replace RHIS radio controls with buttons —
  Synopsis: Recorded accessible pressed-state button groups for catalog approval and item choices
  without changing their local-only planning boundary.
- `2026-12-19T02:23:36Z` — Requested by: user — Change: use similar buttons in other scenario
  dashboards — Synopsis: Recorded shared Platform plans foundation and cluster button groups,
  while retaining checkboxes for deliberate multi-select choices.
- `2026-12-19T16:55:54Z` — Requested by: user — Change: improve the enterprise dashboard and add
  controllable local AI diagnostics — Synopsis: Recorded the shared responsive context/activity
  surface and explicit guarded lifecycle controls for the local Ollama assistant.
- `2026-12-19T21:43:01Z` — Requested by: user — Change: define remote-service monitoring,
  acceptance, disconnect, retained SaaS operation, and decommission requirements — Synopsis:
  Recorded the open, authority-gated lifecycle plan without claiming remote integration delivery.
- `2026-12-20T17:41:55Z` — Requested by: user — Change: add all proposed pre- and post-install
  experience improvements — Synopsis: Recorded the ordered open install-experience plan without
  claiming any installer, dependency, support, or external-action behavior changed.
- `2026-12-20T17:54:27Z` — Requested by: user — Change: make intuitive, documented, accessible
  user success a durable project rule — Synopsis: Recorded the user-success guardrail and open
  interaction, documentation, and direction-review work without claiming runtime delivery.
- `2026-12-20T18:10:06Z` — Requested by: user — Change: add hidden roadmap-executor control —
  Synopsis: Recorded the local, attributable batch-request and Git-note contract while retaining
  every item-specific and external approval boundary.
- `2026-12-20T18:15:30Z` — Requested by: user — Change: add TAO executor syntax and warning —
  Synopsis: Added the hidden admin subcommand and long-option form with an explicit Total Admin
  Override warning while retaining enforced technical and external controls.
- `2026-12-20T18:19:23Z` — Requested by: sgallego
  Change: record local roadmap-executor authorization
  Synopsis: roadmap-executor local authorization request (request `6134b46760f8db72`).
- `2026-12-20T18:23:14Z` — Requested by: user — Change: fix generated roadmap-executor Markdown —
  Synopsis: Wrapped runtime authorization and audit records so subsequent executor requests pass
  the project Markdown gate.
- `2026-12-20T19:07:29Z` — Requested by: user — Change: add synthetic scenario fixtures —
  Synopsis: Recorded deterministic non-interactive scenario definitions and a reusable development
  simulation contract, guided human workflow, and executor handoff for local test and demo validation
  without target authorization.
- `2026-12-20T19:35:57Z` — Requested by: user — Change: make executor fixture selection easier
  to use — Synopsis: Added concise scenario/component syntax that records only a synthetic fixture plan.
- `2026-12-20T19:47:23Z` — Requested by: user — Change: make the dashboard command work from
  the v2 CLI — Synopsis: Restored the documented local dashboard launcher with explicit port and
  browser choices, without cluster or target actions.
- `2026-12-20T20:04:33Z` — Requested by: user — Change: give each scenario its own dashboard
  port — Synopsis: Added stable local workspace port selection and recorded the broader isolation work
  as open rather than claiming shared services are isolated.
- `2026-12-20T19:42:20Z` — Requested by: sgallego — Change: record local roadmap-executor authorization
  Synopsis: roadmap-executor local authorization request (request `661426ee6beb7c56`).
- `2026-12-21T17:41:28Z` — Requested by: user — Change: plan a multi-system RHIS environment —
  Synopsis: Recorded the implemented local-only combined-system planner and its Vault-reference,
  dependency, topology, and no-external-action boundaries.
- `2026-12-21T18:22:21Z` — Requested by: user — Change: improve dashboards — Synopsis:
  Recorded the implemented scenario-specific navigation and local-only next-safe-action workspace.
- `2026-12-22T17:00:00Z` — Requested by: user — Change: add a TENANCY role, AAP survey, AO review workflow,
  AAS placement, and tenant-administrator bootstrap requirement — Synopsis: Added the validation-only tenancy
  intake assets and retained the open server-side tenant-isolation implementation contract.
- `2026-12-22T17:24:49Z` — Requested by: user — Change: extend synthetic scenario data and service-adapter
  contracts to every scenario — Synopsis: Expanded the local-only synthetic harness and retained the separately
  approved live service-materialization boundary.
- `2026-12-22T17:37:42Z` — Requested by: user — Change: audit deployment and feature-operation decision
  surfaces — Synopsis: Recorded the existing bounded controls, indexed their coverage, added shared
  operation-contract work, and corrected the duplicate RHIS roadmap identifier.
- `2026-12-22T17:48:20Z` — Requested by: user — Change: add staged normalization, refactor, and Bash-to-Python
  migration work — Synopsis: Recorded the ordered refactor and capability-parity plan without claiming a port
  or removal of the legacy command.
- `2026-12-22T18:03:55Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Recorded the
  five-row blocked reassessment and requeue without claiming any scenario, RHIS, tenancy, or Education delivery.
- `2026-12-22T18:12:51Z` — Requested by: user — Change: make blocked decision inputs actionable
  without an external action — Synopsis: Added the validated five-contract local CLI foundation while retaining
  every owner-policy, renderer, credential, target, and action-adapter boundary.
- `2026-12-22T21:40:58Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Recorded the
  five-row blocked reassessment and requeue without claiming installation, dashboard, accessibility, or UX delivery.
- `2026-12-22T21:42:49Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Recorded the
  five-row blocked reassessment and requeue without claiming documentation, AI, navigation, or RHIS draft delivery.
- `2026-12-22T21:46:27Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Recorded the
  five-row blocked reassessment and requeue without claiming observability, RHIS, Consulting, or SaaS delivery.
- `2026-12-22T22:53:03Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Recorded the
  five-row blocked reassessment and requeue without claiming approval, contract, configuration, readiness,
  progress, or recovery delivery.
- `2026-12-23T17:22:38Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Recorded the
  five-row blocked reassessment and requeue without claiming dependency-lifecycle or refactor delivery.
- `2026-12-23T17:32:00Z` — Requested by: user — Change: start the full-project refactor — Synopsis:
  Recorded the command-only CLI option registry, restored unit parity, and indexed the migration guide.
- `2026-12-23T17:42:46Z` — Requested by: user — Change: audit and fix dashboard issues — Synopsis:
  Recorded responsive advanced navigation and test-environment dashboard-isolation fixes.
- `2026-12-23T17:48:25Z` — Requested by: user — Change: proceed with all RBAC recommendations — Synopsis:
  Recorded the local-only RBAC decision contract, dashboard access explanation, documentation, and open
  cross-product authorization roadmap work without claiming a live permission change.
- `2026-12-23T18:02:35Z` — Requested by: user — Change: improve integrations, Lightspeed, LLM, MCP, and AI —
  Synopsis: Recorded the responsive selector repair and planned AI/MCP improvement direction without claiming
  a product integration, credential, provider, or permission change.
- `2026-12-23T18:09:29Z` — Requested by: user — Change: prioritize and execute roadmap work —
  Synopsis: Recorded the versioned read-only status migration registry and its retained compatibility boundary.
- `2026-12-23T18:56:09Z` — Requested by: user — Change: improve dashboard without duplicating existing work —
  Synopsis: Recorded browser-local non-secret display preferences and the remaining privacy and persistence boundary.
- `2026-12-22T18:03:23Z` — Requested by: sgallego — Change: record local roadmap-executor authorization
  Synopsis: roadmap-executor local authorization request (request `3fa0ecac411ff3cb`).
- `2026-12-22T21:40:51Z` — Requested by: sgallego — Change: record local roadmap-executor authorization
  Synopsis: roadmap-executor local authorization request (request `d78efe5842787b73`).
- `2026-12-22T21:42:49Z` — Requested by: sgallego — Change: record local roadmap-executor authorization
  Synopsis: roadmap-executor local authorization request (request `4bdd485ecf9f2f5c`).
- `2026-12-22T21:46:27Z` — Requested by: sgallego — Change: record local roadmap-executor authorization
  Synopsis: roadmap-executor local authorization request (request `f07cad0e31601188`).
- `2026-12-22T22:53:03Z` — Requested by: sgallego — Change: record local roadmap-executor authorization
  Synopsis: roadmap-executor local authorization request (request `37efc1640cace327`).
- `2026-12-23T17:22:38Z` — Requested by: sgallego — Change: record local roadmap-executor authorization
  Synopsis: roadmap-executor local authorization request (request `e2e623b67523688d`).
- `2026-12-23T18:06:15Z` — Requested by: sgallego — Change: record local roadmap-executor authorization
  Synopsis: roadmap-executor local authorization request (request `17f6ceb3d152250e`).
- `2026-12-23T19:13:39Z` — Requested by: user — Change: add an RHOKP tab and display — Synopsis:
  Recorded the local-only RHOKP dashboard workspace and its remaining governed-content boundary.
- `2026-12-23T19:18:24Z` — Requested by: user — Change: enable Vault-backed RHOKP credential use and improve CLI install examples —
  Synopsis: Recorded the non-executing credential-profile intake contract, clearer command guidance, and retained the approved-content requirement.
- `2026-12-24T17:03:17Z` — Requested by: user — Change: retrieve a missing initial pull secret —
  Synopsis: Recorded the interactive encrypted-Vault bootstrap, verified Red Hat retrieval, and noninteractive fail-closed boundary.
- `2026-12-24T22:30:17Z` — Requested by: user — Change: include scripts, playbooks, and roles in Gitea installation —
  Synopsis: Recorded the private committed-only automation asset repository seeded during Gitea reconciliation.
- `2026-12-29T00:00:00Z` — Requested by: user — Change: apply Ansible Galaxy incident recommendations —
  Synopsis: Recorded fail-closed automatic public-Galaxy intake, a reviewed local content lock, explicit APME public-source gating, and the remaining external inventory boundary.
- `2026-12-29T00:00:00Z` — Requested by: user — Change: proceed with all
  supply-chain recommendations — Synopsis: Recorded the no-network local
  inventory report and removal of the APME public-source seed path.
- `2026-12-31T00:00:00Z` — Requested by: user — Change: prevent status from
  failing when the OpenShift Route API is unavailable — Synopsis: Added
  capability detection before optional OAuth-route discovery while retaining
  fail-closed reporting for a Route API that is present but unreadable.
- `2026-12-31T00:00:00Z` — Requested by: user — Change: make the complete
  installer the public `aap-demo` command — Synopsis: The checkout installer
  now retains a pre-existing Python entry point as `aap-demo-v2`, while the
  full installer stays available at the one documented public command.
- `2026-12-31T15:25:28Z` — Requested by: user — Change: make dashboard role
  controls discoverable and effective — Synopsis: Added accessible descriptions,
  visible selection feedback, scenario-aware role-specific actions, and tested
  navigation without changing authorization or automation behavior.
- `2026-12-31T16:41:12Z` — Requested by: user — Change: repair repeatable
  Lightwell workflow reconciliation — Synopsis: Added a fail-closed detailed
  workflow ownership check when Automation Orchestrator list summaries omit labels.
- `2026-12-31T16:53:43Z` — Requested by: user — Change: repair stalled
  Lightwell/full-demo shared SSH reconciliation — Synopsis: Avoided an unnecessary
  Satellite-root sudo invocation while retaining required unprivileged guest elevation.
- `2026-12-31T17:03:14Z` — Requested by: user — Change: verify live Lightwell
  recovery — Synopsis: Safely migrated the verified legacy project workflow and
  completed local preparation without launching a CI/CD workflow run.
