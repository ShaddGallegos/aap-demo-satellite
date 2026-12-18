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
**SATELLITE | Bootc Image Mode Request** survey requires the selected immutable
source manifest and separate non-secret approval references for the dedicated
builder, destination registry/repository, signing/verification authority,
retention, and rollback window. The answers are AAP job evidence, not Vault
credentials; registry credentials and signing material remain in protected,
scoped credential objects. A native AO approval remains required before every
later implementation stage, including a canary, image switch, or rollback.

After the intake approval, start **Satellite Bootc Read-Only Preflight Review**
in AO. Its AAP survey accepts only the selected immutable manifest plus safe
references to source-signature/attestation, destination push-only verification,
Satellite capability, builder-connectivity design, storage, and rollback
evidence. It performs no connection or change. The following AO approval is
therefore a build-design review boundary, not permission to create a builder,
registry path, credential, content, canary, switch, or rollback.

## Edit history

- `2026-12-15T17:41:28Z` — Requested by: user — Change: proceed with automated bootc remediation
  — Synopsis: Added the immutable, non-secret bootc manifest contract and fail-closed preflight boundary.
- `2026-12-16T19:09:12Z` — Requested by: user — Change: make each RM-BOOTC-01 decision an
  approval survey — Synopsis: Documented the six non-secret implementation-contract approvals
  and their distinction from Vault-backed credentials.
- `2026-12-16T20:13:40Z` — Requested by: user — Change: proceed with the next Bootc stage —
  Synopsis: Documented the evidence-only preflight workflow and its separate build-design approval boundary.
