---
type: Reference
title: RHIS scenario dashboard reference architecture
description: A non-production design for role-scoped RHIS, AAP, AO, Satellite, Git, and Grafana scenario dashboards.
tags: [rhis, dashboard, aap, automation-orchestrator, satellite, reference-architecture]
status: draft
---

# RHIS scenario dashboard reference architecture

This is an implementation-ready reference design, not a deployed service or
an authorization to operate customer infrastructure. It extends the
[scenario-driven platform design](scenario-platform.md) and the
[enterprise solution-delivery reference model](enterprise-solution-delivery.md).
The existing project remains a local, non-production learning lab. A real
deployment needs its own supported-product review, network boundary, identity
provider, subscription entitlement, change approval, recovery plan, and owner.

The dashboard stores intent, redacted status, and Vault references. It never
stores or returns a password, SSH private key, pull secret, API token, or
unencrypted secret value. Production credentials, customer inventory, and
customer targets are out of scope for this repository.

## Current local RHIS planner

`aap-demo create --rhis` records RHIS intent and, before its first workflow
phase, collects or reuses the short-lived `RM-AUTO-01` local-only catalog
approval. The dashboard reloads the redacted scope and expiry from the
encrypted Vault after a restart, so a successful intake does not return to an
unavailable approval contract. A missing or expired record remains an explicit
local approval prompt. It does not authorize image pulls, containers, remote
targets, or browser execution.

After that approval is current, the Install view exposes a release-aware RHIS
planning catalog. It includes the documented RHIS
backplane sequence (provisioner, IdM, Satellite, then AAP), Capsule, Image
Builder, Quadlet-host, and managed-fleet planning items. Each card displays its
dependency phase and only the RHIS release profiles that claim to support it:
the upstream 2.5 mutable-tag reference, the upstream inventory's tested AAP
2.6 profile, and the experimental AAP 2.7 adapter profile.

One current scoped local RHIS approval covers the entire non-executing catalog;
the dashboard does not ask for a separate approval for each component. The
operator then selects one or more systems and chooses **Configure selected
systems**. The planning dialog provides a compatible release, install or
configure intent, shared target/network/DNS/domain/account metadata, and a
topology section for every selected system. A component can be planned as a
single node or a multi-node cluster; the latter requires at least three nodes.
Each component records its hostname prefix, first planned IPv4 address, address
assignment approach, and catalog-defined variables. The dialog offers only
connections that are meaningful for the chosen systems, such as IdM → Satellite
or Satellite → AAP Controller.

Secret values are not dashboard inputs. SSH and service authentication fields
accept only validated `aap_demo.*` Vault-reference names; their secret values
belong in the encrypted shared Ansible Vault. Saving validates the complete
request server-side and writes a `0600` local
`rhis-environments/<name>.env.yml` planning document. The document is
JSON-compatible YAML and contains only typed choices, Vault references,
dependencies, release metadata, connection intents, and a statement that
external actions and image pulls are disabled. Re-saving identical content is
idempotent; a different request cannot overwrite an existing environment name.

### RHIS infrastructure overview

The RHIS Overview is a dedicated operational landing page rather than a generic
platform dashboard. It refreshes the local, redacted inventory every 15 seconds
while the RHIS scenario is open and presents control-plane pod readiness,
admitted services, catalog coverage, saved environment-plan count, and the
next lifecycle stage. A component matrix identifies each RHIS component as
**Observed**, **Prepared**, or **Not deployed**. Observed means the dashboard
has matching local service evidence; prepared means only a typed environment
plan exists; not deployed means no local or remote runtime evidence is known.

The managed-node area similarly reports locally observed Fleet/Kubernetes
targets but never calls them remote RHIS deployments without evidence from an
approved execution adapter. With no targets yet deployed, it shows the explicit
empty state and points the operator to the Install planning flow. This status
is monitoring of the local control plane and its redacted inventory, not a
claim of remote RHIS telemetry, per-node CPU/memory metrics, or successful
container execution. While RHIS is selected, the shared observability/service
data is filtered to the RHIS control plane, AAP, Satellite, identity, and
managed-target evidence; unrelated add-on services are not presented as RHIS
components.

Those fields are a project-owned planning manifest, not an assertion about an
arbitrary container's accepted variables. A container-supplied catalog must
remain unavailable until a reviewed immutable image digest, publisher/signature
result, SBOM, vulnerability disposition, AAP 2.7 compatibility decision, and
read-only extraction contract are retained. Remote-server deployment requires
its own approved target scope, short-lived secret-injection boundary,
pre-flight, change approval, and rollback plan.

## 1. System architecture

```mermaid
flowchart LR
  user[Persona] --> idp[Identity provider]
  idp --> ui[Scenario dashboard]
  ui <-->|HTTPS, redacted events| api[Dashboard API]

  subgraph control[Scenario control plane]
    api --> rbac[Scenario RBAC and SKU policy]
    api --> catalog[Signed catalog and schema service]
    api --> state[(Deployment state and TTL)]
    api --> preflight[Pre-flight worker]
    api --> render[Validated configuration renderer]
    api --> gitops[GitOps branch writer]
    api --> router[Execution router]
    api --> stream[Log and event broker]
  end

  vault[Ansible Vault or external secret manager] -. reference and short-lived injection .-> preflight
  vault -. reference and short-lived injection .-> router
  catalog --> source[Approved RHIS template revision]
  render --> gitops
  gitops --> git[Gitea or GitHub]
  gitops --> router
  preflight --> router
  router --> rhis[rhis-provisioner container]
  router --> aap[AAP Controller]
  aap <--> ao[Automation Orchestrator]
  rhis --> satellite[Red Hat Satellite]
  aap --> satellite
  rhis --> stream
  aap --> stream
  ao --> stream
  satellite --> stream
  stream --> ui
  stream --> grafana[Grafana dashboards]
  state --> ui
```

The API is the policy enforcement point: a browser cannot invoke a container,
job template, Git write, teardown, or secret-provider lookup directly. It
converts a user request to an immutable deployment record with the selected
catalog revision, principal, scenario, target boundary, approval ID, and
non-secret input digest. The record is the correlation ID for Git commits,
pre-flight reports, jobs, event streams, Grafana links, TTL, and teardown.

### RHIS adapter boundary

The RHIS adapter is deliberately catalog-driven. It pins an approved revision
of [`parmstro/rhis-builder-inventory`](https://github.com/parmstro/rhis-builder-inventory),
then derives the dashboard catalog from that revision rather than accepting an
arbitrary repository URL or shell command. At the time of writing, that
repository exposes `update_containers.sh`, `inventory_update.sh`, an
`inventory_template/` directory, schema material, and a per-domain generated
launch script. Its documented build order is provisioner, IdM, Satellite, then
AAP and higher-level workflows. The dashboard should present that dependency
order; it must not promise that independent components can safely be installed
out of order.

The local planner intentionally stops before the adapter sequence. It does not
clone an upstream repository, pull a mutable tag, inspect or start a container,
resolve Vault entries, or reach a remote server. Before an execution adapter
can use a selected release, the catalog owner must retain the exact repository
revision, immutable image digest, publisher/signature result, SBOM,
vulnerability disposition, supported AAP compatibility decision, and a
read-only extraction contract. The currently displayed 2.5 `latest` reference
is discovery information only, never an executable image identity.

For an approved, owned lab scope, the adapter sequence is:

1. Check out the allow-listed repository revision into an isolated worker.
2. Run `update_containers.sh` using an approved image policy.
3. Write only validated non-secret configuration and secret *references* into
   the worker's per-deployment directory.
4. Run `inventory_update.sh` to render deployment artifacts and record their
   checksums.
5. Run the generated container entry point or allow-listed helper/Ansible
   workflow after pre-flight and human approval succeed.

The names above intentionally follow the current upstream names, not the
hyphenated `update-containers.sh` or generic `inventory-update` spelling. The
exact renderer contract is versioned with the catalog because the upstream
inventory schema can change.

### Lifecycle and guardrails

Every changing action has this state sequence:

```mermaid
stateDiagram-v2
  [*] --> Draft
  Draft --> Invalid: schema or policy fails
  Draft --> Validated: pre-flight passes
  Validated --> AwaitingApproval
  AwaitingApproval --> Queued: scoped approval
  Queued --> Running
  Running --> Succeeded
  Running --> Failed
  Succeeded --> TeardownQueued: user request or TTL
  Failed --> TeardownQueued: selected cleanup
  TeardownQueued --> TeardownRunning
  TeardownRunning --> TornDown
  Invalid --> [*]
  TornDown --> [*]
```

Pre-flight runs before queuing, and again immediately before a changing job if
the prior result has expired. It reports individual, redacted checks for DNS
forward/reverse consistency, TCP ports, SSH reachability and host-key policy,
least-privilege `sudo` capability, IP/subnet overlap, schema validity,
repository revision and image digest, capacity, required RHIS prerequisites,
and credential-reference resolution. It does not display a credential or
perform a deployment as a side effect.

A TTL is an explicit lease, not a timer hidden in a playbook. It has an owner,
expiry, warning schedule, extension policy, cleanup workflow, evidence
retention period, and an escalation path when cleanup cannot run. A teardown
button requests the same scoped, audited workflow; it never deletes a resource
from the browser.

## 2. Scenario dashboard matrix

All scenarios share a scenario selector, deployment status, redacted live log
viewer, Grafana deep links, pre-flight report, Git revision, lease/teardown
controls, and an accessible activity timeline. The selector contains only
scenarios allowed by the authenticated user's effective roles and active SKU.
If a direct URL requests a forbidden scenario, the API returns `403` and the
UI shows no scenario data.

| Scenario | Permitted personas | Navigation and primary UI | Allowed capabilities | Guardrails |
| --- | --- | --- | --- | --- |
| Demo | Sales, SA/SSA, partner presenter | Launcher, run history, Live/Simulated toggle, latency control, reset state | Run allow-listed demos; reset synthetic state | Simulated is default; Live requires an owned lab target and approval; destructive/external tasks are blocked in mock mode. |
| RHIS | Consulting, customer delivery owner, partner delivery | RHIS catalog, template detail, configuration wizard, pre-flight, Git review, run/observe | Prepare RHIS artifacts and request an approved lab deployment | No raw shell input; catalog pins template revision; Git writes use a per-project branch; secrets are references only. |
| Consulting | Red Hat Consulting and delivery partners | Client workspace switcher, RHIS builder, demo launcher, report export | Isolated project workspaces, live/mock workshops, as-built export | Workspace is a hard tenant/project filter; export redacts secret references and private logs. |
| Marketing | Student, educator, prospective user | Onboarding, SKU activation, limits, Quick Starts, guided steps | Provision approved sandbox intent and guided examples | SKU policy caps templates, node count, lease duration, and features; no unrestricted raw inventory. |
| PoC | Internal SA/SSA and approved consulting | Scenario switcher, full catalog, advanced inventory review, snapshots | All supported scenario actions; clone a successful approved configuration | Raw YAML is validated, policy-scanned, versioned, and approval-gated; cloning copies no credentials or job tokens. |

### RBAC and feature decision

Use capabilities rather than route-only roles. A policy decision takes the
principal's identity-provider groups, scenario, workspace membership, product
entitlement, requested template, target classification, and operation. It
returns `allow`, `deny`, or `approval-required`, plus limits such as maximum
node count and TTL. For example, a marketing learner can use
`template.quickstart.aap` with two synthetic nodes and a four-hour lease; a
consulting delivery owner can prepare an RHIS Git branch but needs an approved
change to run a live job. Never make the browser the source of truth for those
limits.

The minimum capabilities are `scenario:view`, `catalog:read`,
`config:prepare`, `preflight:run`, `git:propose`, `job:request`,
`job:approve`, `log:view`, `lease:extend`, `teardown:request`,
`snapshot:create`, and `inventory:raw-edit`. Grant `inventory:raw-edit` only
to the PoC advanced role and record every use in the activity timeline.

## 3. Catalog, schema, and form mapping

Each catalog release includes a human-readable card, JSON Schema, form layout,
renderer version, supported execution modes, pre-flight profile, required
capabilities, SKU limits, and teardown workflow. The API validates the JSON
payload against the schema and policy before rendering any file. The client
uses the same schema only to make a useful form; it is not a trust boundary.

This example is a compact catalog entry. `x-ui` is presentation metadata;
`x-secret-reference` means that the field accepts a secret-manager path or
opaque credential ID, never the secret itself.

```yaml
id: rhis-core-backplane
title: RHIS core backplane
renderer: rhis-inventory-v1
supported_modes: [live, simulated]
required_capabilities: [scenario:view, config:prepare, preflight:run]
sku_limits:
  trial: {max_nodes: 3, max_ttl_hours: 4}
  developer: {max_nodes: 6, max_ttl_hours: 24}
  institutional: {max_nodes: 12, max_ttl_hours: 72}
input_schema:
  type: object
  additionalProperties: false
  required: [domain, network, hosts, admin]
  properties:
    domain:
      type: string
      format: hostname
      x-ui: {label: DNS domain, section: Target infrastructure}
    network:
      type: object
      required: [cidr, gateway]
      properties:
        cidr: {type: string, format: cidr}
        gateway: {type: string, format: ipv4}
      x-ui: {label: Primary network, section: Target infrastructure}
    hosts:
      type: array
      minItems: 3
      items:
        type: object
        required: [role, fqdn, address]
        properties:
          role: {enum: [provisioner, idm_primary, satellite_primary, aap]}
          fqdn: {type: string, format: hostname}
          address: {type: string, format: ipv4}
      x-ui: {label: Hosts, section: Target infrastructure}
    admin:
      type: object
      required: [username, ssh_public_key_ref, sudo]
      properties:
        username: {type: string, pattern: '^[a-z_][a-z0-9_-]{0,31}$'}
        ssh_public_key_ref: {type: string, x-secret-reference: true}
        sudo: {type: boolean, const: true}
      x-ui: {label: Initial administrator, section: User management}
    satellite_manifest_ref:
      type: string
      x-secret-reference: true
      x-ui: {label: Satellite manifest reference, section: Credentials}
output_mapping:
  basevars_global_domain_name: /domain
  default_network: /network/cidr/network_address
  provisioner_fqdn: /hosts[role=provisioner]/fqdn
  idm_primary_fqdn: /hosts[role=idm_primary]/fqdn
  satellite_primary_fqdn: /hosts[role=satellite_primary]/fqdn
  bootstrap_admin_name: /admin/username
  bootstrap_admin_key_ref: /admin/ssh_public_key_ref
```

`output_mapping` is declarative, reviewed code rather than a free-form
template supplied by the user. It can derive the network address from the CIDR
but cannot execute a filter, lookup, shell command, or Jinja expression. The
renderer rejects values that are incompatible with the selected pinned RHIS
inventory schema.

For a template that supports it, the renderer may create a non-secret
`<deployment>.env.yml` alongside the source inventory. For the current RHIS
repository, the documented artifact is instead a domain-specific
`<domain>_inventory_basevars.yml`, which `inventory_update.sh` expands into
`deployments/<domain>/`. The adapter must obey the selected template's actual
contract rather than force an `.env.yml` convention.

An illustrative rendered, reviewable file therefore contains values and
references only:

```yaml
# deployments/demo.example.test/rhis-core.env.yml
basevars_global_domain_name: demo.example.test
default_network: 192.0.2.0
default_network_prefix: '24'
provisioner_fqdn: provisioner.demo.example.test
idm_primary_fqdn: idm1.demo.example.test
satellite_primary_fqdn: satellite1.demo.example.test
bootstrap_admin_name: labadmin
bootstrap_admin_key_ref: vault://projects/demo/ssh-public-key
satellite_manifest_ref: vault://projects/demo/satellite-manifest
```

At execution time, a credential-materialization adapter resolves each allowed
reference in memory, injects it only into the target AAP credential, container
mount, or external secret mechanism, and redacts it from logs. A Git commit,
rendered environment file, API response, export, and Grafana label must retain
the reference, never the value. A CI check should reject private-key headers,
pull-secret JSON, password-like keys, and high-entropy tokens before a branch
can merge.

## 4. One playbook, live and simulated demo modes

Mock mode is an execution policy, not a second copy of every playbook. One AAP
job template launches the same project revision, inventory shape, and entry
playbook with `demo_mock_mode` as an extra variable. The job template defines
the value; the survey must not let an untrusted user turn mock mode off.

```yaml
# playbooks/deploy_rhis_component.yml
- name: Deploy a RHIS component
  hosts: rhis_targets
  gather_facts: false
  vars_files:
    - "../vars/mode_{{ 'mock' if demo_mock_mode | bool else 'live' }}.yml"
  pre_tasks:
    - name: Assert the requested mode is permitted by the controller policy
      ansible.builtin.assert:
        that:
          - demo_mock_mode | bool or live_change_approval_id | length > 0
          - demo_mock_mode | bool or target_scope == 'owned-lab'
  roles:
    - role: rhis.component

# roles/rhis.component/tasks/main.yml
- name: Build desired component request
  ansible.builtin.set_fact:
    component_request:
      name: "{{ component_name }}"
      endpoint: "{{ component_endpoint }}"

- name: Show the request that would be submitted
  ansible.builtin.debug:
    msg: "{{ component_request | combine({'mode': execution_mode}) }}"

- name: Submit component request to the real service
  ansible.builtin.uri:
    url: "{{ component_endpoint }}"
    method: POST
    body_format: json
    body: "{{ component_request }}"
    status_code: [200, 201, 202]
  when: not (demo_mock_mode | bool)
  no_log: true
  register: component_submit

- name: Simulate a successful component request
  ansible.builtin.set_fact:
    component_submit:
      status: 202
      json:
        id: "mock-{{ component_name }}"
        state: accepted
  when: demo_mock_mode | bool

- name: Assert the normalized result
  ansible.builtin.assert:
    that:
      - component_submit.status in [200, 201, 202]
      - component_submit.json.state in ['accepted', 'running', 'ready']
```

`vars/mode_live.yml` carries endpoint references and live timing values;
`vars/mode_mock.yml` carries deterministic fixture endpoints, generated IDs,
and optional `demo_latency_seconds`. Both conform to the same role variable
contract. Mock inventory uses reserved documentation addresses and test DNS
names, with no route to a real environment. An action plugin or role wrapper
should fail closed in mock mode when a task attempts a disallowed module or an
endpoint outside the fixture allow-list.

The simulated latency slider sets a bounded non-negative integer such as
`demo_latency_seconds: 0..10`; the role uses one shared wait helper at visible
presentation milestones. It must not replace a failed task with an unrelated
success. The reset button deletes only the namespaced fixture state for that
deployment correlation ID and starts a new simulated run.

To keep both modes honest, CI runs the role with the fixture inventory on every
change, checks that no mock job opens a network connection, and runs a separate
approved integration suite against a disposable owned lab for live mode. Tests
assert the same normalized result contract and expected event names in both
modes. A real job failure remains a real failure; mock mode is not a blanket
`ignore_errors` policy.

## Delivery increments

Implement the design in bounded increments: first catalog/schema validation and
redacted state; then RBAC, pre-flight, and Git proposal; then simulated AAP
jobs and log streaming; and only later an approved RHIS execution adapter for
owned disposable labs. Each increment needs threat modeling, audit/retention
rules, accessibility review, load limits, failure/teardown tests, and explicit
product-owner acceptance before it can expand scope.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-17T17:15:45Z` — Requested by: user — Change: design a multi-scenario RHIS, AAP, and AO automation platform with architecture, dashboard matrix, configuration schema, and mock mode — Synopsis: Added a non-production scenario dashboard reference architecture, RBAC matrix, RHIS adapter sequence, secure schema/form mapping, lifecycle controls, and shared-playbook simulated-mode pattern.
- `2026-12-18T15:19:10Z` — Requested by: user — Change: replace ESD with RHIS —
  Synopsis: Replaced the public scenario label with Red Hat Infrastructure Standard in the
  architecture matrix.
- `2026-12-18T15:42:49Z` — Requested by: user — Change: implement RHIS catalog selection
  and per-component configuration — Synopsis: Documented the local-only secondary planning
  dialog and the remaining reviewed-container and remote-deployment boundaries.
- `2026-12-18T17:06:52Z` — Requested by: user — Change: implement release-aware RHIS catalog
  and environment files — Synopsis: Documented the typed release/item planner, local non-secret
  environment-file boundary, and remaining immutable-artifact and adapter evidence requirements.
- `2026-12-18T17:38:02Z` — Requested by: user — Change: improve the RHIS dashboard overview
  and monitoring — Synopsis: Documented the dedicated RHIS health surface, its 15-second local
  status refresh, and the evidence boundary between observed, prepared, and undeployed systems.
- `2026-12-18T19:07:52Z` — Requested by: user — Change: automate RHIS catalog approval during
  create — Synopsis: Documented the up-front, local-only approval record, dashboard restart
  hydration, expiry behavior, and the unchanged no-external-action boundary.
- `2026-12-21T17:41:28Z` — Requested by: user — Change: plan one RHIS environment across multiple
  systems — Synopsis: Documented the single scoped approval, multi-system topology, network, connection,
  and Vault-reference planning contract without authorizing image, container, target, or secret actions.
