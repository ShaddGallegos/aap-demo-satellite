---
type: Guide
title: aap-demo remaining roadmap
description: Forward-looking work that requires a decision, approved live environment, or external authority.
---

# aap-demo Remaining Roadmap

**Last updated:** 2026-12-16

This is a forward-looking backlog. Historical handoffs and superseded plans
belong in Git history, tests, changelog entries, and their owning
documentation—not here.

Every item below is deferred because its unblock condition needs a human decision,
live infrastructure, external authority, spending approval, teardown approval, or
publication authority. No item is permission to make that change.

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

## Highest-value unfinished work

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

## Other deferred work

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|
| RM-01C / RM-03 | One approved dashboard/CLI operation and state contract | Owner approves authorization, locks, cancellation, retry, errors, and state semantics | Equivalent requests behave consistently; concurrent and unauthorized requests fail safely |
| RM-04A | Reliable authenticated Lightspeed conversations | Approved disposable AAP/Lightspeed target with private diagnostics | Repeated cold/warm requests, authentication-negative path, timing, and resource evidence |
| RM-04B | Portal chat and a read-only MCP path | Approved Portal/AAP versions and a scoped read-only MCP tool | Browser and backend evidence for authenticated chat, tool result, and rejected unauthorized access |
| RM-04C / RM-04D | Satellite content, Fleet registration, Insights, and inventory synchronization | Satellite owner approves inspection and changes; valid entitlement and retained-backup scope | Native health, actual content/activation-key use, Fleet identities, reporting timestamps, and sync evidence |
| RM-04E | Lightwell end-to-end change delivery | Explicit approval for the private PR, webhook, test, and human promotion path | A real approved flow that retains the manual approval and rollback boundaries |
| RM-04F | Managed uninstall and complete rebuild | Reconstructible lab, recovery proof, approved backups, and explicit teardown authority | Residue check, rebuild evidence, recovery verification, and preserved unrelated resources |
| RM-05A | Dashboard visual redesign | Scoped product-design and accessibility approval | Reviewed, accessible browser implementation that preserves guarded operations |
| RM-05B | Front-page inventory, usage, and reports | Owner approves fact scope, retention, access boundary, and ansible-cmdb decision | Freshness/incomplete-collection behavior and protected report access against real scoped facts |
| RM-05C | Credible real-operation demonstrations | RM-04 evidence and per-operation approval | Each advertised path has distinct configured, reachable, authenticated, and operation-verified evidence |
| RM-06 | Host and runtime parity matrix | Approved Linux, macOS, native-Windows, and WSL qualification environments | Generated capability matrix and real-host result for each advertised combination |
| RM-07 | Release and supply-chain artifacts | Release scope, signing identity, artifact storage, and publication authority | Signed/checksummed artifacts, SBOM, supported-version matrix, and upgrade notes |
| RM-08B–H | Private provider connectivity and lifecycle controls | Customer/provider authority, private connectivity, charge approval, backup ownership, and teardown policy | Per-provider live evidence for safe create, integration, power control, recovery, cost controls, and teardown |
| RM-09 | External-tool failure-injection matrix | Owner selects supported provider/tool response policies | Focused timeout, permission, malformed-response, and retry tests that match the approved contract |
| RM-10 | Credential rotation and recovery execution | Credential owner, target environment, consumer-update plan, and rollback authority | Readback verification, consumer update, rollback result, and redacted evidence bundle |
| RM-11 | Firewall, SELinux, and access safeguards | Enabled environment and owner-approved flow matrix | Enforcing-mode positive/negative access tests, persistence, rollback, and scoped cleanup evidence |

## Follow-on improvements discussed for the lab

These items are valuable after the bootc foundation because they depend on the
same explicit ownership, telemetry, and evidence boundaries.

| ID | Outcome | Unblock condition | Evidence required before completion |
|----|---------|-------------------|-------------------------------------|
| RM-FLEET-01 | Fleet Reporting as a first-class tested add-on | Agreement on add-on lifecycle, dashboard readiness checks, and disable/zero behavior | `enable`, `disable`, scenario contract, dashboard/API smoke, shell/Python/Ansible/schema checks, and CI coverage all pass |
| RM-FLEET-02 | Approved live telemetry profile | Owners supply Prometheus/Loki endpoints, authentication, retention, labels, Grafana data-source provisioning, and audit-minimization requirements | Reviewable opt-in profile with redacted status, negative access tests, and a repeatable lab deployment |
| RM-FLEET-03 | Durable bounded triage evidence | Owner approves local persistence, retention, and any off-host EDA integration | Locked transactional store, concurrent-write tests, expiry/cleanup behavior, and authenticated mTLS path with narrow SELinux/firewalld policy where external transport is used |
| RM-FLEET-04 | Separately reviewed remediation adapters | One disposable canary platform and signed approval-record format are approved | One adapter at a time with preflight, native approval, rollback, post-change evidence, and no-change rejection tests |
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
