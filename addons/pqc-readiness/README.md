# PQC readiness proof of concept

This opt-in asset pack prepares a **read-only** post-quantum cryptography
(PQC) readiness proof of concept for Ansible Automation Platform (AAP),
Satellite-managed inventories, Automation Orchestrator (AO), and
advisory-only Lightspeed use.

```bash
aap-demo enable pqc-readiness
```

Enablement validates local, versioned files only. It creates no AAP project,
credential, inventory, host connection, package installation, Satellite
content setting, crypto-policy change, SSH/TLS change, certificate, or service
action.

Import the playbooks into an owned AAP project, attach a reviewed RHEL 8/9/10
inventory and least-privilege Vault-backed machine credential, then run
`PQC | Discovery` first. It records only a compact AAP artifact: RHEL major,
active crypto policy, component presence, OpenSSL release, SSH policy
availability, and certificate-directory count. It does not copy certificate
contents, host keys, trust anchors, private keys, or full service
configuration into job output.

`PQC | Monitor` is the same read-only collection for an AAP schedule or an
approved event-triggered run. `PQC | Remediation Review` requires a change
reference, exact protocol scope, completed canary validation, and a rollback
reference, but **never makes a host change**. Its purpose is to preserve the
approval boundary before a separately reviewed protocol-specific implementation.

See [the full guide](../../docs/pqc-readiness.md) before importing the pack.

## Edit history

- `2026-12-07T22:19:36Z` — Requested by: user — Change: add a Red Hat PQC proof of concept
  operated through Ansible, AO, Satellite, and Lightspeed — Synopsis: Added the local-only PQC
  readiness asset-pack entry point and its read-only operating boundary.
