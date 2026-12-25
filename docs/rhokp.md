---
type: Guide
title: Red Hat Offline Knowledge Portal intake
description: Prepare a reviewed offline-content collection without exposing CDN credentials or fetching content.
tags: [rhokp, offline, content, security]
status: draft
---

# Red Hat Offline Knowledge Portal intake

The **RHOKP** dashboard tab is available in every aap-demo scenario. It shows
local aap-demo guidance and whether an approved offline content bundle is
available. It does not ask for a password, contact a CDN, download content, or
turn a local plan into an approval.

## Prepare a content intake decision

Create a non-secret decision-record template, replace its decision references
with approved records, then validate it locally:

```console
aap-demo contract fixture --kind rhokp-content-intake > rhokp-content-intake.yml
aap-demo contract validate --kind rhokp-content-intake --file rhokp-content-intake.yml
```

The record requires the exact approved content collection, immutable SHA-256
digest, source-provenance evidence, license and attribution decision,
version-support matrix, update policy, local-access/retention decision, and
scenario mapping. It rejects URLs and secret-like input so an endpoint, token,
or password cannot be accidentally committed with the plan.

## Authentication profiles

The record selects one profile name. It stores neither a Vault key nor a value.
The future reviewed importer resolves the matching credential only from the
encrypted shared Vault.

| Profile | Existing Vault-backed credential | When it may be used |
| --- | --- | --- |
| `redhat-cdn-basic-auth` | `aap_demo.redhat.cdn_username` and `aap_demo.redhat.cdn_password` | Only when the approved source explicitly supports Red Hat CDN basic authentication. |
| `redhat-offline-token` | `aap_demo.redhat.offline_token` | Only when the approved source explicitly supports that Customer Portal token flow. |
| `automation-hub-token` | `ah_offline_token` | Only for an approved Automation Hub content source; it is not interchangeable with CDN credentials. |

These entries already belong in `~/.ansible/conf/env.yml`, protected by
`~/.ansible/conf/.vaultpass.txt`. Do not enter them in the dashboard, plan,
command line, environment file, Git repository, or log.

## Before an import can run

The decision record is not an importer. A later adapter may authenticate and
download only after the named owners approve the exact artifact identity and
the provenance, license, supported-version, update, retention, and local-access
evidence. It must verify the immutable artifact before publishing it locally,
retain only approved metadata, redact all diagnostics, and provide a tested
removal/recovery path. This remaining work is tracked as `RM-RHOKP-01`.

## Edit history

- `2026-12-23T19:18:24Z` — Requested by: user — Change: enable Vault-backed RHOKP credential use —
  Synopsis: Documented the non-secret intake decision and existing Vault profile mapping without downloading content.
