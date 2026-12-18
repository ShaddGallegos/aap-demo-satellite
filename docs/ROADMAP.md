---
type: Guide
title: aap-demo remaining roadmap
description: Ordered open work requiring a product decision, approved environment, or external authority.
---

# aap-demo Remaining Roadmap

**Last updated:** 2026-12-17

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
| 1 | RM-ESD-01, then RM-ESD-02 | Build the artifact-first configuration/Git proposal and dependency-aware RHIS pre-flight on a trusted catalog. |

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|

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
| RM-BOOTC-01 | A reviewable bootc implementation contract | Owner approves the supported RHEL 9/10 image source, dedicated builder, destination registry/repository, signing/verification authority, retention, and rollback window | Signed approved manifest; architecture review; explicit owner and recovery boundary; no secret appears in a survey, export, log, or Git |
| RM-BOOTC-02 | Read-only AAP bootc preflight stage after the AO intake | The surveyed evidence template and AO approval now exist; owner still supplies RM-BOOTC-01 evidence plus a scoped AAP-to-builder/Satellite connectivity design | Validates bounded immutable digest selection and rejects unsafe or incomplete evidence; a later live adapter must verify source signature, destination push-only state, Satellite capability, storage, and rollback reference without exposing credentials |
| RM-BOOTC-03 | Isolated reproducible image build and artifact attestation | The build-design survey and AO approval now exist; owner still supplies the approved disposable builder and registry write authority | A later adapter resolves only named Vault-backed AAP credential objects on the isolated builder and retains SBOM, provenance, digest, signature verification, image scan, and redacted build evidence |
| RM-BOOTC-04 | Satellite publication and lifecycle promotion adapter | RM-BOOTC-03 plus Satellite owner approval for one dedicated product/repository/content-view path | One immutable image is published and promoted DEV → TEST → PROD through native Satellite evidence; failure leaves existing content untouched and proves cleanup/retention behavior |
| RM-BOOTC-05 | One disposable canary provision, registration, and validation | RM-BOOTC-04 plus an approved Satellite compute template/image and disposable canary authority | AO approval gates build/publication and canary provision separately; the canary registers into DEV, reports inventory/Insights facts, passes read-only health/compliance evidence, and has an approved delete/recovery path |
| RM-BOOTC-06 | Controlled bootc switch, post-change evidence, and rollback adapter | RM-BOOTC-05 plus documented supported bootc update/rollback semantics for the exact image and platform | AAP captures preflight state, performs one approved canary switch, waits/reboots only when approved, validates the running digest and workload health, and demonstrates a tested rollback or rebuild recovery path |
| RM-BOOTC-07 | AO lifecycle completion and re-synchronization | RM-BOOTC-02 through RM-BOOTC-06 templates exist and the reviewed source revision is available to the AAP control-plane project | AO invokes only named, tested AAP templates; each mutating transition has its own native AO approval; rejection, expiry, duplicate request, and recovery paths are proven; enabling either required add-on re-synchronizes the local workflow without a manual import |
| RM-BOOTC-08 | Disposable RHEL integration validation | RM-BOOTC-07 plus explicit live-lab authority | Automated validation covers Nginx/systemd workload, SELinux labels, narrowly scoped firewalld, certificate rotation, Satellite registration, portal access, report generation, Grafana import, and cleanup on a disposable reporting/canary node |

## Priority 3 — guarded integrations and observability

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|
| RM-04A | Reliable authenticated Lightspeed conversations | Approved disposable AAP/Lightspeed target with private diagnostics | Repeated cold/warm requests, authentication-negative path, timing, and resource evidence |
| RM-04B | Portal chat and a read-only MCP path | Approved Portal/AAP versions and a scoped read-only MCP tool | Browser and backend evidence for authenticated chat, tool result, and rejected unauthorized access |
| RM-04C / RM-04D | Satellite content, Fleet registration, Insights, and inventory synchronization | Satellite owner approves inspection and changes; valid entitlement and retained-backup scope | Native health, actual content/activation-key use, Fleet identities, reporting timestamps, and sync evidence |
| RM-04E | Lightwell end-to-end change delivery | Explicit approval for the private PR, webhook, test, and human promotion path | A real approved flow that retains the manual approval and rollback boundaries |
| RM-04F | Managed uninstall and complete rebuild | Reconstructible lab, recovery proof, approved backups, and explicit teardown authority | Residue check, rebuild evidence, recovery verification, and preserved unrelated resources |
| RM-05A | Dashboard visual redesign | Scoped product-design and accessibility approval | Reviewed, accessible browser implementation that preserves guarded operations |
| RM-05B | Front-page inventory, usage, and reports | Owner approves fact scope, retention, access boundary, and ansible-cmdb decision | Freshness/incomplete-collection behavior and protected report access against real scoped facts |

## Priority 4 — platform reach, release, and remediation expansion

These items are valuable after the preceding control-plane and lifecycle
foundations because they depend on the same ownership, telemetry, and evidence
boundaries.

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|
| RM-FLEET-01 | Fleet Reporting as a first-class tested add-on | Agreement on add-on lifecycle, dashboard readiness checks, and disable/zero behavior | `enable`, `disable`, scenario contract, dashboard/API smoke, shell/Python/Ansible/schema checks, and CI coverage all pass |
| RM-FLEET-02 | Approved live telemetry profile | Owners supply Prometheus/Loki endpoints, authentication, retention, labels, Grafana data-source provisioning, and audit-minimization requirements | Reviewable opt-in profile with redacted status, negative access tests, and a repeatable lab deployment |
| RM-FLEET-03 | Durable bounded triage evidence | Owner approves local persistence, retention, and any off-host EDA integration | Locked transactional store, concurrent-write tests, expiry/cleanup behavior, and authenticated mTLS path with narrow SELinux/firewalld policy where external transport is used |
| RM-FLEET-04 | Separately reviewed remediation adapters | One disposable canary platform and signed approval-record format are approved | One adapter at a time with preflight, native approval, rollback, post-change evidence, and no-change rejection tests |
| RM-06 | Host and runtime parity matrix | Approved Linux, macOS, native-Windows, and WSL qualification environments | Generated capability matrix and real-host result for each advertised combination |
| RM-07 | Release and supply-chain artifacts | Release scope, signing identity, artifact storage, and publication authority | Signed/checksummed artifacts, SBOM, supported-version matrix, and upgrade notes |
| RM-08B–H | Private provider connectivity and lifecycle controls | Customer/provider authority, private connectivity, charge approval, backup ownership, and teardown policy | Per-provider live evidence for safe create, integration, power control, recovery, cost controls, and teardown |
| RM-09 | External-tool failure-injection matrix | Owner selects supported provider/tool response policies | Focused timeout, permission, malformed-response, and retry tests that match the approved contract |
| RM-10 | Credential rotation and recovery execution | Credential owner, target environment, consumer-update plan, and rollback authority | Readback verification, consumer update, rollback result, and redacted evidence bundle |
| RM-11 | Firewall, SELinux, and access safeguards | Enabled environment and owner-approved flow matrix | Enforcing-mode positive/negative access tests, persistence, rollback, and scoped cleanup evidence |
| RM-DOC-01 | Resolve remaining documentation/implementation drift | Maintainer review of claimed phase status and supported-version scope | Architecture pages describe delivered behavior accurately, have no empty phase sections, and link to the governing tests |
| RM-RELEASE-01 | Release/supply-chain readiness for reporting and bootc components | Release owner, signing identity, dependency policy, and supported-version scope | SBOM/provenance, hash-locked optional dependencies, version matrix, tested upgrade/rollback path, and publication approval |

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
| RM-01C / RM-03 | Complete the approved dashboard/CLI [operation and state contract](operation-state-contract.md) | The invoking user records scoped ESD consent during create; implement explicit retry and recovery adapters | Equivalent requests behave consistently; concurrent and unauthorized requests fail safely; the same state names appear in CLI and browser output, with tested cancellation, retry, retention, and recovery behavior. |
| RM-DEP-01 | Complete the declared per-service dependency catalog | Maintainer approves package/version policy for every supported host, binary, Python package, and external client | Every command and add-on declares its local executable and service prerequisites, resolves only approved host packages on explicit request, retains vendor/source boundaries for CRC/`oc`/external clients, and has positive and missing-dependency tests. |
| RM-SUPPLY-01 | RHIS source provenance and adapter boundary | Local product, security, and legal owner `shaddgallegos` / `sgallego` authorizes local-only upstream usage, immutable source, and image trust policy; external publication remains out of scope | Approved upstream revision/digest policy, license/provenance review, SBOM evidence, no vendored upstream content without approval, and an adapter test proving only allow-listed revisions and images run. |
| RM-SUPPLY-02 | Experimental AAP 2.7 RHIS provisioner fork and catalog | RM-SUPPLY-01 approval, a reviewed image-digest/SBOM/signature/vulnerability policy, and catalog-extraction approval. The private `aap-demo/rhis-provisioner-27` `aap-2.7-experimental` branch, nineteen immutable builder mirrors, AAP 2.7 compatibility contract, and local image builds now exist but are experimental evidence—not release approval. | The clean fork contains no credentials or local inventory; its Containerfile/build inputs pin the AAP 2.7 dependencies; SBOM, signature and vulnerability evidence are retained; an offline inspection produces an allow-listed non-secret install catalog; positive and incompatible-version tests prove the catalog never runs the container. |
| RM-SCENARIO-01 | Simulated Demo dashboard minimum viable product | RM-01C / RM-03 and product-owner approval of the simulated-only scope | One role-scoped Demo route offers a versioned catalog, schema-driven non-secret form, deterministic mock run, bounded latency, redacted event stream, reset, and tests proving no external connection or destructive action. |
| RM-SCENARIO-02 | Scenario state, pre-flight, and lease controls | RM-SCENARIO-01 plus owner approval for state retention, TTL, and teardown semantics | Immutable deployment correlation ID, redacted pre-flight report, expiry warning, approval-gated teardown request, failure/retry behavior, and cleanup evidence for synthetic state. |
| RM-SCENARIO-03 | RBAC, SKU gates, and workspace isolation | Identity/SKU source, role mapping, tenant/workspace model, and access-retention policy are approved | API—not browser-only—enforces scenario, capability, SKU, workspace, node, and TTL limits; direct-route and cross-workspace negative tests pass. |
| RM-ESD-01 | Artifact-first RHIS configuration compiler and Git proposal | RM-SUPPLY-01 plus an approved pinned RHIS schema/renderer revision and project-branch ownership model | The dashboard renders only allow-listed template artifacts, schema results, checksums, and a reviewable diff; it proposes a non-secret branch/PR and rejects arbitrary templates, commands, private keys, passwords, pull secrets, and tokens. |
| RM-ESD-02 | Dependency-aware RHIS topology and deep pre-flight | RM-ESD-01 plus approved target-boundary and pre-flight policy | The catalog guides the provisioner → IdM → Satellite → AAP/workload dependency order; redacted checks cover DNS forward/reverse, NTP, ports, SSH host keys, least-privilege sudo, subnet/IP conflicts, capacity, Satellite prerequisites, image/source revision, and generated artifacts. |
| RM-ESD-03 | Equivalent simulated and live RHIS execution contracts | RM-ESD-02 plus deterministic fixtures, a named owned-lab scope, and approval of the live change boundary | One versioned workflow accepts the same normalized inputs in both modes; simulation proves no network/destructive access, while live execution requires scoped approval and short-lived secret injection; both emit the same correlation/event contract. |
| RM-SCENARIO-04 | Approved RHIS catalog and execution adapter for an owned disposable lab | RM-SUPPLY-01, RM-SCENARIO-01 through RM-SCENARIO-03, RM-ESD-01 through RM-ESD-03, plus named lab owner, supported RHIS revision, scoped credentials, network boundary, change approval, and teardown authority | Adapter performs pinned checkout, validated configuration rendering, `inventory_update.sh` artifact checks, Git revision correlation, short-lived secret injection, pre-flight, human approval, redacted logs, Grafana correlation, tested TTL/teardown, and failure recovery without exposing secrets. |

## Edit history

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
