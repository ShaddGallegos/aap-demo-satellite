---
type: Guide
title: Post-quantum cryptography readiness proof of concept
description: A read-only AAP, Satellite, Automation Orchestrator, and Lightspeed pattern for PQC discovery, monitoring, and approval-gated follow-up.
tags: [pqc, cryptography, security, aap, satellite, automation-orchestrator, lightspeed]
status: active
stale_after: 2027-03-07
resource: https://github.com/RedHatOfficial/aap-demo
---

# Post-quantum cryptography readiness proof of concept

The `pqc-readiness` add-on is a versioned, read-only readiness pack. It
prepares local AAP playbooks; it does not install a package, contact a host,
create an AAP object, change Satellite content, or modify cryptography.

```bash
aap-demo enable pqc-readiness
```

The immediate outcome is a reviewable asset pack in
`addons/pqc-readiness/`. Import it into an owned AAP project only after an
operator has selected a reviewed RHEL 8, 9, or 10 canary or representative
inventory and attached a least-privilege, Vault-backed machine credential.

## What this proof of concept does

`PQC | Discovery` gathers a compact, redacted per-host snapshot of the active
system-wide crypto policy, package presence, OpenSSL release, availability of
an effective SSH daemon policy, and common system certificate-directory state.
It writes the compact `pqc_readiness_discovery` AAP job artifact. It does not
copy certificate content, private keys, host keys, trust anchors, full SSH
configuration, or service data into the artifact.

`PQC | Monitor` imports the same read-only discovery workflow. Schedule it in
AAP only after the inventory owner agrees to the cadence and artifact access.
It is an evidence refresh, not an event-driven policy change.

`PQC | Remediation Review` records a change reference, exact protocol scope,
canary-validation result, and rollback reference. It always ends as
`reviewed-no-change`. This explicit stop point makes the intended boundary
visible: a separate, source-controlled, protocol-specific remediation must be
tested and approved before it is introduced.

The pack follows the recommended first step of cryptographic inventory. The
[NSA advisory](https://www.nsa.gov/Press-Room/Press-Releases-Statements/Press-Release-View/Article/4662430/nsa-advises-immediate-transition-to-post-quantum-cryptography-to-protect-nation/)
calls for inventorying public-key cryptography, signatures, firmware validation,
and modernization plans. Red Hat similarly says to inventory TLS, SSH, IPsec,
PKI, identity, signing, firmware, and Wi-Fi, while retaining owner, version,
algorithm, trust-anchor, and data-lifetime context. This small lab snapshot is
only the beginning of that inventory; it is not a compliance determination.

## AAP, Satellite, AO, and Lightspeed roles

| Component | Role in this proof of concept | Boundary |
| --- | --- | --- |
| AAP | Stores the owned project, scoped inventory and credential, templates, schedule, and compact job artifacts. | Run discovery first. No template should accept an arbitrary command, crypto policy, algorithm, or certificate value through a survey. |
| Satellite | Supplies approved RHEL inventory, content view, lifecycle environment, and remote-execution trust when it manages the hosts. | This pack does not call the Satellite API, change content, activation keys, repositories, or host configuration. |
| Automation Orchestrator | Coordinates review of the discovery artifact and the named approval that precedes a later change. | AO has no host or Satellite credential and must not approve itself or launch broad remediation. |
| Ansible Lightspeed | Explains the compact artifact or helps draft a change plan in a non-production review. | It is advisory only. Do not give its identity host/Satellite credential use, approval rights, or permission to launch a changing template. |

```mermaid
flowchart LR
  Satellite[Satellite-approved inventory\nand content context] --> AAP[AAP: PQC discovery\nor scheduled monitor]
  AAP --> Artifact[Compact redacted\nreadiness artifact]
  Artifact --> AO[AO: named human\nreview and approval]
  Artifact --> LS[Lightspeed: advisory\nexplanation only]
  AO --> Gate{Canary compatibility,\nrollback and change scope approved?}
  Gate -- no --> Reassess[Correct inventory or plan\nand run discovery again]
  Gate -- yes --> Separate[Separately reviewed\nprotocol-specific change]
```

## AAP template sequence

Create three templates from the imported project. Use a dedicated low-privilege
identity for read-only discovery. Do not put passwords, tokens, certificates,
private keys, or Satellite credentials in surveys, inventory variables, extra
vars, job output, or an AO workflow context.

| Template | Input | Output | Change boundary |
| --- | --- | --- | --- |
| `PQC \| Discovery` | Reviewed RHEL inventory | `pqc_readiness_discovery` artifact | Read-only host evidence. |
| `PQC \| Monitor` | Same reviewed inventory, optionally an approved schedule | Fresh discovery artifact | Read-only; a schedule does not authorize remediation. |
| `PQC \| Remediation Review` | Change reference, protocol scope, canary result, rollback reference | `pqc_remediation_review` artifact | No host change; it proves that review inputs exist. |

The community [PQC Discovery and Scoped Remediation guide](https://ansible-tmm.github.io/solution-guides/README-PQC-Discovery)
is a useful reference for a broader discovery program and its separate
collection. Treat any third-party collection, role, execution environment, or
remediation as a separate supply-chain review: pin and scan it, verify its
support status, test it on a disposable canary, and import it through the
customer-approved Automation Hub path.

## Non-negotiable remediation boundary

Do not infer that a successful TLS connection, a package version, a policy
name, or the output of this proof of concept means a host is PQC-ready, CNSA
2.0 compliant, FIPS compliant, interoperable, or safe to change. Red Hat
explicitly distinguishes product PQC capability from CNSA 2.0 and FIPS
compliance, and directs customers to exact product-version, protocol,
configuration, and constraint information in its guidance.

Before a protocol-specific change, require all of the following:

1. A named owner and exact system/service inventory.
2. The public-key algorithm, signature, key exchange, trust chain, firmware,
   client population, and data lifetime affected by the change.
3. A canary compatibility test with the actual clients, intermediaries, and
   monitoring/backup/security agents.
4. A maintenance/change reference, defined rollback evidence, and a named
   human approval in AO or the organization’s approved change process.
5. A separately reviewed AAP implementation that executes serially and does
   not weaken TLS, SSH, package-signature, Satellite, or certificate trust.

RHEL 10 includes initial NIST-approved PQC algorithms, but migration is a
multi-year compatibility program, not a blanket setting to turn on. Use the
[Red Hat PQC overview](https://www.redhat.com/en/technologies/linux-platforms/enterprise-linux-10/post-quantum-cryptography)
and [accelerated migration guidance](https://access.redhat.com/kb/guidance-on-accelerated-post-quantum-migration)
for current product-specific decisions.

## Monitor and report safely

Use the compact AAP artifact for trends such as inventory coverage, active
crypto-policy distribution, and which systems still need an owner review.
Keep detailed certificate, SSH, application, and firmware evidence in the
appropriate protected system of record. A dashboard or Lightspeed conversation
may summarize the compact artifact, but it must not receive raw credentials,
private keys, full certificate stores, or unredacted configuration files.

Treat a failure to collect data as an **unknown state**, not as a finding to
remediate automatically. Correct access, operating-system support, or
inventory scope, then rerun discovery. A missing or changing result is a reason
to review the target; it is never authorization to change a cryptographic
policy or restart a service.

## Edit history

- `2026-12-07T22:21:04Z` — Requested by: user — Change: add a Red Hat PQC proof of concept
  operated through Ansible, AO, Satellite, and Lightspeed — Synopsis: Documented the opt-in
  read-only discovery, monitoring, approval-review workflow, integration roles, and
  protocol-specific remediation boundary.
