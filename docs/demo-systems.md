---
type: Guide
title: Demo system map
description: Synopses and connection diagrams for aap-demo learning scenarios and their controlled integration boundaries.
tags: [architecture, demos, learning]
---

# Demo system map

This guide maps the learning scenarios that the dashboard can present. It does
not indicate that a component is installed, healthy, subscribed, or authorized
in a particular environment. Use the dashboard's **Demo readiness** and
**Check integrations** controls for current evidence.

In the diagrams, solid arrows show an intended controlled connection. Dotted
arrows identify optional or external dependencies. A human approval node means
the workflow must stop for an operator decision; it is not automated approval.

## Shared learning foundation

**Synopsis:** AAP runs on the local OpenShift environment and can automate only
the inventories and credentials that an operator has explicitly prepared.

```mermaid
flowchart LR
  Learner[Learner browser] --> Dashboard[Local dashboard]
  Dashboard --> AAP[AAP: Controller, Hub, EDA]
  AAP --> PAH[Private Automation Hub]
  AAP -->|approved SSH credential| Fleet[AAP Fleet RHEL nodes]
  CRC[OpenShift Local / CRC] --> AAP
  Vault[Encrypted local Vault] -. secret material stays local .-> AAP
```

The dashboard observes local status and opens native services. It does not
launch a job or read a secret during refresh.

## Ansible Product Demos

**Synopsis:** Product Demos imports repeatable AAP learning content for Linux,
Windows, network, cloud, and OpenShift domains. Each domain is separate and is
launched deliberately from AAP.

```mermaid
flowchart LR
  Learner --> AAP[Controller template]
  AAP --> APD[APD project, inventories, and execution environment]
  APD --> Linux[Linux targets / Fleet]
  APD -. operator-supplied .-> Windows[Windows targets]
  APD -. operator-supplied .-> Network[Network devices]
  APD -. approved account .-> Cloud[Cloud resources]
  APD -. approved API access .-> OCP[OpenShift cluster]
```

Importing content is not a launch. Review every inventory, credential,
execution environment, and survey before running a domain template.

## Lightwell CI/CD simulation

**Synopsis:** This is a bounded, project-owned simulation of a code change,
continuous integration, automation, and explicit promotion approval. It is not
a production Lightwell or backport service.

```mermaid
flowchart LR
  Operator --> Gitea[Owned Gitea repository]
  Gitea --> Runner[Repository-scoped CI runner]
  Runner --> AAP[AAP template]
  AAP --> AppHost[Dedicated Fleet application host]
  AAP --> AO[Automation Orchestrator]
  OpenFlake[OpenFlake change simulation] --> AO
  AO --> Approval{Human approval}
  Approval -->|approved| Promotion[Controlled promotion]
  Approval -->|rejected| Review[Revise or stop]
```

The operator reviews the pull request and approval context. No diagrammed path
authorizes an unreviewed merge or production-like promotion.

## Satellite lifecycle and content demo

**Synopsis:** Satellite can provide content, managed-host lifecycle data, and
an inventory source for AAP after the optional Satellite service is installed,
subscribed, and healthy.

```mermaid
flowchart LR
  CDN[Red Hat CDN / entitled content] -. subscription required .-> Satellite[Red Hat Satellite]
  Satellite --> Content[Content and lifecycle data]
  Satellite --> Hosts[Registered managed hosts]
  AAP[AAP Controller] <-->|credentialed inventory and templates| Satellite
  AAP -->|approved job| Hosts
  Learner --> AAP
  Learner --> Satellite
```

Satellite content synchronization, host check-in, and remote execution are
separate checks. A registered demo record or open console does not prove them.

## Guarded Event-Driven Ansible demo

**Synopsis:** This scenario demonstrates the pattern of matching an approved
event to an explicit automation action. External event infrastructure remains
the operator's responsibility.

```mermaid
flowchart LR
  Source[Operator-supplied event source] -. event .-> EDA[EDA rulebook activation]
  EDA --> Decision[Rulebook match]
  Decision --> AAP[AAP approved job template]
  AAP --> Target[Explicit non-production target]
  AAP --> Audit[Job and event audit trail]
  Operator -->|configures and reviews| Source
```

The guarded import creates no broker, cloud resource, event source, credential,
or rulebook activation. Keep the target scope and action review explicit.

## ServiceNow-approved AI recovery demo

**Synopsis:** An optional, approval-gated proof of concept for a bounded HTTP
service outage. AI can prepare an advisory and a reviewed candidate playbook;
it never makes the approval decision.

```mermaid
flowchart LR
  Service[HTTP service on Fleet host] --> Agent[Operator-provided log/event agent]
  Agent -. evidence .-> EDA[EDA]
  EDA --> AO[Automation Orchestrator]
  AO --> MCP[MCP tools and local model]
  MCP --> Draft[Advisory and candidate remediation]
  Draft --> Gitea[Reviewed Gitea playbook]
  Draft --> SNOW[External ServiceNow ticket]
  SNOW --> Approval{Customer approval}
  Approval -->|approved| AAP[AAP executes approved playbook]
  AAP --> Service
  AAP --> SNOW
  Approval -->|rejected or failed| Draft
```

Preparation does not contact ServiceNow or change a target host. A customer
development instance, private project, signed environments, and reviewed
credentials are required before a live exercise.

## Infrastructure demo

**Synopsis:** The scenario imports an upstream setup template only. The
operator supplies and approves the cloud, broker, network, and managed-host
inputs before any separate template launch.

```mermaid
flowchart LR
  Learner --> AAP[AAP imported Infrastructure template]
  AAP -. explicit launch and scoped credentials .-> Provider[Customer cloud or virtualization provider]
  AAP -. operator-supplied .-> Broker[Broker or event dependency]
  Provider -. approved network .-> Hosts[Managed hosts]
  AAP -->|only after review| Hosts
```

This scenario never launches automatically. Use sandbox accounts, approved
network ranges, ownership tags, budgets, and a documented cleanup plan.

## AI integration and PR validation options

**Synopsis:** Optional local AI integrations make constrained AAP or OpenShift
tools available to compatible clients. They are separate from the demo systems
above and still require authenticated, read-only qualification.

```mermaid
flowchart LR
  Client[Authenticated AI client] --> MCP[AAP MCP server]
  MCP --> AAP[AAP services]
  AO[Automation Orchestrator] --> MCP
  Ollama[Local Ollama model] --> AO
  Ollama --> Lightspeed[Optional Ansible Lightspeed]
  PR[Reviewed pull request] --> AOValidation[Optional AO PR validation]
  AOValidation --> OCPMCP[Local OpenShift MCP server]
  OCPMCP --> OpenShift[OpenShift API]
```

Tool discovery, a successful model response, and end-to-end remediation are
different claims. Keep tool permissions narrow and test each boundary separately.

## Cloud and VMware planning profiles

**Synopsis:** AWS, Azure, GCP, and VMware profiles record non-secret planning
inputs and can perform an explicit, read-only preflight using the operator's
already authenticated CLI. They are not provisioners.

```mermaid
flowchart LR
  Operator[Named operator] --> Profile[Mode 0600 non-secret profile]
  Profile --> Preflight[aap-demo cloud preflight]
  Preflight -. read-only discovery .-> AWS[AWS]
  Preflight -. read-only discovery .-> Azure[Azure]
  Preflight -. read-only discovery .-> GCP[GCP]
  Preflight -. read-only discovery .-> VMware[VMware vCenter]
  Profile --> VaultRef[External identity and Vault references]
```

Provider-specific network and node diagrams are in [Cloud and VMware planning
profiles](cloud-provider-profiles.md). Preflight does not create, modify, start,
or delete provider resources.
