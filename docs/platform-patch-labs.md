---
type: Guide
title: Platform Patch Labs
description: Opt-in, non-secret plans for RHEL Leapp, Windows, Oracle Linux, Ubuntu, and SUSE patch demonstrations.
tags: [patching, rhel, leapp, windows, oracle-linux, ubuntu, suse, security]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# Platform Patch Labs

Platform Patch Labs are optional learning plans. Selecting one in the local
dashboard, or running a `patch-lab` command, never creates a machine, installs
WSUS, downloads vendor content, changes an inventory, or contacts a target.

This separation matters: operating-system media, subscriptions, entitlement,
network policy, and maintenance approval are customer decisions. The base
`aap-demo` install remains small and repeatable; a selected lab becomes ready
only after the operator supplies its customer-approved inputs.

## What Satellite can do

Satellite is the Red Hat lifecycle authority in this project. It can also be a
central place to record the lab, publish approved generic artifacts, and host
customer-curated custom RPM content. AAP can use a Satellite inventory and
credential to orchestrate every selected platform.

The local Satellite build already enables the Foreman-side lab primitives for
DHCP, DNS, TFTP, HTTPBoot, Discovery, remote execution, Ansible, and Libvirt
compute management. Patch Labs does not inject an untracked Foreman plugin or
change Satellite internals. Its explicit prepare path uses the installed
Hammer interface to create only an owned custom product and repository.

That does **not** make Satellite a replacement for every vendor's update
service:

| Platform | Content authority | Satellite role | AAP role |
| --- | --- | --- | --- |
| RHEL major upgrade | Satellite lifecycle content or RHSM/CDN on a documented supported path | Supported Leapp plugin, content, remote execution, and host lifecycle authority | SSH and approval-gated Leapp assessment/upgrade templates, serially one host at a time |
| Windows Server | Microsoft Update, or an existing customer WSUS service | Optional catalog for approved installers/artifacts; not a WSUS service | PSRP over TLS and `ansible.windows.win_updates` |
| Oracle Linux | Oracle Linux Yum source, or customer-curated RPM source | Optional custom-RPM relay, marked experimental | SSH and DNF automation |
| Ubuntu | Customer APT mirror or Canonical Landscape | Optional artifact catalog only; not an APT repository | SSH and APT automation |
| SUSE Linux Enterprise | SCC/RMT or SUSE Manager | Optional custom-RPM relay, marked experimental | SSH and zypper automation |

The experimental RPM relay is useful for a disposable demo where the customer
already owns the source repository and its signing material. It is not a way to
bypass a vendor subscription, content license, or cryptographic validation.
Keep GPG checking enabled and make the source, release, lifecycle, and rollback
policy explicit.

## Why the Windows lab does not create WSUS

Windows Server Update Services is still usable for existing controlled estates,
but Microsoft has deprecated it and says the role is removed in Windows Server
2028. A new WSUS server also needs customer-owned Windows Server licensing,
update classifications/products, storage sizing, upstream and proxy policy,
TLS, service credentials, and a group-policy design. Creating one silently as
part of a local AAP demo would be neither portable nor safe.

The Windows lab therefore supports two explicit authorities:

- `microsoft-update` is the default for an Internet-connected, disposable
  demo target.
- `wsus` is for an existing customer-managed WSUS endpoint. Its HTTPS URL and
  CA chain are planned as non-secret connection values; its administrative
  credentials remain in the encrypted Vault.

Use PSRP over TLS with certificate validation. Do not use Basic authentication,
unencrypted WinRM, or a certificate-validation bypass for the demo.

## Choose and review a lab

The dashboard's **Patch Labs** menu is a selector and explanation, not an
installer. The same local-only commands are available from a terminal:

```bash
aap-demo patch-lab list
aap-demo patch-lab plan rhel-leapp
aap-demo patch-lab plan windows
aap-demo patch-lab profile init windows ~/.aap-demo/patch-labs/windows.json
aap-demo patch-lab profile validate ~/.aap-demo/patch-labs/windows.json
```

The created JSON file is mode `0600`. It is a reviewable plan containing
inventory and encrypted-Vault *references*, not credential values. It rejects
secret-like fields such as `password`, `token`, and `private_key`.

### Create an opt-in Satellite catalog

After reviewing the profile, set `satellite.enabled` to `true` and confirm the
organization, location, product, and repository names belong to this lab. Then
run this separate, explicit action:

```bash
aap-demo patch-lab prepare ~/.aap-demo/patch-labs/windows.json --apply
```

It reconciles an owned Satellite custom product and repository through Hammer:

- Windows and Ubuntu receive a **file** repository for approved ISO/WIM media,
  unattended configuration, drivers, and application artifacts.
- Oracle Linux and SUSE can select `satellite-custom-rpm` for a **yum**
  repository backed by an explicit HTTPS upstream.

It does not synchronize a repository, publish a Content View, configure WSUS
or APT, bypass a GPG/CA check, or provision a host. Those are separate,
customer-approved lifecycle actions. Satellite documents custom file content
as an HTTP/HTTPS artifact distribution mechanism and custom RPM products as a
separate content type; neither changes the Windows Update or APT protocols.

Store the corresponding secret values in the project Vault, not in that plan:

```text
~/.ansible/conf/env.yml
```

Use a distinct, least-privilege automation account for every platform. The
account should be scoped to the named lab inventory, and an approver should
review content source and maintenance-window changes before any future prepare
or patch execution workflow runs.

## Required operator inputs

Every lab needs the following before it can become a real scenario:

1. A customer-approved test inventory and a least-privilege AAP credential
   reference.
2. A management path restricted to the lab: PSRP over TLS for Windows; SSH for
   Linux platforms.
3. The exact OS release, vendor content authority, repository signing policy,
   reboot behavior, maintenance window, and rollback method.
4. Vault references for secret material and a record of the human approval.
5. A disposable target for the first execution and an audit path in AAP.

No dashboard selection changes any of these values. This keeps the system
idempotent: rerunning a planning command recreates the same reference-only
shape, and a completed base install has no hidden vendor-content side effects.

## RHEL Leapp major-version upgrades

The RHEL Leapp plan is intentionally stricter than a normal patch plan. It is
for a documented consecutive major-version upgrade only: 7→8, 8→9, or 9→10.
The exact supported target minor release must be confirmed against the current
Red Hat matrix for each host. To reach a later supported major release, complete
one fully reviewed and approved hop, validate the workload, then plan the next.

The separate `rhel-leapp-upgrade` addon provides guarded AAP assets and an AO
approval pattern. It never enables the Leapp plugin, creates a custom RHEL
repository, installs Leapp, or runs an upgrade during enablement. See
[RHEL Leapp major-version upgrades](rhel-leapp-upgrades.md) for the required
report, inhibitor, answerfile, backup, rollback, and per-reboot approval gates.

## Vendor references

- [Ansible Windows update module](https://docs.ansible.com/projects/ansible/latest/collections/ansible/windows/win_updates_module.html)
- [AAP 2.7: securely connect to Windows hosts](https://docs.redhat.com/en/documentation/red_hat_ansible_automation_platform/2.7/integrate-connect_securely_to_windows_hosts)
- [Microsoft: deprecated Windows Server features](https://learn.microsoft.com/en-us/windows-server/get-started/removed-deprecated-features-windows-server-2025)
- [Oracle Linux: use DNF](https://docs.oracle.com/en/learn/ol-dnf/)
- [SUSE: zypper package manager](https://documentation.suse.com/smart/systems-management/html/concept-zypper/concept-zypper.html)
