---
type: Guide
title: Safety gates for preview and elevated-risk features
description: How aap-demo labels feature maturity and requires an explicit decision before selected changes.
tags: [security, safety, addons]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# Safety gates

Every public add-on has a machine-readable safety declaration in its
`scenario.json` contract. The declaration tells the CLI and dashboard whether
the path is standard, guarded, experimental, or preview, and describes the
boundary in plain language. It never contains a credential value.

| Label | Meaning | What happens |
| --- | --- | --- |
| Standard | Owned, ordinary lab capability with its documented safeguards. | A short boundary remains in the add-on contract. |
| Guarded | A changing, privileged, external-account, or otherwise sensitive capability. | The UI labels the boundary; many paths also require their own scoped change approval, acknowledgement variable, or native approval. |
| Experimental | A lab capability that needs explicit operator review. | The CLI and dashboard require an affirmative decision before enablement. |
| Preview | Technology Preview or early-access capability. | The CLI and dashboard require an affirmative decision before enablement. |

## Decision flow

The dashboard shows the label and notice on every add-on card. For an
experimental or preview add-on, selecting **Enable** displays its notice and
asks for confirmation. The local dashboard API enforces the same confirmation;
a crafted browser request cannot skip it. Dashboard acknowledgements are used
only for that child process, are never returned by the dashboard, and are never
treated as a general bypass.

For a full-demo profile, the interactive CLI presents every still-unapproved
review together before quiet automation starts, then asks once whether to
continue with the listed actions. For example, a Lightwell profile can show
both the Lightspeed model installation notice and the Satellite subscription
allocation/manifest-download notice in that single review. An affirmative
answer saves each exact feature ID as safe metadata at
`aap_demo.safety.feature_consents` in the encrypted shared Vault and adds it
to the current workflow's `AAP_DEMO_FEATURE_CONSENT` value. This makes later
retries and nested automatic steps non-interactive without silently broadening
consent. Only the exact feature name is retained; `all`, wildcards, and generic
boolean values never grant consent. `aap-demo maintenance uninstall --apply
--reconfigure` removes this aap-demo metadata, and `--zero` removes the whole
Vault as documented by its explicit reset flow.

The same exact-scope entry is restored before a standalone `aap-demo enable`
command evaluates its safety gate. Therefore a feature approved during the
initial profile review is not asked again when an idempotent retry is needed.
An environment-supplied `AAP_DEMO_FEATURE_CONSENT` remains one-run only and is
never copied into the Vault.

The CLI prints the same review and accepts only `yes` or `y`. `no`, Enter, or
end of input stops before the add-on deploy script runs.

For approved unattended work, name each reviewed feature exactly:

```bash
AAP_DEMO_FEATURE_CONSENT=portal-operator aap-demo enable portal-operator
```

For a workflow that contains more than one reviewed feature, use a
comma-separated list of their exact IDs. Do not use a broad value such as
`true`, `all`, or a shell wildcard; those values grant no consent.

The Portal's default AMD64 path is standard. If its runtime architecture check
selects the ARM community-image path, it requires the separate
`portal-arm` acknowledgement:

```bash
AAP_DEMO_FEATURE_CONSENT=portal-arm aap-demo enable portal
```

`AAP_DEMO_FEATURE_CONSENT` is a temporary process override, intended for
reviewed CI or an approved one-off command. It is declared by the CLI but is
not written to the Vault merely because it was supplied in an environment.

## What a safety acknowledgement does not do

It does not grant permission to bypass TLS verification, host-key validation,
RBAC, vendor terms, entitlement, an AAP approval workflow, a change record, or
a maintenance window. It does not authorize production changes. Credentials
continue to belong in AAP credential objects and/or the encrypted Vault at
`~/.ansible/conf/env.yml`; safety prompts never accept secret values.

Use the add-on's own guide to understand its additional gates. Examples include
the per-job approval in the RHEL Leapp, Windows, Lightwell, and ServiceNow
demonstrations, and the explicit `PRODUCT_DEMOS_ENABLE_EDA=true` opt-in for
the EDA content package.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-04T19:25:24Z` — Requested by: user — Change: collect full-demo consent once at the prompt stage and automate approved actions — Synopsis: Documented the consolidated pre-quiet review, exact-scope persistence, and workflow-variable forwarding.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
- `2026-12-10T14:10:28Z` — Requested by: user — Change: make install prompts one-time and reuse their stored values — Synopsis: Documented exact-scope consent reuse for standalone recovery commands while preserving temporary environment overrides.
