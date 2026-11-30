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
| Cloud or VMware profile | Non-secret deployment plan. | A mode-0600 JSON planning file with ownership, network, identity-reference, and node-plan information. | Supports read-only provider preflight only; it does not create provider resources. |

See the [demo system map](demo-systems.md) for how these pieces are connected in
each learning scenario.
