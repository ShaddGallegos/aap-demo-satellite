# Bootc image manifests

Each real manifest is a reviewed, non-secret record of one immutable RHEL bootc
source image and its exact Satellite destination. Keep approved manifests in a
separately reviewed private source repository; this public example is invalid
on purpose and cannot be selected or applied.

Use the preflight on Satellite before creating an AAP request:

```bash
sudo satellite-lab/05-bootc-image-mode.sh --check approved-manifest.json
```

The manifest does not contain registry credentials, an activation key, a
password, a CA private key, or a free-form image URL. Registry access uses the
existing `aap_demo.redhat.registry_username` and
`aap_demo.redhat.registry_token` Vault entries through a protected AAP
credential and `podman --password-stdin`. A dedicated builder produces the disk
image; normal AAP execution environments do not receive privileged build access.

The destination repository must be push-only, without an upstream URL. The
survey records selection and change evidence only. A later native AAP approval
is required before canary provisioning, image switching, or rollback.

## Edit history

- `2026-12-15T17:41:28Z` — Requested by: user — Change: proceed with automated bootc remediation
  — Synopsis: Added the immutable, non-secret bootc manifest contract and fail-closed preflight boundary.
