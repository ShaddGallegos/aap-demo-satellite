---
type: Reference
title: Glossary of products and services
description: Plain-language definitions and roles for products, services, and local lab components used by aap-demo.
tags: [reference, glossary, architecture]
---

# Glossary of products and services

This is a vocabulary guide, not an installation or readiness report. An entry
can describe a supported option even when it is not enabled in the current lab.
Use **Demo readiness** and **Check integrations** for current, non-destructive
evidence. Product availability and support status are governed by the relevant
Red Hat documentation and subscription.

| Term | Synopsis | Definition | What it does in this lab |
| --- | --- | --- | --- |
| Ansible Automation Platform (AAP) | Red Hat's automation platform. | The product family that includes automation control, content, event-driven automation, and related services. | Provides the central automation experience used by the scenarios. |
| Automation Controller | The job-control service in AAP. | AAP component that stores inventories, projects, credentials, templates, and job history, then runs approved automation. | Launches the demo templates and records their job output. |
| Private Automation Hub (PAH) | Managed Ansible content service. | AAP component for collections, execution environments, and content repositories. | Supplies curated automation content after its remotes and syncs are configured. |
| Event-Driven Ansible (EDA) | Event-to-automation capability. | AAP component that evaluates rulebooks and can start a defined action when an approved event matches. | Supports the guarded event demo; it does not create an event source or activation by itself. |
| Execution environment | Reproducible automation runtime. | A container image containing Ansible, collections, Python packages, and system dependencies needed by a job. | Makes a template's runtime dependencies explicit. |
| Decision environment | Reproducible event-decision runtime. | A container image used by EDA with rulebook and event-source dependencies. | Is an optional prerequisite for EDA scenarios; it is not an approval bypass. |
| Automation Orchestrator (AO) | Approval-aware orchestration layer. | A separately deployed service that can coordinate tools, workflows, and operator approval steps. | Hosts the Lightwell and AI-advisory workflow boundaries when enabled. |
| Model Context Protocol (MCP) | Tool-integration protocol for AI clients. | A protocol through which compatible clients discover constrained tools and resources. | The AAP MCP service can expose selected AAP capabilities to an authenticated client. |
| Ollama | Local model runtime. | A service for serving supported language models through a local API. | Can provide the local model endpoint used by AO and the Lightspeed demo configuration. |
| Ansible Lightspeed | AI assistance for automation work. | Red Hat's AI-assisted experience for Ansible-related tasks; individual integration paths can have separate support status. | The optional local deployment uses the configured model endpoint; it must be qualified separately. |
| Gitea | Self-hosted Git service. | A Git repository and collaboration web application. | Holds owned demo repositories and reviewed playbook or pull-request changes. |
| AAP Fleet | aap-demo's local managed-host pool. | The project name for locally managed RHEL QEMU virtual machines; it is not a separate Red Hat product named Fleet. | Supplies disposable, reachable demonstration targets registered in AAP. |
| Red Hat Satellite | Lifecycle and content management service. | A Red Hat product for managing registered systems, content, subscriptions, and selected lifecycle tasks. | The optional lab can provide Satellite-backed inventory, content, and managed-host demonstrations. |
| Ansible Product Demos (APD) | Curated AAP learning content. | Upstream demo projects, templates, and supporting records for different automation domains. | Imports scenarios that the operator reviews and launches deliberately in AAP. |
| Lightwell CI/CD simulation | Safe CI/CD learning scenario. | Project-owned simulation content; it is not a Lightwell product or backport service. | Demonstrates a reviewed pull request, CI, automation, and approval pattern. |
| OpenFlake | Change-request simulation endpoint. | An external service used by the Lightwell scenario to simulate a change API. | Supplies the scenario's configured test endpoint; it is verified separately and never implies production access. |
| ServiceNow | External service-management platform. | A third-party IT service-management system used for incidents, requests, approvals, and records. | The optional recovery demo can prepare an approval-gated integration; it does not contact a ServiceNow instance during preparation. |
| Open Policy Agent (OPA) | Policy decision service. | An open-source policy engine that evaluates declarative rules. | Optional policy integration that can add policy checks to AAP-related workflows. |
| OpenShift Local / CRC | Local OpenShift runtime. | The single-node OpenShift environment used for the local learning cluster. | Hosts AAP and optional in-cluster services on the operator workstation. |
| Credential Vault | Encrypted local secret store. | The project-managed Ansible Vault file at `~/.ansible/conf/env.yml`. | Stores secrets and references outside the repository; the dashboard never returns secret values. |
| Role-based access control (RBAC) | Permission model based on an assigned role. | A model that permits actions through a reviewed role, scoped membership, and server-side policy rather than a browser control. | The planned cross-product model combines role, tenant, scenario, workspace, resource, and action checks; it does not create permissions today. |
| Tenant administrator | Tenant-local access manager. | A future role that manages approved users, memberships, and tenant-local roles for exactly one tenant. | Cannot access another tenant or act as a platform administrator. |
| Break-glass access | Exceptional, temporary incident access. | A time-bound, approved support path with a reason, scoped authority, audit trail, and post-use review. | Is never standing administrator access and is not implemented by the local planning assets. |
| Cloud or VMware profile | Non-secret deployment plan. | A mode-0600 JSON planning file with ownership, network, identity-reference, and node-plan information. | Supports read-only provider preflight only; it does not create provider resources. |

## Exit status and workflow outcomes

An exit status belongs to the command that emitted it; it is not a universal
health score for a Red Hat product. `0` means that command completed its stated
operation. Any other status requires the command output and the local workflow
journal to interpret. Dashboard severities are separate: an install can finish
with a **deferred** warning after independently safe phases complete.

| Command or layer | Status | Meaning in this project | What to do |
| --- | --- | --- | --- |
| `aap-demo` public CLI | `0` | The requested command completed. Check the final workflow summary for deferred work. | Review Dashboard Notifications and the journal when warnings are present. |
| `aap-demo` public CLI | nonzero | A validation, trust, integrity, configuration, or component boundary stopped the command. There is no single public mapping for every nonzero value. | Read the terminal evidence and journal; run `aap-demo steward scan` before retrying. |
| aap-demo workflow helper | `75` | Internal, recoverable defer signal. The parent records a named warning and can continue only with independent phases. It is normally consumed rather than exposed as the final CLI status. | Use the warning's targeted retry command. |
| aap-demo Satellite helper | `76` | Internal Satellite version-upgrade defer signal, mapped to the workflow's recoverable `75` path. | Review the Local Capture Mailbox notice and supported maintenance evidence. |
| Bash / POSIX shell | `126`, `127`, `128 + N` | Command could not execute, command was not found, or the process ended from signal `N`. | Fix the local command, dependency, or interruption; do not classify these as a product health result. |
| `dnf check-update` | `0`, `100`, `1` | No updates, updates available, or an error. The Satellite maintenance adapter uses `100` to proceed with its supported package-update path. | Treat `1` as evidence to triage; do not use `--skip-broken` or similar bypasses. |
| `satellite-maintain` | `0` or nonzero | Satellite does not publish one stable, universal numeric taxonomy for every subcommand. aap-demo records package/upgrade failures as named deferred workflow outcomes only where later work is independently safe. | Use the command's own output plus `satellite-maintain health check` and `service status`. |
| Satellite Hammer | `0` or nonzero | Hammer subcommands report success or a command/API/selection failure. `MANIFEST_SAME` is a Foreman response text, not an exit code; this project recognizes that exact unchanged-manifest result as a successful no-op. | For any other nonzero result, retain the terminal output and stop for review. |
| `subscription-manager`, `oc`, OpenShift Local (`crc`) | `0` or command-specific nonzero | These tools do not share a cross-product numeric error catalog. Their subcommand output is authoritative. | Run the same command with `--help` or the product diagnostic command; do not infer one tool's code from another. |
| Ansible / AAP jobs | shell status and job state | A playbook command's status is not enough to describe a Controller job. Use the job's **successful**, **failed**, **error**, or **canceled** state and its redacted job output. | Inspect the AAP job record or use the dashboard integration evidence; do not suppress task failures blindly. |

The `dnf` contract is documented in the [DNF command reference](https://dnf.readthedocs.io/en/latest/command_ref.html#check-update-command).
For Satellite, use Red Hat's [health and service-status guidance](https://docs.redhat.com/en/documentation/red_hat_satellite/6.19/html/administering_red_hat_satellite/retrieving-the-status-of-services-by-using-cli_dr-backup-restore)
and [Hammer CLI reference](https://docs.redhat.com/en/documentation/red_hat_satellite/6.19/html/using_the_hammer_cli_tool/using-the-hammer-cli-tool).
Ansible task failure handling is documented in the [Ansible error-handling guide](https://docs.ansible.com/projects/ansible-core/latest/playbook_guide/playbooks_error_handling.html).

See the [demo system map](demo-systems.md) for how these pieces are connected in
each learning scenario.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-23T17:48:25Z` — Requested by: user — Change: proceed with all RBAC recommendations — Synopsis: Added plain-language RBAC, tenant-administrator, and break-glass definitions with their planning-only boundary.

- `2026-12-08T17:39:26Z` — Requested by: user — Change: add Red Hat and project exit codes to the glossary — Synopsis: Added the documented aap-demo workflow signals, shell and DNF codes, and safe interpretation boundaries for Satellite, Hammer, OpenShift, and Ansible outcomes.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Wrapped the public reference links and preserved the complete audit trail without weakening content linting.
