---
type: Guide
title: AAP Demo documentation
description: Where to start, and the list of guides, references, and examples.
tags: [overview, okf]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# AAP Demo documentation

The [project home page](../README.md) is the short start. These pages are the rest.

## Guides

- [Install](guides/install.md) - Put the `aap-demo` command on your computer and update it later.
- [First deploy](guides/first-deploy.md) - Create the local cluster and install Ansible Automation Platform.
- [Choose a version](guides/choose-a-version.md) - Deploy AAP 2.7 or try 2.6.
- [Subscription](guides/subscription.md) - Get a manifest and apply it, or sign in through AAP.
- [Daily use](guides/daily-use.md) - Start, stop, pause, and check the cluster.
- [Add-ons](guides/addons.md) - Practice machines, product demos, and extras that still use the older command.
- [Addon scenario contracts](addon-scenario-contracts.md) - Lifecycle, dependency,
  ownership, readiness, and security boundaries for complex addons.
- [Safety gates](safety-gates.md) - Feature maturity labels, reviewed
  experimental/preview confirmation, and non-interactive consent boundaries.
- [Scenario matrix harness](scenario-harness.md) - Bounded non-live combination
  planning, contract-gap reporting, and isolated regression evidence.
- [Scenario-driven platform design](scenario-platform.md) - Phase-1 non-live profiles,
  private state evidence, and boundaries for demo, PoC, consulting, service, delivery, and education use cases.
- [Product demonstration scenario](scenarios/demo.md) - Repeatable synthetic-data product story.
- [Proof of concept scenario](scenarios/poc.md) - Bounded disposable acceptance evaluation.
- [Consulting assessment scenario](scenarios/consulting.md) - Assessment, engagement, and handoff planning.
- [Automation as a Service scenario](scenarios/aas.md) - Tenant-aware managed-service planning.
- [RHIS scenario](scenarios/rhis.md) - Catalog-driven Red Hat Infrastructure Standard planning.
- [Education lab scenario](scenarios/education.md) - Guided learning, reset, and completion planning.
- [TENANCY intake for managed-service scenarios](tenancy-intake.md) - A planning-only Ansible role,
  AAP survey, and AO review flow for a future AAS customer, project, or user boundary.
- [Cross-product identity, RBAC, and authorization](cross-product-rbac.md) - Plan a consistent,
  least-privilege role and authorization model across tenants, scenarios, dashboards, and integrated products.
- [RHIS scenario dashboard reference architecture](rhis-scenario-dashboard.md) - Proposed
  role-scoped dashboard, configuration, observability, and simulated-demo design for RHIS,
  AAP, AO, Satellite, Git, and Grafana.
- [OpenShift delivery proof of concept](openshift-delivery.md) - Opt-in GitOps and
  Pipelines operators without creating customer workloads.
- [OpenShift security proof of concept](openshift-security.md) - Opt-in RHACS
  Operator prerequisite without creating Central or cluster monitoring.
- [OpenShift Quay proof of concept](openshift-quay.md) - Opt-in registry
  Operator prerequisite without creating a registry instance.
- [OpenShift ACM proof of concept](openshift-acm.md) - Opt-in cluster-management
  Operator prerequisite without creating a management hub.
- [Complete installer command](guides/older-command.md) - Install and use the full local-lab command.
- [Pause and resume the full lab](guides/older-command.md#pause-for-travel-without-deleting-data) -
  Shut down Fleet, CRC, and Satellite without deleting data.
- [Assistant skills](guides/assistant-skills.md) - Task-focused validation, recovery, and publication workflows.
- [Owner direct sync](owner-direct-sync.md) - Opt-in owner-only local commit synchronization to a
  configured Git remote without pull requests.
- [Local AI integrations](guides/ai-integrations.md) - MCP, Ollama, and supported product integration paths.
- [Red Hat Offline Knowledge Portal intake](rhokp.md) - Prepare reviewed offline content using a
  non-secret decision record and an existing Vault-backed authentication profile.
- [ServiceNow-approved AI remediation demo](guides/servicenow-ai-remediation-demo.md) - A bounded Fleet
  HTTP-service proof of concept with EDA, AO, Gitea, and ServiceNow approval.
- [Operations steward](operations-steward.md) - Local, redacted, read-only issue tracking and safe future-agent boundaries.
- [Project notifications and local mail](weekly-reports.md) - Local-only inbox for captured reports and
  project notices, without an SMTP relay.
- [Collection authentication](collection-authentication.md) - Keep the separate
  Automation Hub token in the encrypted Vault and diagnose Pulp sync failures.
- [Collection supply-chain emergency posture](collection-supply-chain.md) - Verify the
  reviewed local baseline and resume collection intake only through approved provenance review.
- [Credential Vault](credential-vault.md) - Managed secret locations, ownership,
  and safe configuration paths.
- [Private support bundles](support-bundles.md) - Offline-scanned, redacted
  diagnostic evidence with no automatic upload.
- [Cloud and VMware planning profiles](cloud-provider-profiles.md) - Local-only
  readiness profiles for AWS, Azure, GCP, and vSphere; no provider actions.
- [Environment blueprints](environment-blueprints.md) - Reviewable local platform
  plans that compose create profiles, optional add-ons, ownership, and safeguards.
- [Platform Patch Labs](platform-patch-labs.md) - Opt-in, reference-only plans
  for RHEL Leapp, Windows, Oracle Linux, Ubuntu, and SUSE patch demonstrations.
- [RHEL Leapp major-version upgrades](rhel-leapp-upgrades.md) - Approval-gated
  AAP and Automation Orchestrator pattern for supported consecutive RHEL upgrades.
- [Post-quantum cryptography readiness proof of concept](pqc-readiness.md) -
  Read-only discovery, monitoring, and approval-review pattern for AAP,
  Satellite inventories, Automation Orchestrator, and advisory-only
  Lightspeed.
- [Windows operations and recovery labs](windows-recovery-labs.md) - Clean-room,
  approval-gated Windows automation assets and a provider-neutral WinPE recovery
  planning boundary.
- [Demo system map](demo-systems.md) - Synopses and connection diagrams for the
  learning scenarios.
- [Lightwell CI/CD simulation](../addons/lightwell/README.md) -
  Prepared-service integration, human approvals, and dashboard links.
- [Enterprise solution-delivery reference model](enterprise-solution-delivery.md) -
  Non-production reference architecture for discussing Red Hat solution bundles.
- [Community of Practice scenarios](community-practice-scenarios.md) -
  Consulting, education, partner-service prototype, and outreach patterns for
  disposable learning labs only.
- [Local Gitea VM](../addons/gitea/README.md) -
  Fedora 45 outside CRC, host-backed NFS, trusted Git access and dashboard controls.
- [Local Grafana observability](grafana.md) - Retained Fedora 45 Grafana OSS VM,
  dashboard inventory visualization, and explicit telemetry-source boundary.
- [Fleet reporting reference architecture](fleet-reporting-architecture.md) - Phased,
  opt-in Fleet Reporting Node, platform labels, self-hosted portal, advisory triage, and observability boundaries.
- [Complete local learning and observability lab](guides/complete-local-learning-lab.md) - Ordered
  local Lightwell, Grafana, PQC, and ServiceNow demonstration preparation with Dashboard destinations.
- [Satellite lab](../satellite-lab/README.md) -
  Local Satellite lifecycle, image-based general VM provisioning, and Virt-Manager visibility.

## Concepts

- [What aap-demo is](concepts/what-aap-demo-is.md) - A local demo tool, and what the 2.0.0 release candidate is.
- [Two ways to run it](concepts/two-ways-to-run.md) - The new command and the older one, and why both still matter.

## Reference

- [Commands](reference/commands.md) - What each command does.
- [Settings](reference/settings.md) - Memory, disk, channels, and file locations.
- [Proposed operation and state contract](operation-state-contract.md) - Draft CLI/dashboard authority,
  state, locking, cancellation, retry, retention, and recovery semantics for owner review.
- [Operation-contract coverage](operation-contract-coverage.md) - Current surveys, prompts,
  playbooks, and adapter boundaries plus the shared contract work still required.
- [Incremental Bash-to-Python migration](python-port-migration.md) - Compatibility-first
  migration phases, command-contract criteria, and contribution checks.
- [Glossary](glossary.md) - Plain-language product, service, and lab-component
  terminology.
- [Security policy and local trust controls](SECURITY.md) - Report issues and pin
  first-use SSH trust when the default local-lab model is not appropriate.
- [Remaining roadmap](ROADMAP.md) - Deferred work, unblock conditions, and required evidence.
- [Roadmap execution log](roadmap-execution-log.md) - Redacted outcomes, tests, failures, and blocks
  from bounded roadmap-execution sessions.

## Examples

- [First cluster](examples/first-cluster.md) - From an empty machine to a page you can open.
- [AAP 2.6](examples/aap-2-6.md) - One deploy that asks for the 2.6 channel.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-31T15:25:28Z` — Requested by: user — Change: make dashboard role
  controls discoverable and effective — Synopsis: Indexed the complete
  installer guide under its current public-command role.
- `2026-12-29T00:00:00Z` — Requested by: user — Change: apply Ansible Galaxy incident recommendations — Synopsis: Indexed the fail-closed collection intake and provenance-recovery guide.
- `2026-12-25T19:26:55Z` — Requested by: user — Change: enable owner direct local/remote synchronization — Synopsis: Indexed the owner-only direct-sync guide and its retained contributor workflow boundary.
- `2026-12-14T00:00:00-07:00` — Requested by: user — Change: make Fleet
  Reporting a guarded add-on asset pack — Synopsis: Added lifecycle contract,
  CLI and dashboard catalog entry, local-only validation, and regression tests.
- `2026-12-14T00:00:00-07:00` — Requested by: user — Change: add the Fleet
  Reporting Node Phase 1 reference architecture — Synopsis: Indexed the
  phased reporting foundation, normalized platform-label role, and explicit
  observability boundaries.
- `2026-12-14T00:00:00-07:00` — Requested by: user — Change: implement Fleet
  Reporting Phase 2 — Synopsis: Indexed the local portal, report export path,
  Grafana definitions, and opt-in collection boundary.
- `2026-12-14T00:00:00-07:00` — Requested by: user — Change: implement Fleet
  Reporting Phase 3 — Synopsis: Indexed advisory triage, EDA event intake,
  no-change remediation planning, and the synthetic demonstration boundary.
- `2026-12-04T16:01:07Z` — Requested by: user — Change: route all project notifications and email to the Local Capture Mailbox with a unified name — Synopsis: Updated the guide index label and description for the unified local inbox.
- `2026-12-07T22:21:04Z` — Requested by: user — Change: add a Red Hat PQC proof of concept
  operated through Ansible, AO, Satellite, and Lightspeed — Synopsis: Added the PQC readiness
  guide to the documentation index.
- `2026-12-07T22:46:35Z` — Requested by: user — Change: add a retained Grafana node and dashboard
  observability view — Synopsis: Added the Grafana lifecycle and observability guide to the documentation index.
- `2026-12-08T15:31:57Z` — Requested by: user — Change: add Dashboard guidance for Grafana, PQC,
  Gitea, Lightwell, and ServiceNow and provide one install command — Synopsis: Indexed the complete
  local learning and observability lab guide.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Wrapped the index entry and preserved the complete audit trail without weakening content linting.
- `2026-12-10T14:20:15Z` — Requested by: user — Change: create a use case with documentation diagrams similar to the Lightwell setup for centralized enterprise software delivery — Synopsis: Indexed the enterprise solution-delivery reference guide.
- `2026-12-10T14:44:11Z` — Requested by: user — Change: document Community of Practice consulting, education, partner-service, and outreach scenarios — Synopsis: Indexed the non-production scenario guide and clarified the reference-only enterprise model.
- `2026-12-15T18:29:37Z` — Requested by: user — Change: design six scenario profiles and begin Phase 1 — Synopsis: Indexed the non-live scenario platform architecture and profile guide.
- `2026-12-17T17:15:45Z` — Requested by: user — Change: design a multi-scenario RHIS, AAP, and AO automation platform with architecture, dashboard matrix, configuration schema, and mock mode — Synopsis: Indexed the non-production RHIS scenario dashboard reference architecture.
- `2026-12-17T17:41:11Z` — Requested by: user — Change: create a skill and agent to cycle roadmap items with testing and failure logging — Synopsis: Indexed the redacted roadmap execution log.
- `2026-12-17T18:41:30Z` — Requested by: user — Change: proceed with the authorized roadmap item — Synopsis: Indexed the proposed operation and state contract for owner review.
- `2026-12-22T17:00:00Z` — Requested by: user — Change: add a TENANCY role, AAP survey, AO review workflow,
  and AAS placement — Synopsis: Indexed the safe tenancy-intake guide and its non-provisioning boundary.
- `2026-12-22T17:37:42Z` — Requested by: user — Change: audit deployment and feature-operation decision
  surfaces — Synopsis: Indexed the coverage inventory, its safe review path, and the remaining shared
  operation-contract work.
- `2026-12-23T17:32:00Z` — Requested by: user — Change: start the full-project refactor — Synopsis:
  Indexed the compatibility-first Bash-to-Python migration reference.
- `2026-12-23T17:48:25Z` — Requested by: user — Change: proceed with all RBAC recommendations — Synopsis:
  Indexed the cross-product identity, RBAC, and authorization planning guide.
- `2026-12-23T19:18:24Z` — Requested by: user — Change: enable Vault-backed RHOKP credential use —
  Synopsis: Indexed the safe RHOKP content-intake guide and its no-download planning boundary.
- `2026-12-30T20:00:00Z` — Requested by: user — Change: add scenario guides —
  Synopsis: Indexed task-oriented Demo, PoC, Consulting, AAS, RHIS, and Education guides.
