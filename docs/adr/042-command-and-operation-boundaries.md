---
type: ADR
title: Command and operation boundaries
description: Ownership and dependency directions for the CLI, shared shell modules, dashboard, and addon contracts.
tags: [architecture, cli, dashboard, safety]
status: accepted
stale_after: 2027-01-28
---

# ADR 042: Command and operation boundaries

## Context

The project has Bash, PowerShell, Python dashboard, and addon entry points.
They must not each invent lifecycle behavior, secret handling, or an alternate
control plane. This ADR supplies the RM-01B boundary used for incremental,
reversible changes; it does not authorize a CLI rewrite.

## Decision

| Owner | Owns | May depend on | Must not own |
| --- | --- | --- | --- |
| CLI dispatcher | Argument parsing, compatibility aliases, global safety gates, and command dispatch | Sourceable `includes/` modules | Addon-specific lifecycle details or dashboard HTTP transport |
| Shared shell modules | One cohesive operation, explicit input/output, and safe local state handling | Earlier bootstrap helpers and standard tools | Argument parsing side effects, browser state, or hidden remote mutation |
| Addon contract | Public non-secret lifecycle, dependency, ownership, readiness, and security declaration | JSON schema and contract validator | Secret values, runtime credentials, or unreviewed execution |
| Addon implementation | Idempotent owned-resource reconciliation after contract validation | Shared safety, Vault, trust, and operation helpers | Unrelated resources, global security weakening, or undeclared external action |
| Dashboard server | Localhost HTTP/session boundary and presentation-to-CLI adapter | Authoritative CLI commands and read-only status JSON | Independent lifecycle implementation or secret storage |
| Dashboard client | Escaped rendering and explicit user interaction | Dashboard JSON API | Shell commands, secret handling, or implicit mutating actions |
| PowerShell CLI | Native Windows adapters and explicit compatibility limits | Shared public command contracts | Silent Bash-only fallbacks or unsupported capability claims |

The authoritative path for a dashboard lifecycle operation is the same CLI
command a terminal operator would use. Dashboard-only state is limited to
localhost session, UI operation progress, and bounded status caching. The CLI
continues to own locks, validation, credential access, and lifecycle exit
semantics.

Sourceable shell modules must be inert when loaded: they may define functions
and constants, but must not mutate state, contact a service, prompt, or run an
operation until their public function is called. New state mutations need an
identified owner, restrictive permissions where relevant, and a focused test.

## Consequences

- Read-only slices should be extracted before mutating lifecycle slices.
- CLI JSON schemas are public contracts; presentation layers may summarize but
  must retain provenance and limits.
- Addon metadata may be consumed by help, compatibility planning, and the
  dashboard only after validation; consumers do not infer undeclared behavior.
- A dashboard request cannot bypass CLI locks, confirmation boundaries, or
  read-only guards.
- Live qualification remains separate from non-live contract, unit, and UI
  evidence.

## Verification

The scenario harness validates public addon contracts and reports dependency
closure without running installers. The module-boundary regression sources every
directly loaded shared module under `set -u`, isolated state paths, and denied
external commands; loading must not invoke a guarded command or create state.
CLI parsing, integration evidence, and dashboard route tests characterize the
current public boundaries. Any future extraction must add focused before/after
coverage for the command it changes.
