---
type: Reference
title: Incremental Bash-to-Python migration
description: Compatibility-first plan for moving supported aap-demo capabilities from Bash to Python.
tags: [architecture, migration, compatibility, python]
status: draft
---

# Incremental Bash-to-Python migration

The older Bash command remains supported while the Python command gains
capability-level parity. This is a controlled migration, not a rewrite and not
permission to alter a cluster, remote service, credential, or customer system.

## Current boundary

`aap-demo-v1` remains the compatibility route for capabilities that the Python
CLI does not advertise. The Python CLI owns its schema-driven configuration,
structured output, local scenario planning, and the supported command surface.
New behavior belongs in Python unless it is an OS bootstrap concern that must
remain a thin shell wrapper.

The Python parser has an explicit registry for command-only options that do not
belong in durable configuration. Each option needs a reason. The schema-parity
test rejects any new hand-written option that is neither schema-derived nor in
that registry.

## Migration sequence

1. Keep read-only status, diagnostics, readiness, and reports behaviorally
   compatible.
2. Normalize configuration, environment plans, and dependency reporting.
3. Port add-on contract resolution and lifecycle wrappers.
4. Move dashboard-launched operations behind the same operation contract.
5. Port approved AAP, AO, Satellite, and service adapters one bounded capability
   at a time.
6. Address full-demo, Lightwell, and managed-rebuild workflows only after their
   dependencies, recovery model, and compatibility tests exist.

## Per-capability exit criteria

A capability can make Python its default only after it has all of the following:

- A versioned input, output, state, side-effect, safety, and recovery contract.
- Side-by-side non-live fixture evidence for Bash and Python behavior.
- Positive, refusal, failure, idempotency, recovery, and secret-redaction tests.
- A documented supported-host decision and a compatibility removal decision.

Ansible playbooks and roles remain declarative assets. Python may prepare,
validate, invoke, and report on them; it does not replace their declarative
content.

## Migration registry

[`aap_demo.migration_registry`](../src/aap_demo/migration_registry.py) is the
reviewable, versioned record for each capability selected for migration. The
first entry is the read-only `status` capability. It names both public command
paths, the Python entry point, inputs, outputs, state and side-effect bounds,
secret handling, intentional differences, fixture tests, and remaining exit
criteria.

`status` is Python-default but remains legacy-compatible. Its deliberate
difference is the legacy update check: Python does not carry that network and
prompt behavior until a reviewed release-manifest contract exists. The registry
is not a dispatcher and does not alter `aap-demo-v1`, state, credentials, or a
cluster.

Add a record before migrating another capability, then extend its shared
non-live fixture and side-by-side parity tests. Do not change the record merely
to make a failed comparison disappear.

## How to contribute a slice

Start with one named capability and preserve its existing public command. Add a
small adapter behind that command, tests for the old and new paths against the
same non-live fixture, and a concise migration note. Do not delete the Bash
path until the exit criteria above are met.

Run the focused tests plus the project unit baseline before proposing the next
slice:

```console
.venv/bin/python -m pytest -q tests/unit
.venv/bin/python -m ruff check src tests
.venv/bin/python -m ruff format --check src tests
git diff --check
```

See [the older command](guides/older-command.md) for capabilities that remain
there and [the roadmap](ROADMAP.md) for the open migration outcome.

## Edit history

- `2026-12-23T17:32:00Z` — Requested by: user — Change: start the full-project refactor — Synopsis:
  Created the compatibility-first Python migration reference and its capability-level exit criteria.
- `2026-12-23T18:07:22Z` — Requested by: user — Change: prioritize and execute roadmap work —
  Synopsis: Added the first versioned, read-only status migration registry record and its remaining
  parity and legacy-retirement boundaries.
