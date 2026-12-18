---
name: aap-artifact-provenance-guard
description: Review third-party source, packages, charts, and container artifacts before aap-demo intake. Use for RHIS provisioners, image catalogs, forks, mirrors, or dependency additions; it does not install or run artifacts.
---

# AAP artifact provenance guard

Use this skill before adding, mirroring, cataloging, installing, or executing
third-party source, a package, a chart, an execution environment, or a
container. It is an evidence and policy gate, not authorization to pull, run,
publish, copy, or modify an artifact.

## Establish a reviewable artifact identity

- Record the source repository URL and immutable revision, or the complete
  image reference with immutable digest. A mutable tag, branch, release name,
  or dashboard label is discovery information, not an approved identity.
- Identify the upstream owner, license, intended use, supported AAP/AO and
  platform versions, and the local adapter boundary. Do not present an
  experimental compatibility claim as supported integration evidence.
- Keep credentials, pull secrets, registry endpoints, and private inventories
  out of review records, catalog data, tests, and source control. Use the
  encrypted Vault and `aap-demo-secret-config-guard` when access requires a
  credential.

## Require evidence appropriate to intake risk

- For source: retain the reviewed revision, license/provenance result, and an
  SBOM or dependency inventory sufficient to identify transitive components.
- For a container or execution environment: retain its immutable digest,
  publisher/signature-verification result, SBOM, vulnerability assessment with
  disposition for relevant findings, and an explicit allow-list decision.
- For a package or chart: retain the exact version and integrity mechanism,
  license/provenance result, dependency inventory, and compatibility decision.
- Make the catalog extractor read-only and offline where feasible. It may expose
  only allow-listed, non-secret metadata. It must not execute entrypoints,
  install embedded dependencies, or make network calls merely to enumerate
  contents.

## Enforce the decision boundary

Reject an unpinned artifact, missing evidence, incompatible platform claim,
unknown license, unreviewed high-severity finding, or catalog action that would
run arbitrary code. Record the unmet evidence and leave the associated roadmap
item open or deferred. Do not weaken signature verification, TLS, or package
integrity checks to unblock intake.

Only after a named local owner has approved the exact immutable identity and
evidence may a separately authorized workflow obtain or inspect the artifact.
Installation, service startup, Gitea publication, remote registry actions, and
production use each need their own explicit scope.

## Verification

Add focused tests that reject mutable image references, unallow-listed
artifacts, secret-bearing catalog fields, and incompatible versions. Verify
that positive catalog fixtures never require starting the target container.
Run the existing secret audit and applicable unit tests; report evidence that
was not obtained rather than substituting a simulated result.

## Edit history

- `2026-12-18T02:52:26Z` — Requested by: user — Change: recommend and institute skills or guardrails
  before continuing — Synopsis: Added a narrow third-party artifact provenance guard for RHIS source
  and container intake.
