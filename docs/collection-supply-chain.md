---
type: Guide
title: Collection supply-chain emergency posture
description: Verify the reviewed local collection baseline and safely resume collection intake after the public Galaxy incident.
---

# Collection supply-chain emergency posture

The public Ansible Galaxy service is not an approved automatic content source
for this project. The December 2026 incident affected the public community
registry; this rule does not claim that a local collection, a Red Hat Automation
Hub remote, or a Private Automation Hub is safe without review.

`aap-demo` preserves existing local collections. It does not delete, refresh,
or replace them. It also refuses to download a missing `kubernetes.core`
collection during the legacy preflight and refuses to create or refresh the
APME local environment by downloading collections.

## What the local lock proves

[`collections/requirements.lock.json`](../collections/requirements.lock.json)
records the exact version and content-tree SHA-256 digest of the three reviewed
local collections used by the current host baseline:

- `ansible.posix` 2.2.2
- `kubernetes.core` 6.6.0
- `community.general` 13.4.0
- `community.okd` 6.0.0

Verify that baseline without contacting a registry:

```bash
python3 scripts/verify-collection-lock.py
```

The check succeeds only when a locally installed collection matches the lock.
It does not download a collection, validate a remote registry, inspect an AAP
execution environment, or establish that the same collection is safe on a
different host.

## Create a local inventory report

Generate a no-network report for the standard Ansible collection locations:

```bash
python3 scripts/inventory-collections.py --format text
```

The JSON default is suitable for a private evidence bundle. It includes the
collection name, version, declared source, metadata modification date,
incident-window indicator, local content digest, and path. It never reads a
Vault, sends a request, or changes content. To inspect a separate mounted or
CI cache, pass it explicitly:

```bash
python3 scripts/inventory-collections.py \
  --collection-root /approved/cache/ansible_collections --format json
```

Treat timestamps as triage clues, not proof of origin: copies, restores, and
filesystem changes can alter them. Retain the report with the reviewed artifact
comparison and target/job-use evidence.

## Safe operator response

1. Do not clear caches, reinstall collections, or retry a failed public Galaxy
   install as a workaround. Preserve the files and their metadata for review.
2. Inventory every collection path on the host, CI workers, AAP execution
   environments, project-sync containers, and internal mirrors. Record source,
   version, artifact/content digest, first/last install time when available,
   and the jobs or targets that used it.
3. Compare content obtained during the incident window against a reviewed,
   independently obtained artifact or publisher revision. A version number or a
   requirements-file checksum alone is not sufficient provenance.
4. Rotate only credentials that an incident investigation identifies as exposed
   or that ran untrusted automation. Follow the existing Vault and product
   credential-rotation process; do not place replacements in a lock file, Git,
   job variables, or terminal logs.
5. Repair and validate Private Automation Hub before using it as an internal
   content source. A configured or reachable remote is not proof that its
   content was reviewed.

## Resuming intake

A named content owner must approve each artifact before it is mirrored or used:
the exact source and immutable identity, signature or publisher evidence, SBOM
or dependency inventory, vulnerability disposition, AAP compatibility, and
the target content repository. Store only non-secret review references in Git.

Public Galaxy remains disabled. APME likewise has no public endpoint seed path.
A future reviewed internal mirror must use a separately designed, audited
source contract; it must not restore a public fallback.

See [Collection authentication](collection-authentication.md) for Vault-backed
Automation Hub credentials. Intake reviews must retain immutable identity,
publisher/signature evidence, dependency inventory, vulnerability disposition,
compatibility evidence, and an explicit allow-list decision.

## Edit history

- `2026-12-29T00:00:00Z` — Requested by: user — Change: apply Ansible Galaxy
  incident recommendations — Synopsis: Documented the fail-closed public-
  Galaxy posture, local-only baseline verifier, operator inventory steps, and
  reviewed-resumption boundary.
- `2026-12-29T00:00:00Z` — Requested by: user — Change: proceed with all
  supply-chain recommendations — Synopsis: Added the no-network local
  inventory-report procedure and its evidence/limitation boundary.
