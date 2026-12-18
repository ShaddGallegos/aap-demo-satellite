---
name: aap-roadmap-executor
description: Advance up to five consecutive eligible aap-demo roadmap items per explicitly requested session with focused tests, truthful completion records, and a redacted execution log.
---

# AAP roadmap executor

Use this skill only when the user explicitly asks to advance roadmap work. It
can implement and test locally eligible work sequentially; it is not a
background service, scheduler, authorization mechanism, or permission to act
on an external environment.

Read [roadmap maintenance](../aap-roadmap-changelog/SKILL.md), `AGENTS.md`,
`CONTRIBUTING.md`, `docs/ROADMAP.md`, and
`docs/roadmap-execution-log.md` before selecting work.

## Batch preflight and selection

One invocation is a bounded sequential batch of **at most five** roadmap rows,
unless the user asks for a smaller bound. It is not parallel work: complete,
block, or fail one row before assessing the next.

Before the batch, record the current worktree state and identify the documented
development environment and checks. A missing local development tool may be
installed only through the repository's documented, version-constrained
dependency mechanism. Do not bootstrap an arbitrary package, container, or
service to make a check pass; instead record the missing prerequisite and
requeue the affected row.

Starting with the highest-priority open row, assess consecutive rows in the
order they become eligible. Do not skip a higher-priority item merely to find
easier work. A blocked or failed row counts toward the five-row bound: log the
result, move its unchanged row to the terminal **Deferred after executor blocks
or failures** section, then assess the next row. Execute a row only when its
dependencies, scope, and approval evidence are satisfied; do not retry an
external or mutating action automatically.

Apply the relevant guard before changing a row: `aap-demo-secret-config-guard`
for credentials or generated secrets; `aap-demo-noninteractive-config` for
unattended scenario behavior or stored consent; `aap-security-guardrails` for
external, privileged, trust, or destructive boundaries; and
`aap-artifact-provenance-guard` for third-party source, package, chart, or
container intake.

Do not infer authority from a roadmap row, a simulated result, existing saved
configuration, or a request to run autonomously. Never start CRC, enable an
add-on, contact a provider, mutate AAP/Satellite, create a GitHub/Gitea branch,
commit, push, publish, schedule work, or perform teardown without separate
explicit authorization for that action.

## Execute one row

1. Record an `in-progress` entry in the execution log with the roadmap ID,
   intended outcome, local scope, and planned validation. Do not log secrets,
   customer data, tokens, private endpoints, or raw diagnostic dumps.
2. Read the directly related implementation, existing tests, and documentation.
   State the acceptance criteria before editing.
3. Make the smallest coherent local change. Add focused tests that exercise the
   behavior and failure boundary. Do not change tests merely to hide a defect.
4. Run the focused tests after each meaningful change. Then run the relevant
   lint/type/format/documentation checks described by `CONTRIBUTING.md` and
   `git diff --check`.
5. If all required evidence exists, use the roadmap-maintenance skill to remove
   the completed row and add a factual Unreleased changelog entry. Record a
   `completed` log entry and then select the next row until the batch limit is
   reached.

## Fail, block, requeue, and continue safely

On a test failure, undocumented or unpinned missing tool, failed prerequisite, missing authority, or
unresolved decision, keep the roadmap row open. Add a redacted `failed` or
`blocked` log entry that includes the item ID, command/test name, exit status
when available, concise error category, files changed, and the specific decision
or evidence needed to resume. Then move the unchanged row to the deferred
section at the end of the roadmap and select the next item. If a failure leaves
unsafe or unexplained partial state, log it and stop rather than continuing.

The log entry goes immediately before `## Edit history` in
`docs/roadmap-execution-log.md`. Use this form:

```markdown
### <UTC timestamp> — <roadmap ID>

- Status: `completed` | `failed` | `blocked`
- Scope: <bounded outcome>
- Validation: <commands and summarized result>
- Failure or blocker: <redacted reason, or `none`>
- Next decision: <what is required to resume>
```

The log is review evidence, not a replacement for test output or a place for
credentials. Stop the batch when five rows have been assessed, no open row
remains, or a failure leaves unsafe or unexplained partial state. Do not use
batch continuation to hide incomplete cleanup, inconsistent local state, or an
external side effect.

## Completion

At the end of a session, report completed item IDs, the next open item, tests
run, failures/blocks, files changed, and every unverified boundary. Never claim
that an entire roadmap is complete because a subset of local work passed.

## Edit history

- `2026-12-17T17:41:11Z` — Requested by: user — Change: create a skill and agent to cycle roadmap
  items with testing and failure logging — Synopsis: Created the bounded one-item roadmap executor
  workflow with approval gates, focused test requirements, completion records, and redacted
  stop-on-failure logging.
- `2026-12-17T20:57:15Z` — Requested by: user — Change: requeue blocked or failed roadmap items —
  Synopsis: Updated executor behavior to defer blocked or failed rows and continue safely.
- `2026-12-18T02:52:26Z` — Requested by: user — Change: make aap-roadmap-executor automatic in
  batches of up to five — Synopsis: Added sequential five-row batching, toolchain preflight,
  boundary-specific guard selection, and unsafe-state stop conditions.
