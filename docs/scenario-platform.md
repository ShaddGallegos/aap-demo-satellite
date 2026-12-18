---
type: Guide
title: Scenario-driven platform design
description: Phase-1 non-live profiles, state evidence, and boundaries for six aap-demo scenarios.
tags: [scenarios, design, non-production]
---

# Scenario-driven platform design

This is the Phase-1 design foundation for six non-production scenarios. It
does not configure a customer environment, external Git, VPN, cloud resource,
telemetry endpoint, credential, or remediation. Those require separately
reviewed implementation work and explicit owner approval.

## Architecture

```mermaid
flowchart LR
  profile[Scenario profile\nnon-secret intent] --> state[Private local state\nXDG state directory]
  state --> plan[Non-live plan and validation]
  plan --> future[Later approved adapters]
  future --> aap[AAP reviewed playbooks]
  future --> ao[AO approval gates]
  future --> satellite[Satellite lifecycle]
  future --> reporting[Reporting evidence]
  vault[Encrypted credential Vault] -. credential references only .-> future
```

The state record is `~/.local/state/aap-demo/scenario.yaml` by default, not
`~/.config/aap-demo/state.yaml`: it holds only Vault-key references and the
non-live action boundary. Every answer accepted by the interactive intake is
written to the encrypted shared Ansible Vault at `~/.ansible/conf/env.yml`.
The state file is mode `0600` and moves with `XDG_STATE_HOME` or `AAP_DEMO_DIR`.

## Phase-1 commands

```bash
aap-demo scenario list
aap-demo scenario plan --scenario demo --openshift sno --platform libvirt
aap-demo scenario record --scenario poc --product aap,fleet-reporting --yes
aap-demo scenario test
aap-demo scenario update --add-product ao --add-node lab-node-1.example.test --yes
aap-demo scenario configure
aap-demo scenario bindings
```

`plan` and `test` are non-live. `record` only persists the reviewed,
non-secret desired profile after `--yes`; it does not provision anything.

`update` records a non-live delta against the previously recorded profile. It
can add or remove approved product identifiers, add a hostname/IP reference,
and register an absolute `https://` or `ssh://` Git reference with its chosen
credential *type*. It never contacts that server or node. URLs containing a
username, token, query string, or fragment are rejected. The actual Git or
machine credential belongs in the encrypted Vault and is a later,
separately-approved implementation step.

`configure` is the interactive equivalent for a new scenario. It prompts for
the scenario, products, platform, canary/target references, optional Git and
telemetry endpoints, notification channel types, VPN intent, change ID,
maintenance window, and rollback reference. It requires an interactive terminal
and a final affirmative answer before writing state. It never prompts for a
password, token, private key, or pull secret. Every accepted answer—including
safe metadata such as approval ID, platform, endpoint, and rollback
reference—is encrypted in the shared Vault. The local state file records only
the resulting Vault-key references.

The intake also asks which systems may consume those references: **AAP**, **AO**,
and/or **Satellite**. That selection is encrypted with the rest of the intake
and is required by a future credential-materialization adapter. No value is
copied to every system by default, and choosing a consumer does not contact it
or create a credential by itself.

`bindings` renders the redacted credential-materialization plan for the one
recorded intake. It shows the Vault-key references, the approval keys required
before a change, and the owning adapter for AAP, AO, and Satellite. It neither
decrypts a Vault value nor contacts an API. A future `apply` implementation
must honor the encrypted consumer choice and verify the endpoint, change
window, and rollback reference before it creates or updates a credential.

## Profiles

| Profile | Purpose | Security boundary | Dashboard intent |
| --- | --- | --- | --- |
| `demo` | Repeatable solution storytelling | Isolated deterministic synthetic data only | Executive value and workflow narrative |
| `poc` | Disposable customer evaluation | No customer connectivity by default | Acceptance criteria and capacity |
| `consulting` | Delivery assessment | No remote access before named scope, connectivity, and credential review | Engagement health and assessment evidence |
| `aas` | Managed-service design | Tenant isolation and approval-gated connectivity | Tenant NOC/SOC command center |
| `esd` | Internal delivery catalog | Approved catalog, lease, and rollback boundaries | Deployment and lease lifecycle |
| `education` | Guided hands-on learning | Separate student identities and single-server control plane | Classroom progress and guided learning |

## What comes next

Phase 2 may add implementation adapters only after each profile has an owner,
supported target, credentials held in the encrypted Vault, network boundary,
approval path, retention decision, and recovery evidence. The ranked work and
evidence requirements remain in the [roadmap](ROADMAP.md).

## Edit history

- `2026-12-15T18:29:37Z` — Requested by: user — Change: design six scenario profiles and begin
  Phase 1 — Synopsis: Added the non-live scenario architecture, profile boundaries, private state contract,
  and planning commands.
- `2026-12-15T18:57:23Z` — Requested by: user — Change: proceed with Phase 2 and the remaining
  work — Synopsis: Documented the approval-required, credential-free scenario update contract and its
  external-action boundary.
- `2026-12-15T19:04:58Z` — Requested by: user — Change: prompt for missing scenario setup details on
  the fly — Synopsis: Documented the TTY-only intake wizard, approval evidence, and a Vault-reference-only
  credential boundary.
- `2026-12-15T19:14:46Z` — Requested by: user — Change: store every prompted value in the encrypted
  Vault — Synopsis: Updated the scenario-state boundary so local state retains only Vault-key references.
- `2026-12-15T20:44:15Z` — Requested by: user — Change: proceed — Synopsis: Added explicit AAP, AO,
  and Satellite consumer selection to prevent automatic credential fan-out.
- `2026-12-16T00:03:53Z` — Requested by: user — Change: proceed — Synopsis: Added the redacted
  AAP, AO, and Satellite credential-binding plan and its explicit apply boundary.
