---
type: Reference
title: Local operation and state contract
description: Approved state semantics and the delivered local CLI/dashboard operation-state foundation.
tags: [operations, state, dashboard, cli, safety]
status: accepted
---

# Local operation and state contract

`shaddgallegos` approved this contract on 2026-12-17 for `RM-01C / RM-03`.
This document defines the approved local boundary; delivery remains incremental.
It does not authorize an operation API, scenario RBAC, scheduler, remote
control plane, or live RHIS execution. The current local CLI and dashboard boundaries remain governed by
[ADR 042](adr/042-command-and-operation-boundaries.md): the dashboard adapts
authoritative CLI behavior and cannot bypass its locks, confirmations, or
credential handling.

## Existing behavior this contract preserves

The Bash lifecycle dispatcher already serializes mutating operations with a
private atomic directory lock. Its owner record contains a PID, opaque token,
command, and start time; a dead owner's lock is removed safely. A child with the
same token can perform narrowly scoped work, but nested lifecycle commands are
refused. This is the current concurrency boundary, not a distributed lock.

Long-running workflows write private journals. Current workflow and phase
states are `running`, `succeeded`, `failed`, and `deferred`; the dashboard also
derives `recovered` and stale-owner information from journal evidence. Journals
retain bounded categories and phase identifiers rather than raw commands,
arguments, or output. Existing recovery resumes only a specifically verified
failed phase; it does not reinterpret a partial or interrupted phase as
successful.

## Approved normalized operation model

An operation is one user-requested, bounded action against one local lab scope.
Its immutable record has an opaque operation ID, action name, requested scope,
creation/start/finish times, attempt number, parent operation ID when relevant,
state, safe error category, and references to redacted evidence. It never
contains a secret, a raw command argument, an unredacted endpoint, or a copied
log stream.

| State | Meaning | Who may enter it | Allowed next states |
| --- | --- | --- | --- |
| `requested` | Input received but not yet validated. | CLI dispatcher or dashboard adapter | `preflight`, `failed`, `cancelled` |
| `preflight` | Non-mutating validation and policy checks are running. | CLI/controller | `awaiting_approval`, `queued`, `failed`, `deferred`, `cancelled` |
| `awaiting_approval` | A required human decision has not yet been recorded. | CLI/controller | `queued`, `cancelled`, `failed` |
| `queued` | Accepted and waiting for the local operation lock or worker. | CLI/controller | `running`, `deferred`, `cancelled`, `failed` |
| `running` | A bounded operation owns its declared local scope. | CLI/controller | `succeeded`, `failed`, `deferred`, `cancellation_requested`, `recovery_required` |
| `cancellation_requested` | Cancellation is requested at a declared safe checkpoint. | CLI/controller | `cancelled`, `failed`, `recovery_required` |
| `deferred` | A non-required independent phase could not safely proceed. | CLI/controller | `queued`, `cancelled` |
| `recovery_required` | A dead owner, interrupted operation, or verified incomplete state needs review. | Recovery adapter | `queued`, `failed`, `cancelled` |
| `succeeded` | All declared acceptance checks passed. | CLI/controller | terminal |
| `failed` | A required check or action failed. | CLI/controller | terminal; a retry creates a new attempt |
| `cancelled` | No further work will occur for this attempt. | CLI/controller | terminal |

The state vocabulary is approved; each command advertises only transitions it
actually implements. Existing commands retain their documented exit and journal
semantics until their state adapter is delivered.

## Delivered local foundation

The dashboard now creates a mode-0600 `operation-state.json` record for each
confirmed local add-on or environment-blueprint operation. It validates the
transition path through `requested`, `preflight`, `queued`, and `running`, then
records `succeeded` or `failed`. The record contains only an opaque ID, scope,
action, state, attempt number, safe error category, next action, and UTC times.
It never stores dashboard messages, command lines, raw output, or credentials.

`aap-demo status --json` reads that record defensively and returns a newly
constructed `operation` object only when its schema and values validate. A
missing, malformed, oversized, or symlinked record is reported as `null`; it is
not treated as an error and cannot expose added fields. The dashboard's
`/api/operation` snapshot exposes the same operation ID, state, safe error
category, and next action. Lifecycle locking remains the CLI's existing atomic
local lock.

The dashboard also accepts an authenticated cancellation request. It never
terminates a child process: blueprint actions check before and after each CLI
command, and single-command add-on actions check before launch and after exit.
A request becomes `cancelled` only at one of those named safe checkpoints.

## Authority and locking

- A browser requests an operation through the dashboard server; it never invokes
  a shell, reads a secret, or writes state directly.
- The authoritative CLI/controller revalidates identity, scope, confirmation,
  and prerequisites immediately before any mutation.
- One mutating operation owns a shared local scope at a time. Read-only status
  and diagnostics do not take the mutation lock.
- The lock owner is reported only with safe metadata. The opaque ownership token
  stays private and is never rendered in a browser or retained in exports.
- A stale lock can be reclaimed only after local liveness verification. A live
  owner is never preempted merely because a second request arrived.

## Cancellation, retry, and error rules

Cancellation is cooperative and only at safe checkpoints declared by the
operation. A request does not kill a process, delete resources, or roll back a
partially applied change automatically. Operations without an implemented safe
checkpoint report cancellation as unsupported rather than pretending to cancel.

A retry is a new attempt linked to its predecessor, not a transition from
`failed` to `running`. It must rerun pre-flight and required confirmation.
Automatic retry is limited to an explicitly documented, idempotent, local
transient condition; it must have a bounded count and preserve the first error.
Authentication, authorization, schema, trust, integrity, and destructive-action
failures are never automatically retried.

Errors expose a stable category, state, attempt ID, and safe next action. They
retain the CLI's typed exit-code boundary where applicable. Raw subprocess
output, credentials, private host details, and remote API responses remain in
the local terminal or protected journal, not in dashboard responses or
notifications.

## Retention and recovery policy

The approved baseline retains redacted operation metadata for 30 days or the
most recent 100 terminal attempts per local scope, whichever removes records
first. Raw logs remain in their existing local owner-controlled locations and
follow their component's retention policy. Any longer retention, off-host copy,
or customer-scoped evidence requires an owner-approved data-retention boundary.

Terminal local dashboard records are now archived with mode-0600 permissions
and pruned by that 30-day/100-record-per-scope baseline. The archive contains
the same redacted metadata as the current operation record, never output.

On an interrupted operation, recovery first records `recovery_required` and
shows the last safe checkpoint. It never automatically resumes or rolls back.
A recovery adapter may queue a new attempt only when its journal proves the
required predecessor phases completed, the target remains in scope, and a fresh
pre-flight and required approval pass. The current persistent state remains
authoritative; an older checkpoint is not silently restored over it.

## Implementation acceptance evidence

The roadmap item is complete only when these contracts are implemented and
tested, not when this draft is accepted:

| Evidence | Required proof |
| --- | --- |
| State validation | Unit tests reject every invalid transition and preserve terminal states. |
| Cross-surface parity | CLI and dashboard present the same operation ID, state, safe error category, and next action. |
| Concurrency | Tests prove live-owner lock rejection, stale-owner recovery, and no nested lifecycle re-entry. |
| Cancellation/retry | Tests prove safe checkpoint handling, attempt linkage, bounded retry, and no automatic destructive retry. |
| Redaction/retention | Tests prove browser/log exports omit secret-shaped and private values; expiry removes only eligible operation metadata. |
| Recovery | Tests prove interrupted work remains incomplete until its explicit recovery path validates the required predecessor evidence. |

## Remaining delivery for RM-01C / RM-03

The shared record and transition validation are a foundation, not completion of
the roadmap item. The remaining work is an explicit safe-checkpoint
cancellation adapter, retry attempts linked to their predecessor, bounded
30-day/100-attempt retention, and journal-backed interrupted-operation
recovery. Those additions must meet the evidence table above without changing
the CLI's authority or allowing automatic destructive retry.

## Edit history

- `2026-12-17T18:41:30Z` — Requested by: user — Change: proceed with the authorized roadmap item —
  Synopsis: Added the proposed dashboard/CLI operation and state contract for owner review without
  claiming implementation.
- `2026-12-17T18:53:40Z` — Requested by: user — Change: approve the operation-state contract and proceed —
  Synopsis: Recorded owner approval, documented the implemented redacted shared operation record, and retained the
  unfinished cancellation, retry, retention, and recovery delivery boundary.
- `2026-12-17T19:19:01Z` — Requested by: user — Change: proceed —
  Synopsis: Documented cooperative cancellation at explicit subprocess boundaries without child-process termination.
- `2026-12-17T19:21:41Z` — Requested by: user — Change: proceed —
  Synopsis: Documented private, redacted terminal-operation archival and bounded retention.
