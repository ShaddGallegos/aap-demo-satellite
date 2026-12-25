---
type: Guide
title: Scenario matrix harness
description: Generate a bounded, non-live addon compatibility report before disposable-lab qualification.
tags: [testing, addons, safety]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# Scenario matrix harness

Do not attempt to install every mathematical addon combination on a shared
machine. With the current public addon set, that is tens of millions of
non-empty combinations and can create clusters, VMs, subscriptions, and
external service state.

Generate a safe planning report instead:

```console
python3 scripts/scenario-harness.py --output /tmp/aap-demo-scenario-matrix.md
```

The report inventories the public addon list, validates the scenario contracts
that exist, closes declared dependencies, and produces singleton and pairwise
cases. It also lists missing contracts as blockers; it does not guess
compatibility or run installers.

To include the isolated non-live regression suite in the report:

```console
python3 scripts/scenario-harness.py --run-unit --output /tmp/aap-demo-scenario-matrix.md
```

For CI or another tool, request the equivalent secret-free JSON evidence:

```console
python3 scripts/scenario-harness.py --json --output /tmp/aap-demo-scenario-matrix.json
```

The JSON report explicitly labels itself as non-live planning. It contains
contract coverage, dependency-closed planned cases, gaps, and unit-suite exit
status only; it does not contain unit-test output, credentials, or runtime
integration evidence.

Use `--strict` in CI or review tooling when invalid or incomplete contract
coverage, or an unresolved declared dependency, must fail the command. The
current public addon set is fully contracted; adding a new public addon without
a contract makes strict mode fail. `make verify` and the pull-request unit-test
workflow run this strict, non-live validation automatically.

Live matrix execution is intentionally not available from this harness. It
requires a disposable approved lab, supplied subscriptions and external
services, redacted evidence retention, and an explicit teardown plan limited
to owned resources.

## Synthetic scenario fixtures

Use this short path to exercise scenario definition, lifecycle, dashboard, and
validation paths without collecting interactive answers or creating an
environment:

```console
aap-demo scenario fixture --scenario rhis --record --yes
aap-demo scenario test
aap-demo dashboard --no-open
```

`fixture` creates deterministic non-secret values for owner, purpose, local
simulated target boundary, synthetic data classification, one-day retention,
no export recipients, and success criteria. `--scenario all` renders every
fixture for a test harness but cannot record them together. `--record --yes`
records exactly one local fixture so the ordinary dashboard and CLI state path
can be tested. A fixture has no credentials, customer data, target inventory,
or action adapter and cannot install, reset, connect to, or monitor anything.
The default command output states what was saved and gives the next command;
use `--output json` only when a test script needs the complete fixture.
`dashboard` starts or reuses the bundled localhost dashboard; it displays
synthetic state as local simulated evidence, not as installation or target
health. A recorded fixture chooses a stable workspace port: Demo `8765`, PoC
`8766`, Consulting `8767`, AAS `8768`, RHIS `8769`, and Education `8770`. Use
`--port` only when deliberately opening an additional local dashboard instance.

### Start a roadmap batch with a development fixture

When development work is being advanced through the hidden local executor
control, add one explicit fixture choice. This writes the same local-only
scenario state and records the selection in the executor request, local state,
Git note, and changelog authorization record:

```console
aap-demo aap-roadmap-executor --items=1 --rhis --aap --ao --satellite
aap-demo scenario test
```

Choose one supported scenario (`demo`, `poc`, `consulting`, `aas`, `rhis`, or
`education`); `all` is intentionally rejected because a single saved state
must be unambiguous. The scenario shortcut is equivalent to
`--development_fixture=SCENARIO`. Optional component shortcuts (`--aap`,
`--ao`, `--eda`, `--satellite`, `--lightwell`, `--fleet-reporting`, and
`--pqc-readiness`) select the synthetic component plan. The equivalent
machine-friendly form is `--development_components=aap,ao,satellite`.

For example, a PoC test plan that starts from Lightwell is:

```console
aap-demo aap-roadmap-executor --items=all --stop_for_approval=false \
  --poc --lightwell --aap --ao --satellite
aap-demo scenario test
```

The executor request still does not implement a roadmap item, install a
component, contact a service, or turn fixture evidence into production
evidence. The reviewed executor workflow can use the fixture while it develops
and tests the bounded item.

### Generate a synthetic scenario service harness

For deterministic fake records plus offline Ansible scaffolds, use any scenario
fixture with `--synthetic-data`. It generates a private local directory under
the executor state path containing synthetic records, a reference-only service
adapter manifest, one validation playbook, and one validation role.

```console
aap-demo aap-roadmap-executor --items=1 --rhis --synthetic-data \
  --service-adapters=aap,ao,satellite,gitea,grafana
aap-demo scenario test
ansible-playbook -i localhost, \
  <printed-harness-path>/playbooks/validate-synthetic-scenario.yml
```

`--synthetic-data` works with `--demo`, `--poc`, `--consulting`, `--aas`,
`--rhis`, and `--education`. The optional `--service-adapters=` list is limited
to `aap`, `ao`, `satellite`, `gitea`, and `grafana`; when omitted, the harness
includes all five. `--demo --demo-data` remains a Demo-specific shorthand. The
generated data is deterministic, non-secret, retained locally for one day, and
declares `external_actions: false`. It does not create service objects or
credentials. Its entries are only named `aap_demo.synthetic.<scenario>.*`
references marked `credential_materialized: false`; they cannot access a real
system.

Every generated service adapter records the object types it may eventually
materialize and the same mandatory live gates:

| Service | Allow-listed future object types |
| --- | --- |
| AAP | Organization, project, inventory, job template, credential |
| AO | Workflow, approval, integration binding |
| Satellite | Organization, content view, activation key, host collection |
| Gitea | Organization, repository, team, webhook |
| Grafana | Folder, dashboard, data source, service account |

All adapters remain `live_mutation_allowed: false` until an approved target,
named encrypted-Vault credential reference, and service-owner boundary exist.
The manifest captures those gates but cannot satisfy them or bypass them.

Use this harness to test parsing, dashboard rendering, local playbook/role
shape, and failure handling as code changes. It cannot prove AAP, AO, Satellite,
Gitea, Grafana, or any target works. Live materialization needs a separately
approved adapter, a named owned environment, a service owner, and encrypted
Vault-backed credentials.

### Development simulation contract

For a roadmap item to be exercised during development, document these fields in
the item's owning design page or test fixture:

| Field | Required development value |
| --- | --- |
| Fixture identifier | Stable, descriptive, and scoped to the item. |
| Inputs | Synthetic, non-secret values only. |
| Dependencies | Test doubles, local files, or in-process fakes—not a target or vendor service. |
| Permitted state | A temporary test directory or clearly owned local state path. |
| Evidence | Expected lifecycle/UI/API result and focused test command. |
| Retention and cleanup | Expiry period plus the exact owned state that can be removed. |
| Safety assertion | `external_actions: false`; no credential, inventory, installer, network target, or privileged action. |

The executor may use this contract to implement a fixture-backed increment and
record it as simulated evidence. The production roadmap row stays open until
its separate real approval and live-evidence requirements are met.

## Edit history

- `2026-12-20T19:07:29Z` — Requested by: user — Change: add synthetic scenario fixtures —
  Synopsis: Documented deterministic non-interactive scenario definitions and the reusable
  development simulation contract, guided validation path, and roadmap-executor handoff for
  local test and demo validation.
- `2026-12-20T19:35:57Z` — Requested by: user — Change: make executor fixture selection easier
  to use — Synopsis: Added short scenario and component choices for a single synthetic test plan
  without adding an installation action.
- `2026-12-20T19:47:23Z` — Requested by: user — Change: make the dashboard command work from
  the v2 CLI — Synopsis: Clarified the fixture-to-dashboard local-only path and evidence boundary.
- `2026-12-20T20:04:33Z` — Requested by: user — Change: give each scenario its own dashboard
  port — Synopsis: Documented stable PoC, RHIS, and other scenario workspace ports for fixture review.
- `2026-12-22T17:24:49Z` — Requested by: user — Change: extend synthetic scenario data and service-adapter
  contracts to every scenario — Synopsis: Documented the generic `--synthetic-data` harness, explicit
  adapter contracts, and immutable live-mutation gates.
