---
type: Guide
title: aap-demo remaining roadmap
description: Ordered open work requiring a product decision, approved environment, or external authority.
---

# aap-demo Remaining Roadmap

**Last updated:** 2026-12-29

This is a forward-looking backlog. Historical handoffs and superseded plans
belong in Git history, tests, changelog entries, and their owning
documentation—not here.

Every item below is deferred because its unblock condition needs a human decision,
live infrastructure, external authority, spending approval, teardown approval, or
publication authority. No item is permission to make that change.

The roadmap contains **open work only**. When an item is completed, remove its
row, preserve the delivered behavior and validation in the relevant guide and
tests, and add an implementation-oriented entry to [the changelog](CHANGELOG.md).
Do not leave completed rows here as a historical record.

## Operating rules

- Use [README](../README.md), [CONTRIBUTING](../CONTRIBUTING.md), and the
  [documentation index](index.md) as the sources of truth.
- Before resuming an item, name the owner, target environment, approved scope,
  data-retention boundary, and rollback or recovery boundary.
- Preserve encrypted credentials, existing identities, backups, unrelated hosts,
  networks, disks, and operator-managed resources.
- Keep TLS and SSH validation enabled. Do not use permissive security settings,
  silent retries, public ingress, or destructive reset/reinstall operations to
  hide a failed prerequisite.
- Record real results separately from mocks and read-only checks. Never present a
  configured integration as an operationally verified integration.
- For development and demo work, add a **development simulation contract** to
  the item or its owning design page: fixture identifier, synthetic inputs,
  permitted local state, simulated dependencies, expected evidence, cleanup,
  retention, and an explicit `external_actions: false` assertion. A completed
  fixture path is test evidence only; it never satisfies the item's production
  approval, target, provenance, security, recovery, or live-evidence condition.
  An executor request may select one such fixture with
  `--development_fixture=SCENARIO`; the selection creates no target or service
  action and never changes the row's real completion requirements.
- Apply the `aap-user-success-review` guardrail to every user-facing dashboard,
  CLI, form, install, scenario, recovery, or documentation change. Provide a
  novice-friendly safe path, precise expert detail, accessible controls, and
  actionable failure guidance without weakening approval or secret boundaries.
- Reassess product direction when verified user feedback, supported product
  capability, scenario scope, or documented model capability changes. Do not
  claim automatic awareness of model upgrades or external changes; record
  material new ideas as ordered open roadmap work when that evidence is present.
- Do not commit, push, merge, publish, schedule actions, create provider
  resources, or incur charges without separate explicit approval.
- During an executor run, move a blocked or failed row unchanged to
  **Deferred after executor blocks or failures** at the end of this roadmap,
  record the reason in the execution log, and assess the next row. Do not
  automatically retry external or mutating work.

## Priority 0 — product trust, safety, and a coherent user surface

These items precede new integration scope. A polished dashboard or RHIS adapter
is unsafe or misleading until operation state, authority, provenance, and the
advertised command surface are clear.

### Recommended delivery sequence

The following open rows make the requested improvement path explicit. This is
dependency order, not permission to bypass any row's stated owner or approval
condition.

| Sequence | Open work | Why it comes next |
|----------|-----------|-------------------|
| 1 | RM-CONTRACT-01, RM-AUTO-01, then RM-CONFIG-01 | Normalize operation contracts, complete the scoped approval handoff, and establish configuration ownership before adapters can persist or consume operational state. |
| 2 | RM-INSTALL-01 through RM-INSTALL-03, then RM-01C / RM-03 | Give every operation the same readiness, progress, dependency, recovery, and state foundation before modularizing or porting it. |
| 3 | RM-REFACTOR-01 through RM-REFACTOR-04 | Separate dashboard, scenario, add-on, and test responsibilities while preserving their existing public behavior. |
| 4 | RM-PYTHON-PORT-01 | Port one proven Bash capability at a time behind a parity contract; retain the complete Bash `aap-demo` command until each capability is verified. |
| 5 | RM-SCENARIO-06, then RM-DEMO-01, RM-POC-01, RM-CONSULTING-01, RM-AAS-01, RM-ESD-01 through RM-ESD-04, and RM-EDU-01 | Deliver differentiated workflows after the common control plane and migration boundaries are trustworthy. |

### Current local-first queue

This queue identifies the smallest safe increments that can advance without a
live target, secret, provider, or product mutation. It does not override the
full rows' owner and evidence requirements. A completed increment is not a
completed roadmap row.

| Order | Row | Next bounded local increment | Full-row boundary that remains |
| --- | --- | --- | --- |
| 0 | RM-SUPPLY-03 | Completed this session: inventory local collection metadata and content digests without a registry request; reject automatic public-Galaxy intake in executable paths. | Inventory and disposition of CI, AAP execution environments, PAH/mirror caches, jobs/targets, and owner-approved recovery decisions. |
| 1 | RM-PYTHON-PORT-01 | Completed this session: record the read-only `status` migration contract and verify its registry. Next: a shared non-live Bash/Python fixture comparison. | Supported-host matrix and a capability-by-capability legacy-removal decision. |
| 2 | RM-CONTRACT-01 | Extend non-secret decision-contract coverage only where existing CLI/dashboard fields have a defined local boundary. | Cross-surface owner policy, renderer, retention, recovery, and exception decisions. |
| 3 | RM-UX-01 | Add local regression coverage for narrow, zoomed, long-value, and keyboard-visible dashboard controls. | Approved Red Hat asset source and supported browser/viewport matrix. |
| 4 | RM-SUCCESS-02 | Reconcile indexed user-facing command examples, How To paths, glossary definitions, and safe failure guidance. | Documentation owner, review cadence, diagram convention, and supported-version policy. |
| 5 | RM-AI-02 | Build only a local, non-secret integration-status schema and fixture surface. | Approved product/model/version matrix, data, identity, egress, retention, capacity, and support decisions. |

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|
| RM-SUPPLY-03 | Complete Galaxy-incident collection inventory, provenance review, and approved internal-content recovery | Ansible Community/Red Hat publishes applicable incident indicators; named content, security, PAH, CI, and customer-environment owners approve retention, source/mirror, credential-rotation, and remediation decisions | Redacted inventory covers hosts, CI, AAP projects, execution environments, PAH/mirror caches, versions, digests, install windows, and executed targets; each potentially exposed artifact has an independently reviewed identity/content comparison and disposition; approved PAH/mirror recovery rejects public fallback, ranges, mutable sources, unreviewed dependencies, and changed content; credential/target actions occur only under their separate owner-approved recovery plans |

## Priority 1 — safe scenario-dashboard foundation

The [RHIS scenario dashboard reference architecture](rhis-scenario-dashboard.md)
defines the target design. These increments first create a useful local,
simulated experience; they do not authorize customer deployment or live RHIS
automation.

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|

## Priority 2 — highest-value infrastructure lifecycle work

The guarded **Satellite Bootc Lifecycle Intake** workflow is now a real AO
entry point: a manual AO launch opens a bounded AAP implementation-contract
survey and then stops at an AO approval. The survey records the selected
immutable RHEL source plus separate references for builder, registry/repository,
signing/verification, retention, and rollback-window approvals. It is not itself
an approval, does not retain secrets, and does not build or change anything. The
next manual AO workflow, **Satellite Bootc Read-Only Preflight Review**, now
collects bounded signature, destination, Satellite-capability, builder-design,
storage, and rollback evidence before its own approval. It makes no external
connection, so live prerequisite verification remains blocked until named
endpoints, owner authority, and scoped credentials exist. The following manual
AO build-design workflow now records only approved builder, registry/signing
credential-object, SBOM/provenance, scan, retention, and change references before
its own approval. It cannot resolve credentials or build an image. The ranked
work below is what remains before it can safely automate an immutable-image
lifecycle. It is ordered by value and dependency, not by ease.

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|

## Priority 3 — guarded integrations and observability

These ordered items define a host-operated service lifecycle for the scenarios
that may create remote systems. Collection is explicit, least-privilege,
redacted, and time-bounded; it is not permission for silent telemetry, remote
remediation, customer-data retention, or ongoing managed service.

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|

## Priority 4 — platform reach, release, and remediation expansion

These items are valuable after the preceding control-plane and lifecycle
foundations because they depend on the same ownership, telemetry, and evidence
boundaries.

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|

## Resuming an item

Open a new task with exactly one row ID, the named owner, and its unblock
condition. Include the approved target and whether the work may inspect,
mutate, spend, schedule, publish, or tear down resources. The task must state
the evidence it will collect and the condition that stops the work safely.

For live work, use an approved disposable environment where possible. For an
existing environment, begin with read-only inspection and stop when ownership,
backup, entitlement, or recovery evidence is missing.

## Non-goals

- Production deployment patterns or claims of production certification.
- Public exposure of local demo services.
- Plaintext retained credentials, silent telemetry, or automatic support uploads.
- Bypassing supported Red Hat installers, maintenance checks, certificate
  validation, host-key validation, or operator ownership.
- Creating provider resources faster than their security, qualification, backup,
  cost, and teardown controls can support.

## Deferred after executor blocks or failures

These rows remain open. The executor moved them here after recording their
specific redacted blocker, then continued assessment from the next roadmap row.

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|
| RM-PYTHON-PORT-01 | Incremental Bash-to-Python command migration with compatibility boundary | The phase-one command-only option-provenance registry and the first versioned read-only `status` migration record are delivered; RM-CONTRACT-01, RM-CONFIG-01, RM-REFACTOR-03, and RM-REFACTOR-04 still define the parity contract, while maintainers approve the per-command migration registry, supported-host matrix, and removal decision for each legacy capability | Each Bash command has a versioned input/output/state/safety/side-effect contract and side-by-side non-live fixture evidence before its Python implementation becomes default; migrate read-only status/diagnostics/readiness/reports first, then configuration/environment/dependency paths, add-on lifecycle wrappers, dashboard-launched operations, AAP/AO/Satellite adapters, and finally full-demo/Lightwell/rebuild flows; preserve the complete Bash `aap-demo` command and any required `aap-demo-v2` planning shim until the Python path passes parity, failure, recovery, idempotency, and secret-redaction tests; Ansible assets remain declarative rather than being rewritten as Python |
| RM-CLI-INSTALL-01 | Generated v2 installer profile catalog and guided command parity | RM-PYTHON-PORT-01, RM-CONTRACT-01, and scenario/product owners approve a normalized profile catalog, supported-host matrix, required consent/survey flow, secret-reference ownership, dependency policy, recovery model, and v1-to-v2 parity order | `aap-demo install list/describe/plan/apply` exposes one generated catalog for each supported product, system, and scenario; it distinguishes planning from mutation, shows exact prerequisites, stable flags, examples, dependency/credential references, approval/recovery steps, and local dashboard destination; every migrated profile has side-by-side v1/v2 fixture, invalid-input, idempotency, secret-redaction, failure/recovery, and help/documentation tests before it becomes the default |
| RM-RHOKP-01 | Shared Red Hat Offline Knowledge Portal (RHOKP) | A local RHOKP dashboard display and non-secret content-intake contract are available in every scenario, but product, content, legal, and brand owners must still approve the exact offline content set, source/license/provenance rules, supported-version matrix, update/import path, local access model, retention, scenario/demo taxonomy, and official-asset use | The self-contained portal serves only approved, versioned, attributed content and aap-demo-authored guidance with offline search, How To, glossary, examples, and architecture diagrams; its reviewed importer resolves only the approved Vault-backed authentication profile, has no runtime external fetches outside that explicit import, never exposes credentials, rejects unpinned or disallowed content, reports freshness/provenance, and passes accessibility, offline, redaction, update, contextual-link, no-network, and failed-auth tests |
| RM-01C / RM-03 | Complete the approved dashboard/CLI [operation and state contract](operation-state-contract.md) | The invoking user records scoped ESD consent during create; implement explicit retry and recovery adapters | Equivalent requests behave consistently; concurrent and unauthorized requests fail safely; the same state names appear in CLI and browser output, with tested cancellation, retry, retention, and recovery behavior. |
| RM-DEP-01 | Complete the declared per-service dependency catalog | Maintainer approves package/version policy for every supported host, binary, Python package, and external client | Every command and add-on declares its local executable and service prerequisites, resolves only approved host packages on explicit request, retains vendor/source boundaries for CRC/`oc`/external clients, and has positive and missing-dependency tests. |
| RM-SUPPLY-01 | RHIS source provenance and adapter boundary | Local product, security, and legal owner `shaddgallegos` / `sgallego` authorizes local-only upstream usage, immutable source, and image trust policy; external publication remains out of scope | Approved upstream revision/digest policy, license/provenance review, SBOM evidence, no vendored upstream content without approval, and an adapter test proving only allow-listed revisions and images run. |
| RM-SUPPLY-02 | Experimental AAP 2.7 RHIS provisioner fork and catalog | RM-SUPPLY-01 approval, a reviewed image-digest/SBOM/signature/vulnerability policy, and catalog-extraction approval. The private `aap-demo/rhis-provisioner-27` `aap-2.7-experimental` branch, nineteen immutable builder mirrors, AAP 2.7 compatibility contract, and local image builds now exist but are experimental evidence—not release approval. | The clean fork contains no credentials or local inventory; its Containerfile/build inputs pin the AAP 2.7 dependencies; SBOM, signature and vulnerability evidence are retained; an offline inspection produces an allow-listed non-secret install catalog; positive and incompatible-version tests prove the catalog never runs the container. |
| RM-SCENARIO-01 | Simulated Demo dashboard minimum viable product | RM-01C / RM-03 and product-owner approval of the simulated-only scope | One role-scoped Demo route offers a versioned catalog, schema-driven non-secret form, deterministic mock run, bounded latency, redacted event stream, reset, and tests proving no external connection or destructive action. |
| RM-SCENARIO-02 | Scenario state, pre-flight, and lease controls | RM-SCENARIO-01 plus owner approval for state retention, TTL, and teardown semantics | Immutable deployment correlation ID, redacted pre-flight report, expiry warning, approval-gated teardown request, failure/retry behavior, and cleanup evidence for synthetic state. |
| RM-SCENARIO-03 | Scenario RBAC, SKU gates, and tenant-workspace projection | RM-RBAC-01, RM-RBAC-02, RM-TENANCY-01, plus approved identity/SKU source, scenario-role mapping, workspace projection, and access-retention policy | API—not browser-only—enforces scenario, capability, SKU, tenant, workspace, node, and TTL limits; direct-route, cross-workspace, cross-tenant, stale-membership, and least-privilege negative tests pass. |
| RM-ESD-01 | Artifact-first RHIS container catalog extraction, configuration compiler, and Git proposal | RM-SUPPLY-01 plus an approved immutable RHIS image digest, read-only extraction contract, pinned schema/renderer revision, and project-branch ownership model | The extractor inventories only allow-listed non-secret metadata without starting a container; the dashboard renders only reviewed template artifacts, schema results, checksums, and a reviewable diff; it proposes a non-secret branch/PR and rejects arbitrary templates, commands, private keys, passwords, pull secrets, and tokens. |
| RM-ESD-02 | Dependency-aware RHIS topology and deep pre-flight | RM-ESD-01 plus approved target-boundary and pre-flight policy | The catalog guides the provisioner → IdM → Satellite → AAP/workload dependency order; redacted checks cover DNS forward/reverse, NTP, ports, SSH host keys, least-privilege sudo, subnet/IP conflicts, capacity, Satellite prerequisites, image/source revision, and generated artifacts. |
| RM-ESD-03 | Equivalent simulated and live RHIS execution contracts | RM-ESD-02 plus deterministic fixtures, a named owned-lab scope, and approval of the live change boundary | One versioned workflow accepts the same normalized inputs in both modes; simulation proves no network/destructive access, while live execution requires scoped approval and short-lived secret injection; both emit the same correlation/event contract. |
| RM-SCENARIO-04 | Approved RHIS catalog and execution adapter for an owned disposable lab | RM-SUPPLY-01, RM-SCENARIO-01 through RM-SCENARIO-03, RM-ESD-01 through RM-ESD-03, plus named lab owner, supported RHIS revision, scoped credentials, network boundary, change approval, and teardown authority | Adapter performs pinned checkout, validated configuration rendering, `inventory_update.sh` artifact checks, Git revision correlation, short-lived secret injection, pre-flight, human approval, redacted logs, Grafana correlation, tested TTL/teardown, and failure recovery without exposing secrets. |
| RM-BOOTC-01 | A reviewable bootc implementation contract | Owner approves the supported RHEL 9/10 image source, dedicated builder, destination registry/repository, signing/verification authority, retention, and rollback window | Signed approved manifest; architecture review; explicit owner and recovery boundary; no secret appears in a survey, export, log, or Git |
| RM-BOOTC-02 | Read-only AAP bootc preflight stage after the AO intake | The surveyed evidence template and AO approval now exist; owner still supplies RM-BOOTC-01 evidence plus a scoped AAP-to-builder/Satellite connectivity design | Validates bounded immutable digest selection and rejects unsafe or incomplete evidence; a later live adapter must verify source signature, destination push-only state, Satellite capability, storage, and rollback reference without exposing credentials |
| RM-BOOTC-03 | Isolated reproducible image build and artifact attestation | The build-design survey and AO approval now exist; owner still supplies the approved disposable builder and registry write authority | A later adapter resolves only named Vault-backed AAP credential objects on the isolated builder and retains SBOM, provenance, digest, signature verification, image scan, and redacted build evidence |
| RM-BOOTC-04 | Satellite publication and lifecycle promotion adapter | RM-BOOTC-03 plus Satellite owner approval for one dedicated product/repository/content-view path | One immutable image is published and promoted DEV → TEST → PROD through native Satellite evidence; failure leaves existing content untouched and proves cleanup/retention behavior |
| RM-BOOTC-05 | One disposable canary provision, registration, and validation | RM-BOOTC-04 plus an approved Satellite compute template/image and disposable canary authority | AO approval gates build/publication and canary provision separately; the canary registers into DEV, reports inventory/Insights facts, passes read-only health/compliance evidence, and has an approved delete/recovery path |
| RM-BOOTC-06 | Controlled bootc switch, post-change evidence, and rollback adapter | RM-BOOTC-05 plus documented supported bootc update/rollback semantics for the exact image and platform | AAP captures preflight state, performs one approved canary switch, waits/reboots only when approved, validates the running digest and workload health, and demonstrates a tested rollback or rebuild recovery path |
| RM-BOOTC-07 | AO lifecycle completion and re-synchronization | RM-BOOTC-02 through RM-BOOTC-06 templates exist and the reviewed source revision is available to the AAP control-plane project | AO invokes only named, tested AAP templates; each mutating transition has its own native AO approval; rejection, expiry, duplicate request, and recovery paths are proven; enabling either required add-on re-synchronizes the local workflow without a manual import |
| RM-BOOTC-08 | Disposable RHEL integration validation | RM-BOOTC-07 plus explicit live-lab authority | Automated validation covers Nginx/systemd workload, SELinux labels, narrowly scoped firewalld, certificate rotation, Satellite registration, portal access, report generation, Grafana import, and cleanup on a disposable reporting/canary node |
| RM-04A | Reliable authenticated Lightspeed conversations | Approved disposable AAP/Lightspeed target with private diagnostics | Repeated cold/warm requests, authentication-negative path, timing, and resource evidence |
| RM-04B | Portal chat and a read-only MCP path | Approved Portal/AAP versions and a scoped read-only MCP tool | Browser and backend evidence for authenticated chat, tool result, and rejected unauthorized access |
| RM-04C / RM-04D | Satellite content, Fleet registration, Insights, and inventory synchronization | Satellite owner approves inspection and changes; valid entitlement and retained-backup scope | Native health, actual content/activation-key use, Fleet identities, reporting timestamps, and sync evidence |
| RM-04F | Managed uninstall and complete rebuild | Reconstructible lab, recovery proof, approved backups, and explicit teardown authority | Residue check, rebuild evidence, recovery verification, and preserved unrelated resources |
| RM-04E | Lightwell end-to-end change delivery | Explicit approval for the private PR, webhook, test, and human promotion path | A real approved flow that retains the manual approval and rollback boundaries |
| RM-RBAC-01 | Cross-product identity, authorization, and common role-catalog foundation | Product, security, privacy, and service owners approve the authoritative human/service identity sources; canonical roles and separation-of-duty rules; subject/tenant/scenario/workspace/resource/action policy vocabulary; access request/review/expiry/removal lifecycle; audit retention; and time-bound break-glass policy | A versioned, deny-by-default policy contract evaluates identity, membership, tenant, scenario, workspace, resource, action, and approved conditions at the server/adapter boundary. The catalog distinguishes platform administration, audit, time-bound support, tenant administration, scenario operation, contributor, viewer, and service identities. Direct-route, guessed-ID, stale-session, expired-role, self-approval, service-account, audit, and no-browser-only-authorization tests pass. |
| RM-TENANCY-01 | Cross-scenario tenant RBAC and customer-data isolation foundation | RM-RBAC-01 plus product, security, privacy, and service owners approve the tenant/workspace model; scenario-to-tenant membership; required initial tenant-administrator bootstrap role; customer-data classification; retention, export, deletion, and legal-hold rules; support/break-glass boundary; audit fields; and the local/shared-service exceptions | Server-side policy binds every scenario, API request, saved plan, evidence bundle, log, report, notification, credential reference, and RHIS request to one authorized tenant, scenario, and workspace. Tenant bootstrap creates/binds exactly one tenant-scoped administrator who may manage tenant-local users, roles, and access but cannot reach another tenant or platform-wide administration. Direct-route, guessed-ID, cross-tenant, cross-scenario, stale-membership, support-role, tenant-admin, retention-expiry, export, and break-glass negative tests pass. Demo and Education use synthetic/learner boundaries; PoC, Consulting, AAS, and RHIS reject customer data until its approved tenant classification and lifecycle apply. Browser visibility alone never grants access. |
| RM-RBAC-02 | Native-product role projection, entitlement lifecycle, and access evidence | RM-RBAC-01 and RM-TENANCY-01 plus named AAP, AO, Satellite, Gitea, Grafana, RHIS, and dashboard/API owners approve the least-privilege mapping, group/organization/team model, service-identity ownership, Vault-reference policy, reconciliation authority, and rollback/removal boundary | Reviewed adapters reconcile only allow-listed tenant-scoped native product roles and service identities; they record redacted request, approval, configured, verified, review, expiry, and removal evidence. Cross-product, cross-tenant, duplicate-entitlement, direct-native-API, JML, service-account-rotation, break-glass-expiry, and repeat-safe removal tests pass without exposing a credential value. |
| RM-05A | Dashboard visual redesign | Scoped product-design and accessibility approval | Reviewed, accessible browser implementation that preserves guarded operations |
| RM-05B | Front-page inventory, usage, and reports | Owner approves fact scope, retention, access boundary, and ansible-cmdb decision | Freshness/incomplete-collection behavior and protected report access against real scoped facts |
| RM-FLEET-01 | Fleet Reporting as a first-class tested add-on | Agreement on add-on lifecycle, dashboard readiness checks, and disable/zero behavior | `enable`, `disable`, scenario contract, dashboard/API smoke, shell/Python/Ansible/schema checks, and CI coverage all pass |
| RM-FLEET-02 | Approved live telemetry profile | Owners supply Prometheus/Loki endpoints, authentication, retention, labels, Grafana data-source provisioning, and audit-minimization requirements | Reviewable opt-in profile with redacted status, negative access tests, and a repeatable lab deployment |
| RM-EXEC-01 | Approved cross-scenario service-materialization adapters | Each service owner approves the exact disposable environment, AAP/AO/Satellite/Gitea/Grafana object contract, Vault-backed credential reference, scoped authorization, retention, recovery, and teardown boundary for the selected scenario | One idempotent adapter per approved service consumes only named encrypted-Vault references, materializes only allow-listed scenario objects, records redacted evidence, and proves no cross-environment or unintended credential/object change; the local synthetic harness remains non-live test evidence only |
| RM-FLEET-03 | Durable bounded triage evidence | Owner approves local persistence, retention, and any off-host EDA integration | Locked transactional store, concurrent-write tests, expiry/cleanup behavior, and authenticated mTLS path with narrow SELinux/firewalld policy where external transport is used |
| RM-FLEET-04 | Separately reviewed remediation adapters | One disposable canary platform and signed approval-record format are approved | One adapter at a time with preflight, native approval, rollback, post-change evidence, and no-change rejection tests |
| RM-06 | Host and runtime parity matrix | Approved Linux, macOS, native-Windows, and WSL qualification environments | Generated capability matrix and real-host result for each advertised combination |
| RM-07 | Release and supply-chain artifacts | Release scope, signing identity, artifact storage, and publication authority | Signed/checksummed artifacts, SBOM, supported-version matrix, and upgrade notes |
| RM-08B–H | Private provider connectivity and lifecycle controls | Customer/provider authority, private connectivity, charge approval, backup ownership, and teardown policy | Per-provider live evidence for safe create, integration, power control, recovery, cost controls, and teardown |
| RM-09 | External-tool failure-injection matrix | Owner selects supported provider/tool response policies | Focused timeout, permission, malformed-response, and retry tests that match the approved contract |
| RM-10 | Credential rotation and recovery execution | Credential owner, target environment, consumer-update plan, and rollback authority | Readback verification, consumer update, rollback result, and redacted evidence bundle |
| RM-11 | Firewall, SELinux, and access safeguards | Enabled environment and owner-approved flow matrix, plus the approved first-use SSH fingerprint source for each non-local-lab endpoint | Enforcing-mode positive/negative access tests, persistence, rollback, and scoped cleanup evidence; remote/customer endpoints require `verify` or `strict` SSH trust with a named fingerprint source, while local-lab TOFU remains explicitly labelled and never silently extends to a customer target |
| RM-DOC-01 | Resolve remaining documentation/implementation drift | Maintainer review of claimed phase status and supported-version scope | Architecture pages describe delivered behavior accurately, have no empty phase sections, and link to the governing tests |
| RM-RELEASE-01 | Release/supply-chain readiness for reporting and bootc components | Release owner, signing identity, dependency policy, and supported-version scope | SBOM/provenance, hash-locked operational dependencies, version matrix, tested upgrade/rollback path, and publication approval |
| RM-SCENARIO-05 | Product-owned expansion of the scenario taxonomy | Product owner approves the audience, target boundary, retention policy, and success criteria for each proposed day-2 operations, regulated-validation, or edge-fleet profile | Each accepted profile has a distinct purpose and safety boundary, versioned non-secret intake, dashboard/CLI description, no-live-action tests, positive selection tests, and a documented decision not to duplicate or remove an existing profile |
| RM-SCENARIO-06 | Shared scenario lifecycle, readiness, and redacted evidence bundle | The local lifecycle/readiness foundation is delivered; product owner must approve evidence fields, retention, export recipients, and the boundary between local planning and an action adapter | Every profile reports plan/validate/approve/configure/run/verify/clean-up state; readiness names missing prerequisites; exports redact protected values; idempotent and negative tests prove no profile can invoke an external action |
| RM-DEMO-01 | Guided Demo story mode and synthetic-data reset | Demo owner approves the synthetic data model, reset retention, presenter roles, and any AAP template boundary | Story/checklist, business-outcome cards, and reset evidence are reproducible; reset affects only identified synthetic local data; role, no-live-action, and repeat-run tests pass |
| RM-POC-01 | PoC acceptance-evidence tracker | Evaluation owner approves criteria schema, metric sources, evidence retention/export recipients, and disposable-lab boundary | Criteria, success metrics, capacity estimate, time-box, and redacted export have validation and expiry tests; unsupported customer connectivity and protected evidence export fail closed |
| RM-CONSULTING-01 | Consulting discovery, decision, risk, and handoff workspace | Engagement owner approves the assessment taxonomy, customer-data classification/retention, handoff recipient, and connection boundary | Versioned discovery and decision/risk records have access/redaction/retention tests; generated handoff is reviewable; no customer connection or credential materialization occurs |
| RM-SCENARIO-07 | Scenario isolation contract and local workspace registry | RM-TENANCY-01 and product/security owners approve the isolation level, host/VM/namespace/storage/network model, naming/port registry, org/team/user RBAC model, log and data retention, lifecycle ownership, and shared-service exceptions | Each scenario receives a unique tenant-scoped local workspace identity, dashboard port, state/log roots, network boundary, and access model; tests prove no scenario or tenant can read or overwrite another scenario's state, dashboard, repository, Grafana data source, log, network attachment, VM, or RBAC records; capacity, cleanup, and concurrency behavior are documented and tested before any scenario-specific service is created |
| RM-AUTO-01 | Unified approval-survey profiles and roadmap-executor handoff | The local owner has approved the version-1, 24-hour, local/simulated-only policy; executor consumption and redacted evidence still need an adapter | CLI and dashboard share the versioned local contract; safe answers persist idempotently as encrypted references; unsupported, expired, global, secret-like, and live values fail closed; each executor run consumes only the matching scoped approval and records redacted evidence |
| RM-CONTRACT-01 | Cross-surface deployment and feature-operation contract registry | A local non-secret CLI foundation now validates decision references, bounded choices, retention, immutable RHIS digest shape, and `external_actions: false`; every existing contract explicitly declares `cli` as its only renderer. Product, security, support, and service owners still approve the common fields, operation taxonomy, additional renderer applicability, reference-only secret policy, retention, evidence, recovery, and exception rules | A machine-readable registry classifies every create/deploy/redeploy/repair/clean/destroy, add-on, dashboard blueprint, scenario/RHIS, AAP/AO, service-materialization, and remediation entry point as local-only, simulated, read-only, or changing; approved CLI plans, dashboard forms, AAP surveys, AO review metadata, and playbook variables render from the same record where applicable; validation proves no secret collection, renderer drift, unclassified mutating entry point, missing recovery/retention boundary, or unsupported external action |
| RM-CONFIG-01 | Repository-wide legacy variable ownership and normalization | Maintainer approves the migration and deprecation policy for Bash compatibility, v2 schema settings, add-on-specific environment overrides, and Vault-reference ownership | Every supported non-schema variable has one owner, normalized name, type/default, storage boundary, consumer, deprecation path, and positive/negative idempotency test; unknown secret-like values fail closed, actual values remain in named encrypted-Vault entries, and Bash/v2 configuration resolution has parity evidence |
| RM-INSTALL-01 | Shared install readiness assessment and reviewed plan preview | RM-CONTRACT-01 plus product-owner approval of the common required/optional check vocabulary, supported host matrix, capacity-estimate model, and scenario/add-on plan fields | Every `create`, `deploy`, `redeploy`, `repair`, scenario, RHIS catalog, add-on, and dashboard blueprint path can render a non-mutating readiness report and exact reviewed plan: selected versions/components, prerequisites, capacity impact, approvals, estimated phases, recovery boundary, and explicit missing/optional state; repeat-run and no-change tests pass |
| RM-INSTALL-02 | Phase-aware install progress, safe resume, and rerun reconciliation | RM-01C / RM-03 defines all operation checkpoints, interruption/recovery states, journal retention, and retry authority | CLI and dashboard expose a shared phase timeline with current action, elapsed time, redacted logs, safe cancellation status, and actionable next step; a bounded resume reconciles only incomplete safe phases, names reused/skipped/changed state, rejects unsafe retry, and has interruption/concurrency/idempotency tests |
| RM-INSTALL-03 | Human-readable dependency and optional-feature lifecycle surface | RM-DEP-01 supplies the declared dependency catalog and add-on owners approve each feature's readiness/disable semantics | The install experience reports each prerequisite and feature as not selected, ready, installing, configured, verified, deferred, blocked, or failed; it explains why, names an approved resolver or vendor step, distinguishes configured from observed health, and proves unavailable/optional dependencies never masquerade as install failures |
| RM-REFACTOR-01 | Dashboard API, operation-service, state, and view decomposition | RM-CONTRACT-01, RM-INSTALL-01 through RM-INSTALL-02, and RM-01C / RM-03 define the canonical operation and state boundaries; maintainers approve module ownership and supported browser/API compatibility | The dashboard separates route handling, operation execution, scenario/RHIS planning, state/query services, and browser views without changing a supported request or bypassing a safeguard; contract, route, accessibility, cancellation, recovery, redaction, and same-input CLI/dashboard tests prove behavior parity |
| RM-REFACTOR-02 | Scenario domain, intake, Vault-reference, and lifecycle separation | RM-CONTRACT-01, RM-CONFIG-01, and RM-SCENARIO-06 define the stable profile and reference boundaries; scenario owners approve the public model/version migration | Profile/schema validation, interactive input collection, approval records, Vault-reference serialization, consumer-binding planning, and lifecycle rendering have separately testable interfaces; recorded state migrates idempotently, no secret leaves the encrypted Vault, and fixture/CLI/dashboard behavior remains compatible |
| RM-REFACTOR-03 | Add-on manifest schema and lifecycle normalization | RM-CONTRACT-01, RM-CONFIG-01, and RM-DEP-01 define approved contract fields, variable ownership, dependency semantics, and migration policy | One validated add-on schema expresses lifecycle, dependencies, owner, action class, data/retention, recovery, supported CLI/dashboard/AAP/AO renderers, and named Vault-reference requirements; every public add-on validates, unsupported renderers fail closed, and existing enable/disable safety behavior has compatibility tests |
| RM-REFACTOR-04 | Injectable operation adapters and compatibility-test architecture | RM-REFACTOR-01 through RM-REFACTOR-03 plus maintainers' approval of fixture, fake-service, and parity-report retention policy | Dashboard, CLI, Bash-compatibility, add-on, and scenario tests invoke named injectable adapters rather than replacing broad application methods; deterministic fixtures cover success, refusal, failure, recovery, idempotency, concurrency, output redaction, and no-action behavior without contacting a target |
| RM-POC-EDU-02 | Single-node PoC and Education learning-lab blueprints | Owners approve the supported single-node component matrix, development/customer subscription entitlement path, external connectivity policy, learner/customer-data classification, organization/team/user roles, disposable-lab duration, and reset/decommission boundary | PoC and Education plans provide distinct guided learning/acceptance workspaces, named single-node capacity limits, selected component inventory, explicit external-connection opt-in, scoped RBAC, and reset evidence; unavailable license, capacity, network, or dependency conditions fail with an actionable explanation and never fall back to another scenario |
| RM-AAS-01 | AAS tenant lifecycle and operational evidence | RM-TENANCY-01 plus service owner approval of tenancy model, identity source, isolation/SLO policy, billing boundary, runbook owner, and offboarding retention | Onboard/offboard plans enforce tenant isolation; scoped SLO, usage, chargeback, and runbook evidence have negative cross-tenant and idempotent lifecycle tests; no tenant is provisioned without an approved adapter |
| RM-ESD-04 | RHIS dependency-aware catalog, deployment plan, lease, rollback, and evidence lifecycle | The release-aware non-secret environment planner is delivered; catalog owner still approves exact repository revision, immutable image digest, signature/SBOM/scan disposition, compatibility matrix, lease policy, installation/rollback adapters, and target authority | Catalog releases, components, dependencies, and typed environment requests resolve locally; preflight reports missing prerequisites; maintenance/rollback/lease plans validate; an approved adapter records redacted deployment evidence and rejects arbitrary installers |
| RM-EDU-01 | Education course, cohort, lab-reset, instructor, and completion workflow | Education owner approves identity source, learner-data classification/retention, grading policy, reset scope, and instructor roles | Course/cohort progress is isolated by identity; reset touches only named lab resources; instructor controls and completion evidence have authorization, retention, and idempotency tests |
| RM-INSTALL-04 | Scenario-specific post-install acceptance and first-use workspace | Scenario owners and disposable-target owners approve the health checks, acceptance criteria, evidence fields, retained-data boundary, external-action limit, and live-qualification matrix for their profile | Each scenario opens a distinct post-install workspace with routes, installed versions, readiness, capacity/security warnings, verified versus configured status, next safe actions, and an acceptance checklist; a repeatable qualification report distinguishes fixture, configured, authenticated-read-only, and owned-lab end-to-end evidence, verifies idempotent reruns where approved, and retains redacted failure/recovery evidence; RHIS, Consulting, and SaaS retain their respective target/tenant/connection boundaries and negative no-action tests |
| RM-INSTALL-05 | Guided failure recovery and redacted installation handoff bundle | Support owner approves evidence scope, retention, access, export recipients, and the escalation/support boundary | Every failed or deferred phase supplies a plain-language reason, safe retry decision, approved remediation path, redacted log location, and support-bundle/handoff summary; the bundle excludes secrets and customer data, has freshness/expiry tests, and cannot execute remediation or upload automatically |
| RM-UX-01 | Shared enterprise dashboard visual-regression and accessibility gate | The responsive native **More tools** disclosure and test-environment dashboard-autostart isolation are delivered; the local owner still identifies the approved Red Hat asset source and supported browser/viewport matrix | Every scenario shell uses the shared design tokens and status/activity primitives; keyboard, zoom, contrast, long-text, reduced-motion, and narrow/wide viewport checks have automated evidence; no unapproved external asset is fetched |
| RM-UX-02 | Scenario-specific guided operational workspaces | Each scenario owner confirms its role tasks, primary evidence, optional integrations, and retention boundary | Demo, PoC, Consulting, AAS, RHIS, and Education each expose a distinct guided workspace with visible local-only state; route, empty-state, repeat-run, and no-unrequested-action tests pass |
| RM-SUCCESS-01 | Cross-surface intuitive interaction and accessibility standard | Product owner approves the supported personas, critical journeys, terminology ownership, and accessibility/browser support baseline | Dashboard, CLI, forms, prompts, and install flows use consistent labels, safe defaults, visible state, field-level validation, keyboard/focus semantics, responsive layouts, and beginner-to-expert progressive disclosure; usability, accessibility, long-value, invalid-input, and recovery-path tests pass |
| RM-SUCCESS-02 | Task-oriented documentation, examples, glossary, and diagram system | Documentation owner approves content taxonomy, source-of-truth ownership, review cadence, diagram conventions, and supported-version policy | Every user-facing capability has an indexed synopsis, appropriate How To, command syntax/examples where applicable, discoverable term definitions, and an accessible diagram only where it improves a complex relationship; links, examples, terminology, and behavior are checked against focused tests |
| RM-SUCCESS-03 | Evidence-driven user-success and product-direction review loop | Product owner approves feedback sources, review owner/cadence, decision record, and the boundary between verified capability changes and speculative ideas | Material verified user feedback, supported-product changes, scenario changes, and documented model-capability changes produce a reviewable journey assessment and prioritized open roadmap update; no automated claim of external/model monitoring is made, and no direction change bypasses product authority |
| RM-AI-01 | Local-AI diagnostic readiness and evidence contract | The local owner selects a reviewed local model and accepts its CPU, memory, disk, retention, and live-check boundary | The dashboard can explicitly enable or disable only the owned local assistant; readiness names missing model/runtime conditions; redacted advisory requests, disable behavior, unavailable-model errors, and opt-in live verification are covered without a hosted provider or automatic target action |
| RM-AI-02 | AI/MCP integration catalog, qualification, and truthful dashboard status | The local-only non-secret status schema and fixture are delivered. Product, security, privacy, and service owners still approve supported AAP, AO, Lightspeed, Satellite, RHDH, local-model, and external-provider version/maturity combinations; data classes; egress; token/identity; cost/capacity; retention; and support boundaries | A versioned catalog labels each integration as unavailable, configured, verified, degraded, disabled, or unsupported and displays product version, model/provider identity, tool count/class, scope, evidence age, maturity, and next safe check without returning a secret or querying automatically; stale, timeout, unsupported-version, unavailable-model, and no-hidden-egress tests pass |
| RM-AI-03 | Policy-enforced MCP tool gateway and per-session authorization | RM-RBAC-01, RM-RBAC-02, RM-AI-02, and owner approval of the tool allow-list, read/write classes, service identity, target scope, approval/recovery, rate/cost limits, audit/retention, and emergency-stop rules | The gateway exposes only reviewed tools to each authorized session; read-only discovery is separate from changing tools; prompt/tool-injection, direct-tool, cross-tenant, stale-token, over-broad-token, secret-exfiltration, approval-expiry, rate-limit, audit, revocation, and fail-closed tests pass. A model never receives standing platform-admin authority. |
| RM-AI-04 | Grounded AI knowledge, response evaluation, and safe diagnostic experience | RM-RHOKP-01, RM-AI-02, and documentation/security owners approve the offline knowledge corpus, provenance/license/update rules, prompt/data-retention policy, supported languages/personas, response-evaluation rubric, and escalation path | Local AI diagnostic and Lightspeed guidance cites approved retrieved sources, distinguishes observed evidence from recommendations, names uncertainty and safe next steps, rejects untrusted instructions and secrets, and has versioned offline retrieval, citation, hallucination, prompt-injection, redaction, latency, accessibility, and regression fixtures; no generated answer changes a target. |
| RM-AI-05 | Governed AO AI-agent workflow and human-approval composition | RM-CONTRACT-01, RM-RBAC-01, RM-AI-03, and AO/service owners approve each model, prompt, MCP toolset, target class, human approval, rollback, evidence, and stop condition | AI steps can propose a bounded plan in AO, but only a separately authorized native approval may request an allow-listed adapter action. Deterministic replay, refusal, timeout, duplicate event, tool failure, human rejection, cancellation, rollback, audit-correlation, and no-unapproved-execution tests pass. |
| RM-UX-03 | Scenario-aware task navigation and next-safe-action workspace | Product and accessibility owners approve the scenario navigation matrix, supported roles, terminology, and action-state vocabulary | Each scenario displays only its relevant primary tasks and optional advanced areas; the landing page names the current state, blocker, evidence freshness, and one next safe action; deep links, keyboard navigation, narrow/zoomed layouts, empty states, and no-action boundaries have automated evidence |
| RM-UX-04 | Guided environment-plan review, topology preview, and resumable non-secret drafts | RHIS catalog owner approves draft retention, review/export boundary, calculated topology fields, and the contract for unavailable catalog data | A multi-system RHIS plan uses progressive steps with field-level validation, a readable node/network/connection summary, a redacted before-save review, safe local draft/resume/delete behavior, and clear distinction between planned, approved, prepared, and verified; dependency, invalid-input, rerun, and no-remote-action tests pass |
| RM-UX-05 | Dashboard presentation-preference boundary | Browser-local density and preferred landing-view controls are delivered. Product, privacy, and tenant owners approve whether any future server-synced, shared, or tenant-specific preference exists, its identity model, retention, export/deletion, reset, accessibility, and telemetry boundary | Presentation settings remain non-secret, resettable, responsive, keyboard-accessible, and separate from authorization, scenario state, operations, and report-capture preferences; unavailable browser storage, malformed values, reset, tenant isolation, no-telemetry, and no-server-write tests pass before any broader preference persistence is introduced |
| RM-UX-06 | Advisory freshness, RBAC task surface, and clear tenant-scope workspace | Product, security, and tenant owners approve the advisory source, four-hour check cadence, cache/retention, failure display, supported RBAC actions, and role-to-action mapping | The dashboard marks advisory evidence fresh, stale, unavailable, or failed; a bounded local timer triggers only approved read-only refreshes; **Roles and tenant scope** explains effective role, scope, evidence age, and next safe action; buttons or menus request only allow-listed, separately authorized actions; timer, offline, stale, direct-route, tenant-isolation, keyboard, and no-hidden-mutation tests pass |
| RM-UX-07 | Customer branding and progressive product navigation | Brand, product, accessibility, privacy, and tenant owners approve supported theme fields, asset sources, tenant inheritance, preview/review flow, retention, and reset/export boundaries | A responsive keyboard-operable side navigation exposes scenario, product, system, feature, and guided-variable areas through progressive disclosure; branding uses approved local assets or text-only defaults, never generated or remote trademark assets; invalid theme, narrow viewport, long option, reset, tenant-isolation, and no-telemetry tests pass |
| RM-OBS-02 | Grafana customer-facing service-health and trend workspace | RM-OBS-01 plus service/customer owners approve each data source, labels, access model, dashboard variables, retention, SLO/KPI definitions, sharing/export policy, and unavailable-signal behavior | Provisioned Grafana views show clearly labelled live versus historical availability, capacity, latency, error, saturation, and trend charts only for approved services; datasource access, empty/unavailable states, tenant filters, redaction, time range, chart accessibility, and repeat-safe provisioning have automated evidence |
| RM-API-01 | Versioned programmatic dashboard and scenario API contract | RM-CONTRACT-01, RM-RBAC-01, RM-TENANCY-01, and API owners approve resource schema, authentication, scopes, rate limits, idempotency keys, version/deprecation policy, audit/retention, and supported action boundaries | Documented versioned endpoints expose redacted status, advisory freshness, scenario plans, tenant-scoped roles, and approved operation requests; OpenAPI/schema, authentication, authorization, cross-tenant, idempotency, retry, rate-limit, redaction, and no-browser-bypass tests pass before a mutating adapter is exposed |
| RM-IDEMP-01 | Full Lightwell/SNO repeat-run reconciliation contract | Maintainers approve retained-resource inventory, safe reuse versus explicit replacement rules, journal retention, destructive-operation boundary, and the disposable qualification environment | Repeated `aap-demo create --lightwell --sno` runs converge without duplicate VMs, AAP/AO objects, credentials, dashboards, routes, or configuration drift; each phase reports reused/changed/deferred state, and fixture plus owned-lab evidence covers interruption, network retry, partial phase, concurrent lock, recovery, secret redaction, and no-unapproved deletion |
| RM-REPORT-01 | Scenario engagement, acceptance, and service-lifecycle reporting | Scenario, privacy, security, service, and customer owners approve report schemas, contact/identity references, data classification, diagram source, evidence retention/export, acceptance/sign-off, branding, and access boundaries | Generated redacted HTML/PDF and machine-readable reports distinguish plan, configuration, verification, and acceptance; Consulting/RHIS include engagement, topology, delivery, integration, and acceptance records; AAS includes tenant lifecycle, SLO, usage, access-review, and offboarding records; Demo, PoC, and Education include their own synthetic-story, criteria, or learning records; schema, redaction, retention, tenant-isolation, repeat-run, and unavailable-evidence tests pass |
| RM-OBS-01 | Host-side remote-service observability and diagnostic contract | Customer/service owner approves named systems, signal classes, collection method, access roles, retention/export recipients, network path, cost, and stop conditions | A versioned read-only integration contract collects only approved performance, availability, logs, reports, and diagnostic evidence; per-target consent, redaction, freshness, unavailable-signal, access-denial, retention-expiry, and no-remediation tests pass |
| RM-RHIS-04 | RHIS feature-consumption and remote deployment observability boundary | RM-SUPPLY-01 through RM-ESD-04, an approved RHIS revision/catalog, and named target/tenant authority define which RHIS services Consulting, RHIS, or SaaS may request | Only allow-listed RHIS capabilities can be selected per environment; feature dependencies, source revision, target scope, owner, approval, telemetry profile, and rollback/decommission plan are correlated without exposing credentials or running an unapproved installer |
| RM-CONSULT-02 | Consulting customer-acceptance handoff and verified disconnect | RM-OBS-01 plus engagement owner approval of acceptance criteria, documentation package, evidence retention, support boundary, and customer-controlled disconnect authority | The host produces redacted acceptance evidence and handoff documentation; customer acceptance freezes the approved evidence set; the integration disconnects, revokes scoped access, stops collection, confirms retention/deletion policy, and proves no further remote polling or action is possible |
| RM-RHIS-05 | RHIS acceptance, documentation, and controlled disconnect lifecycle | RM-RHIS-04, RM-OBS-01, and named owner approval of the deployed-system acceptance, warranty/support, credential-revocation, and recovery boundaries | Each approved RHIS installation has correlated performance/log/report/debug evidence through acceptance; final documentation names ownership and recovery; disconnect removes only aap-demo-managed access and telemetry, retains neither secrets nor uncontrolled target access, and has idempotent retry/negative tests |
| RM-SAAS-01 | SaaS retained-operations, on-demand service, and decommission lifecycle | RM-OBS-01 and service owner approval of tenancy, SLA/SLOs, billing/chargeback, support/on-call, data classification, retention, on-demand service catalogue, customer consent, and teardown authority | SaaS operations retain only approved authenticated connections after acceptance; each on-demand service has entitlement, capacity, approval, audit, rollback, and expiry controls; decommission revokes access, stops telemetry, exports/deletes data by policy, preserves required evidence, and proves tenant isolation and repeat-safe teardown |

## Edit history

- `2026-12-30T20:00:00Z` — Requested by: user — Change: add scenario guides and reporting contract —
  Synopsis: Added six scenario guides and an open, redacted scenario-reporting outcome.
- `2026-12-30T19:58:16Z` — Requested by: user — Change: expand the dashboard, API,
  observability, RBAC, branding, and repeat-run backlog — Synopsis: Added ordered open contracts for
  four-hour advisory freshness, role/tenant actions, customer-safe branding/navigation, Grafana trend
  views, programmatic APIs, and full Lightwell/SNO idempotency.
- `2026-12-27T22:53:32Z` — Requested by: user — Change: complete the local code-quality baseline —
  Synopsis: Removed RM-QUALITY-01 after fixing formatter and credential-fixture scanner failures.
- `2026-12-25T21:45:17Z` — Requested by: user — Change: audit idempotency, setup tests, and
  integration wiring — Synopsis: Prioritized the existing scenario-qualification and host-access rows
  with explicit owned-lab, evidence-state, idempotency, and remote SSH-trust requirements; no
  unavailable live cluster was represented as verified.
- `2026-12-15T17:59:24Z` — Requested by: user — Change: capture unfinished work from
  our discussions in priority order — Synopsis: Added the dependency-ordered bootc lifecycle
  completion plan and the remaining Fleet Reporting, documentation, remediation, and release work.
- `2026-12-16T19:04:31Z` — Requested by: user — Change: make each RM-BOOTC-01 decision an
  approval survey — Synopsis: Recorded the implemented six-field Bootc contract intake while
  retaining the named-owner and evidence blockers for real automation.
- `2026-12-16T20:13:40Z` — Requested by: user — Change: proceed with the next Bootc stage —
  Synopsis: Recorded the non-deploying preflight-evidence and AO-approval assets while
  retaining owner-controlled live-verification blockers.
- `2026-12-16T20:19:53Z` — Requested by: user — Change: proceed — Synopsis: Recorded the
  credential-reference-only Bootc build-design survey and AO boundary while retaining the
  owner-controlled builder and registry execution blockers.
- `2026-12-17T17:28:51Z` — Requested by: user — Change: reorganize and add product improvements to
  the roadmap in order of precedence and impact — Synopsis: Reordered open work by safety and product
  impact; added command-surface, scenario-dashboard, evidence, quality, and RHIS provenance outcomes;
  and recorded removal-on-completion maintenance rules.
- `2026-12-17T17:35:35Z` — Requested by: user — Change: add Enterprise Software Distribution RHIS
  improvements to the roadmap — Synopsis: Added artifact-first configuration/Git review, dependency-aware
  topology and pre-flight, equivalent simulated/live execution, and correlated adapter recovery outcomes.
- `2026-12-17T18:41:30Z` — Requested by: user — Change: proceed with the authorized roadmap item —
  Synopsis: Linked the open operation-state outcome to its owner-review draft without marking it complete.
- `2026-12-17T18:53:40Z` — Requested by: user — Change: approve the operation-state contract and proceed —
  Synopsis: Recorded the approved contract and its delivered shared-state foundation while retaining the unfinished
  cancellation, retry, retention, and recovery work as open.
- `2026-12-17T19:07:30Z` — Requested by: user — Change: resolve or install service dependencies —
  Synopsis: Added the open dependency-catalog outcome and its complete per-service evidence boundary.
- `2026-12-17T19:19:01Z` — Requested by: user — Change: proceed —
  Synopsis: Recorded the delivered safe-checkpoint cancellation boundary while retaining retry, retention, and
  recovery as open work.
- `2026-12-17T19:21:41Z` — Requested by: user — Change: proceed —
  Synopsis: Recorded delivered bounded redacted operation retention while retaining explicit retry and recovery work.
- `2026-12-17T19:55:22Z` — Requested by: user — Change: update the RHIS provisioner to AAP 2.7,
  mirror it to Gitea, and catalog its components — Synopsis: Updated the open experimental outcome with
  the completed private source mirrors, AAP 2.7/AO contract, and local image-build evidence; retained
  provenance approval, image evidence, and inspected-catalog extraction as the remaining blockers.
- `2026-12-17T20:57:15Z` — Requested by: user — Change: requeue blocked or failed roadmap items —
  Synopsis: Moved the active blocked operation-contract row to the deferred end section and recorded
  executor behavior that continues with the next safe item.
- `2026-12-18T02:46:35Z` — Requested by: user — Change: aap-roadmap-executor —
  Synopsis: Deferred the experimental RHIS provisioner/catalog and dependent
  scenario/ESD rows because their prerequisite evidence remains unavailable.
- `2026-12-17T21:23:02Z` — Requested by: user — Change: aap-roadmap-executor —
  Synopsis: Deferred the dependency-catalog row after confirming its missing maintainer policy approval.
- `2026-12-17T21:29:41Z` — Requested by: user — Change: collect ESD approvals and credentials before create —
  Synopsis: Replaced the named-owner ESD approval blocker with invoking-user scoped consent collected at create.
- `2026-12-17T22:22:37Z` — Requested by: user — Change: add all proposed project improvements to the roadmap —
  Synopsis: Made the existing command-surface, capability, evidence, quality, RHIS provenance, and ESD work
  sequence explicit without duplicating rows or claiming delivery.
- `2026-12-17T22:24:03Z` — Requested by: user — Change: aap-roadmap-executor run the next five components —
  Synopsis: Recorded the executor assessment; local owner authorization later returned the five rows to
  active priority order.
- `2026-12-18T03:23:16Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Deferred
  the first five Bootc lifecycle rows after their specific owner and live-boundary approvals were
  confirmed absent.
- `2026-12-18T03:25:26Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Deferred
  the remaining Bootc chain and first guarded integration rows after their required owned-lab and
  approval evidence was confirmed absent.
- `2026-12-18T03:26:59Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Deferred
  the Satellite, Lightwell, rebuild, dashboard, and report rows after their owner-controlled approval
  evidence was confirmed absent.
- `2026-12-18T03:30:01Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Deferred
  Fleet Reporting, telemetry, triage, remediation, and parity rows after their required agreements,
  target scopes, and qualification evidence were confirmed absent.
- `2026-12-18T03:32:43Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Deferred
  release, provider, failure-injection, credential-recovery, and host-access rows after their
  required authorities and target evidence were confirmed absent.
- `2026-12-18T04:24:04Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Deferred
  documentation-review and release-readiness rows after their required maintainer and release-owner
  decisions were confirmed absent.
- `2026-12-18T04:32:29Z` — Requested by: user — Change: automate approvals with an agnostic,
  idempotent survey — Synopsis: Added the remaining versioned approval-survey and executor-handoff
  outcome without treating a blanket approval as an external-action grant.
- `2026-12-18T04:39:54Z` — Requested by: user — Change: normalize project variables,
  automation, and idempotency — Synopsis: Added the remaining legacy Bash and add-on variable
  inventory as the next reviewable configuration-normalization outcome.
- `2026-12-18T05:04:46Z` — Requested by: user — Change: improve help and differentiate
  scenarios — Synopsis: Added the product-owned scenario-taxonomy expansion outcome after
  documenting the distinct supported profiles.
- `2026-12-18T14:51:14Z` — Requested by: user — Change: Proceed with RM-AUTO-01 —
  Synopsis: Recorded the approved local-only policy and retained the row for the unimplemented
  executor-consumption and redacted-evidence adapter.
- `2026-12-18T15:01:19Z` — Requested by: user — Change: proceed and do all —
  Synopsis: Added ordered shared, Demo, PoC, Consulting, AAS, ESD, and Education outcomes with
  explicit ownership, data, target, recovery, and test evidence boundaries.
- `2026-12-18T15:10:31Z` — Requested by: user — Change: please proceed —
  Synopsis: Recorded the delivered local lifecycle/readiness foundation while retaining the
  evidence-export and action-adapter work as open, approval-gated scope.
- `2026-12-18T15:19:10Z` — Requested by: user — Change: replace ESD with RHIS —
  Synopsis: Replaced the public scenario naming with Red Hat Infrastructure Standard while
  preserving the stable roadmap identifier.
- `2026-12-18T15:42:49Z` — Requested by: user — Change: implement RHIS catalog selection
  and per-component configuration — Synopsis: Recorded the delivered local planner increment and
  explicit read-only container-catalog extraction while retaining immutable-container, adapter,
  target, and rollback evidence as open work.
- `2026-12-18T16:15:02Z` — Requested by: user — Change: audit compatibility, remove obsolete
  duplication, and update features — Synopsis: Pinned Python 3.9-compatible build tooling, built and
  smoke-tested both package artifacts, and retained remaining release-evidence work.
- `2026-12-18T17:06:52Z` — Requested by: user — Change: implement release-aware RHIS catalog
  and environment files — Synopsis: Retained RM-ESD-03 for immutable-artifact approval and the
  execution adapter while recording the delivered local release/component planner increment.
- `2026-12-19T16:55:54Z` — Requested by: user — Change: improve the enterprise dashboard and add
  controllable local AI diagnostics — Synopsis: Added ordered UX, scenario-workspace, and local-AI
  evidence outcomes that retain approved-asset, local-model, and no-unrequested-action boundaries.
- `2026-12-19T21:43:01Z` — Requested by: user — Change: define remote-service monitoring,
  acceptance, disconnect, retained SaaS operation, and decommission requirements — Synopsis: Added
  dependency-ordered observability, RHIS, Consulting, and SaaS lifecycle outcomes with explicit
  authority, retention, least-privilege, acceptance, disconnect, and teardown evidence.
- `2026-12-20T17:41:55Z` — Requested by: user — Change: add all proposed pre- and post-install
  experience improvements — Synopsis: Added ordered readiness/plan, phase/resume, dependency and
  feature state, scenario acceptance, and guided recovery/support outcomes without claiming them
  implemented.
- `2026-12-20T17:54:27Z` — Requested by: user — Change: make intuitive, documented, accessible
  user success a durable project rule — Synopsis: Added the user-success guardrail plus ordered
  interaction, documentation, and evidence-driven direction-review outcomes.
- `2026-12-20T17:58:33Z` — Requested by: user — Change: run aap-roadmap-executor —
  Synopsis: Assessed the first five active rows and requeued expired-approval, policy,
  cross-path planning, recovery-contract, and dependency-contract blockers without starting
  external work.
- `2026-12-20T19:03:08Z` — Requested by: user — Change: run aap-roadmap-executor —
  Synopsis: Assessed and requeued the next five scenario rows because their product, data,
  retention, target, and action-boundary decisions remain unspecified; added the development
  simulation-contract rule and explicit executor fixture selection for local validation.
- `2026-12-20T20:04:33Z` — Requested by: user — Change: isolate scenario workspaces and align
  PoC/Education learning labs — Synopsis: Added the prerequisite isolation contract and the
  dependent single-node learning-lab outcome without claiming tenant or service isolation exists.
- `2026-12-21T00:17:21Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Assessed and requeued five scenario, learning-lab, AAS, RHIS, and Education rows because
  their required ownership, data, artifact, and operational-boundary decisions are not recorded.
- `2026-12-21T00:28:01Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Assessed and requeued five installation, recovery, dashboard, workspace, and user-success rows
  because their acceptance, evidence, asset, task, retention, and accessibility decisions are not recorded.
- `2026-12-21T18:15:43Z` — Requested by: user — Change: improve dashboards — Synopsis:
  Added scenario-aware task navigation and progressive RHIS plan-review/draft outcomes without
  claiming an external action, catalog extraction, or deployment capability.
- `2026-12-21T19:38:16Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Requeued five foundation rows after recording their unresolved governance, local-AI, accessibility,
  and RHIS draft-policy decisions.
- `2026-12-21T20:40:16Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Requeued five guarded observability and lifecycle rows after recording their owner, artifact,
  telemetry, retention, acceptance, and decommission-policy blockers.
- `2026-12-21T20:45:40Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Requeued five approval, configuration, and install-foundation rows after recording their scoped
  approval, policy, checkpoint, and dependency-catalog blockers.
- `2026-12-22T00:17:49Z` — Requested by: user — Change: add a Red Hat Offline Knowledge Portal —
  Synopsis: Added the planned RHOKP outcome with offline, provenance, licensing, accessibility,
  update, and no-external-fetch evidence requirements.
- `2026-12-22T00:19:27Z` — Requested by: user — Change: make RHOKP available everywhere —
  Synopsis: Expanded RHOKP to a shared portal and contextual knowledge surface for every dashboard,
  scenario, and demo.
- `2026-12-22T00:21:51Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Assessed and requeued the RHOKP, operation-state, dependency, and RHIS supply-chain rows after
  their declared content-governance, recovery, package-policy, and artifact-evidence blockers remained open.
- `2026-12-22T05:17:40Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Assessed and requeued the next five scenario and RHIS catalog rows after their operation-recovery,
  product, identity, retention, provenance, and target-boundary conditions remained open.
- `2026-12-22T14:50:20Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Assessed and requeued the next RHIS execution, catalog-adapter, and Bootc lifecycle rows after their
  prerequisite contracts, owner approvals, artifact evidence, and disposable-lab authority remained open.
- `2026-12-22T15:51:35Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Assessed and requeued the remaining Bootc promotion, canary, update, AO orchestration, and lab-validation
  rows after their prerequisite lifecycle evidence and explicit authority remained open.
- `2026-12-22T15:54:08Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Assessed and requeued the Lightspeed, Portal/MCP, Satellite/Fleet, Lightwell, and rebuild rows after their
  approved-target, version, entitlement, integration, backup, and teardown conditions remained open.
- `2026-12-22T16:00:32Z` — Requested by: user — Change: proceed with local Lightwell preparation —
  Synopsis: Recorded the safeguarded preparation failure and requeued the unchanged Lightwell delivery row after
  the execution host prohibited the required local privileged setup step.
- `2026-12-22T16:08:07Z` — Requested by: user — Change: require RBAC and multi-tenancy across scenarios —
  Synopsis: Added the cross-scenario, server-enforced tenant and customer-data foundation and aligned dependent
  scenario RBAC and isolation outcomes with it.
- `2026-12-22T16:33:51Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis:
  Assessed and requeued the tenant-security, dashboard, and Fleet lifecycle/telemetry rows after their declared
  ownership, accessibility, data-boundary, and observability decisions remained open.
- `2026-12-22T17:00:00Z` — Requested by: user — Change: add a TENANCY role, AAP survey, AO review workflow,
  AAS placement, and tenant-administrator bootstrap requirement — Synopsis: Added the planning-only tenancy
  intake as a safe prerequisite while retaining RM-TENANCY-01 and making it an explicit dependency of the
  SaaS lifecycle work.
- `2026-12-22T17:05:53Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Reassessed and
  requeued the next five deferred Fleet, host-parity, release, and provider-lifecycle rows after their declared
  owner, qualification, signing, authority, and recovery decisions remained open.
- `2026-12-22T17:24:49Z` — Requested by: user — Change: extend synthetic scenario data and service-adapter
  contracts to every scenario — Synopsis: Expanded the outstanding per-service materialization-adapter contract
  from Demo to every scenario while retaining the local-only simulation boundary.
- `2026-12-22T17:29:34Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Reassessed and
  requeued the next five deferred failure-injection, credential, host-safeguard, documentation-review, and
  release-supply-chain rows after their declared policy, target, ownership, and publication decisions remained open.
- `2026-12-22T17:31:10Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Reassessed and
  requeued the next five deferred scenario taxonomy, lifecycle, Demo, PoC, and Consulting rows after their
  declared product, data, retention, target, and action-boundary decisions remained open.
- `2026-12-22T17:37:42Z` — Requested by: user — Change: audit deployment and feature-operation decision
  surfaces — Synopsis: Added the cross-surface operation-contract registry as the prerequisite for consistent
  CLI, dashboard, AAP/AO, and playbook controls; renamed the duplicate catalog/lease row to `RM-ESD-04`.
- `2026-12-22T17:48:20Z` — Requested by: user — Change: add staged normalization, refactor, and Bash-to-Python
  migration work — Synopsis: Added dashboard, scenario, add-on, test-architecture, configuration-parity, and
  incremental Python-port outcomes while retaining the legacy command until capability-level evidence exists.
- `2026-12-22T18:03:55Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Reassessed and
  requeued five deferred scenario-isolation, learning-lab, AAS, RHIS catalog-lifecycle, and Education rows
  after their declared tenancy, policy, owner, artifact, target, and data-lifecycle prerequisites remained open.
- `2026-12-22T18:12:51Z` — Requested by: user — Change: make blocked decision inputs actionable
  without an external action — Synopsis: Recorded the delivered local decision-contract foundation while retaining
  the cross-surface renderer, owner-policy, and no-live-adapter requirements as open work.
- `2026-12-22T21:40:58Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Reassessed and
  requeued five deferred post-install, recovery, dashboard-accessibility, scenario-workspace, and user-success rows
  after their declared acceptance, evidence, asset, role-task, retention, and browser-support decisions remained open.
- `2026-12-22T21:42:49Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Reassessed and
  requeued five deferred documentation, feedback-loop, local-AI, scenario-navigation, and RHIS-plan-review rows
  after their declared content, policy, retention, model, accessibility, and draft-boundary decisions remained open.
- `2026-12-22T21:46:27Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Reassessed and
  requeued five deferred observability, RHIS delivery, Consulting handoff, RHIS disconnect, and SaaS rows after
  their declared target, consent, telemetry, support, retention, acceptance, and teardown decisions remained open.
- `2026-12-22T22:53:03Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Reassessed and
  requeued the scoped-approval, operation-contract, configuration, readiness, and recovery rows after their
  executor scope, owner-policy, dependency vocabulary, and safe-resume contract requirements remained open.
- `2026-12-23T17:22:38Z` — Requested by: user — Change: aap-roadmap-executor — Synopsis: Reassessed and
  requeued the dependency-lifecycle and refactor rows after their declared dependency catalog, operation,
  contract, configuration, lifecycle, compatibility, and test-retention prerequisites remained open.
- `2026-12-23T17:32:00Z` — Requested by: user — Change: start the full-project refactor — Synopsis:
  Delivered the first Python-port increment: a reviewable command-only option registry and migration guide,
  while retaining the Bash compatibility path and all remaining parity requirements.
- `2026-12-23T17:42:46Z` — Requested by: user — Change: audit and fix dashboard issues — Synopsis:
  Recorded the delivered responsive advanced-navigation and test-environment dashboard-isolation fixes while
  retaining the remaining visual-regression, asset, and browser-matrix requirements.
- `2026-12-23T17:48:25Z` — Requested by: user — Change: proceed with all RBAC recommendations — Synopsis:
  Added ordered cross-product authorization and native-product role-projection outcomes, made them explicit
  dependencies of tenant and scenario RBAC work, and retained the required owner and negative-test boundaries.
- `2026-12-23T18:02:35Z` — Requested by: user — Change: improve integrations, Lightspeed, LLM, MCP, and AI —
  Synopsis: Added ordered AI/MCP qualification, policy-gateway, grounded-knowledge, and AO approval-composition
  outcomes while retaining owner, model, data, permission, and live-action prerequisites.
- `2026-12-23T18:09:29Z` — Requested by: user — Change: prioritize and execute roadmap work —
  Synopsis: Added a local-first queue, recorded the completed status migration-registry increment, and retained
  its full parity, host-qualification, and legacy-removal requirements at the roadmap end for review.
- `2026-12-23T18:56:09Z` — Requested by: user — Change: improve dashboard without duplicating existing work —
  Synopsis: Added the distinct dashboard-presentation preference boundary after delivering browser-local,
  non-secret density and landing-view controls.
- `2026-12-23T19:13:39Z` — Requested by: user — Change: add an RHOKP tab and display — Synopsis:
  Recorded the delivered local RHOKP workspace and retained content-import, provenance, licensing, and
  approval requirements as open work.
- `2026-12-23T19:18:24Z` — Requested by: user — Change: enable Vault-backed RHOKP credential use
  and improve CLI install examples — Synopsis: Added the non-secret RHOKP intake boundary and the
  pending v2 installer-catalog parity outcome while retaining exact-content approval and verified-import
  requirements as open work.
- `2026-12-29T00:00:00Z` — Requested by: user — Change: apply Ansible Galaxy incident recommendations —
  Synopsis: Added RM-SUPPLY-03 for the remaining organization-wide inventory,
  provenance disposition, PAH/mirror recovery, and separately approved
  credential/target recovery work.
- `2026-12-29T00:00:00Z` — Requested by: user — Change: proceed with all
  supply-chain recommendations — Synopsis: Recorded the delivered local
  collection-inventory increment while retaining the cross-environment and
  owner-approved recovery work.
