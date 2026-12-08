---
type: Guide
title: aap-demo remaining roadmap
description: Forward-looking work that requires a decision, approved live environment, or external authority.
---

# aap-demo Remaining Roadmap

**Last updated:** 2026-11-29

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

## Deferred work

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
