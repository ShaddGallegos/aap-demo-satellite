---
type: Guide
title: Operations steward
description: Safely collect local read-only health findings and track them without autonomous changes.
tags: [operations, diagnostics, security]
---

# Operations steward

The optional operations steward is a local, read-only issue tracker. It runs
approved health checks, redacts credential-shaped values before retaining their
output, and creates `FIX_TRACKING.md`. It is the first foundation for a future
human-supervised operations assistant; it is not an autonomous repair agent.

Run a scan from the directory where you want the generated report:

```bash
aap-demo steward scan
```

Use a deliberate output path when the report should not be in the current
directory:

```bash
aap-demo steward scan --output "$HOME/aap-demo-reports/FIX_TRACKING.md"
```

`aap-demo steward report` re-renders the existing local state without querying
the cluster. The command refuses to overwrite a file it did not create. The
generated `FIX_TRACKING.md` is ignored by Git because it can identify local
hardware or applications.

## What it inspects

The steward invokes only the existing read-only `preflight`, `diagnose`, and
`check-integrations` handlers, plus the repository's
`scripts/security-audit.sh` guardrail check. It neither launches jobs nor uses
MCP tools. It records failed checks and warnings as deterministic IDs. Findings
seen on a later scan stay **open**; findings not seen again become **watching**,
rather than being silently treated as fixed.

The repository guardrail check verifies the controls the project can safely
verify locally, including required credential and operation-lock helpers,
repository secret-scanning guardrails, TLS/SSH posture warnings, and the
pinned secret scanner. It is evidence, not a claim that every product setting
or external environment is compliant. Product updates and vendor guidance must
still be reviewed against the applicable product documentation and support
scope before a change is made.

## Local notifications and copyable next steps

When the set of unresolved findings changes, the steward writes a local-only
notification to the **Local Capture Mailbox**. The dashboard Notifications view
renders its text safely and offers a copy button only for a small allowlist of
read-only diagnostic commands. It never executes a command, launches a job, or
accepts an arbitrary command from a message.

The command is a starting point for evidence collection, not a repair. Review
the output, the matching product-owner documentation, and the change impact
before making any change. A failure to apply a best practice is reported for
review; it is never handled by silently disabling TLS validation, relaxing SSH
trust, weakening RBAC, exposing credentials, or changing vendor defaults.

## Workflow failure policy

All components that run through the shared workflow layer follow the same
boundary. A component can continue only when it returns a documented deferred
status and the remaining phases are independently safe. A fatal integrity,
trust, health, syntax, or configuration failure stops later phases and creates
a local-only Local Capture Mailbox notice containing the workflow component,
exit status, and a copyable read-only triage command. Raw command output is not
copied into mail because it can contain local environment details; use the
workflow journal and terminal for detailed local evidence.

Private sanitized evidence and state are stored under
`~/.aap-demo/steward/` (or `AAP_DEMO_STEWARD_DIR`) with restrictive modes.
The command does not read, decrypt, copy, or include values from the Ansible
Vault. Do not put customer identifiers, access tokens, support attachments, or
unredacted logs in `FIX_TRACKING.md`.

## Explicitly deferred capabilities

Phase 1 deliberately does not use an LLM, Red Hat Lightspeed, an MCP server,
a scheduler, advisory feeds, remediation playbooks, or vendor APIs. Future
phases must keep these controls:

- LLM analysis receives only a separately reviewed, sanitized summary and has
  no shell, cluster, Vault, or ticketing tool access.
- A repair is a reviewed, idempotent AAP workflow with preflight and human
  approval; the steward never repairs by itself.
- An advisory watcher reports a candidate fix and version match. It never
  patches a host automatically.
- A support-case connector creates a redacted draft first. Submission requires
  a supported vendor integration, explicit account selection, and a deliberate
  confirmation. Store connector credentials only in the encrypted credential
  Vault.

Ansible Lightspeed and Satellite MCP must not become the unattended control
plane merely because they can summarize data. Follow the product support and
Technology Preview boundaries documented in the [AI integration guide](guides/ai-integrations.md).

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-08T16:00:48Z` — Requested by: user — Change: add project best-practice and security-practice notifications with guided fixes — Synopsis: Documented the repository guardrail scan, local-only best-practice alerts, copyable read-only next steps, and the non-autonomous enforcement boundary.
- `2026-12-08T16:45:12Z` — Requested by: user — Change: continue on recoverable errors and route fatal errors to local notifications for all components possible — Synopsis: Documented the shared deferred-versus-fatal workflow boundary and sanitized local triage notices.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
