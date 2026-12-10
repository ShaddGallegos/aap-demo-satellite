---
type: Guide
title: Community of Practice scenarios
description: Non-production consulting, education, partner-service, and outreach patterns for learning with Red Hat OpenDemo.
tags: [community-of-practice, learning, proof-of-concept, scenarios]
status: draft
stale_after: 2027-06-10
---

# Community of Practice scenarios

Red Hat OpenDemo is an idea, prototype, and proof of concept for learning and
collaboration. It is **not a production deployment tool**. It must never be
used to install, configure, schedule, or operate a production customer
environment. The scenarios below are teaching and demonstration patterns for
disposable, approved lab environments only.

The dashboard, blueprints, AAP records, logs, and local notification system
provide a repeatable learning experience. They do not provide a customer
service, tenant isolation, a commercial license, a support agreement, or
authority to access a remote environment.

## Shared Community of Practice model

```mermaid
flowchart LR
  participant[Participant, consultant, partner, or instructor] --> guide[Red Hat OpenDemo\nCommunity of Practice Console]
  guide --> lab[Owned disposable learning lab]
  guide --> content[Reviewed examples\nGitea, AAP, Hub, Satellite, Grafana]
  content --> lab
  lab --> evidence[Redacted learning evidence\nDashboard and Local Capture Mailbox]
  evidence --> retrospective[Discuss, improve, or reset the lab]
  production[Production customer environment] -. explicitly out of scope .- guide
```

## 1. Consulting: demonstrate a known solution in a customer lab

A consultant brings a preconfigured, tested **demonstration bundle** to an
onsite or remote session. The session uses a consultant-owned laptop or an
explicitly approved customer sandbox. The consultant reviews the bundle,
demonstrates the expected workflow, and leaves redacted learning evidence.

```mermaid
flowchart LR
  consultant[Consultant] --> laptop[Prepared OpenDemo laptop]
  laptop --> check[Read-only lab readiness check]
  check --> sandbox[Customer-approved disposable sandbox]
  sandbox --> demo[Reviewed AAP / Satellite / Grafana demonstration]
  demo --> evidence[Redacted results and learning notes]
  evidence --> handoff[Customer discussion and next learning step]
```

Use this pattern to show a RHEL lifecycle, AAP job template, PQC discovery,
or Lightwell-style approval simulation. Do not connect the tool to a
customer's production identity provider, production hosts, production cloud,
or production Satellite. A consultant can explain a future production design,
but customer engineering and supported delivery processes must implement it
separately.

## 2. Education and enablement: a shared learning cohort

Each student or team installs their own lab and follows the same workbook.
They can compare diagrams, source code, job results, and redacted evidence
without sharing credentials or a single privileged environment.

```mermaid
flowchart TD
  instructor[Instructor or enablement lead] --> curriculum[Scenario guide and workbook]
  curriculum --> studentA[Student team A\nowned lab]
  curriculum --> studentB[Student team B\nowned lab]
  curriculum --> studentC[Student team C\nowned lab]
  studentA --> review[Peer review and learning discussion]
  studentB --> review
  studentC --> review
  review --> reset[Reset or rebuild disposable labs]
```

Recommended practice:

- Use separate local labs, named student inventories, and test-only targets.
- Share source through an instructor-controlled repository only when the
  institution approves it; keep tokens, private keys, and Vault files private.
- Use Dashboard workbooks to distinguish a configured component from a tested
  integration.
- Reset the lab between exercises and never treat a class environment as a
  shared production service.

## 3. Partner "as-a-service": a demonstration control-plane model

Partners can use this project to prototype how an **on-demand or scheduled
learning-lab service** might work. It is not an implementation of a managed
service, a remote installer, multi-tenant orchestration, billing, tenancy, or
production scheduling.

```mermaid
flowchart LR
  request[Partner learning request] --> plan[Reviewed lab blueprint]
  plan --> window[Time-boxed demo window]
  window --> lab[Partner-owned disposable lab]
  lab --> workbook[Guided exercise and observation]
  workbook --> expiry[End window: stop, reset, or remove lab]
  remote[Customer production estate] -. no automated connection .- lab
```

For a prototype, a partner may manually schedule an instructor-led session,
create a separate disposable lab, and use local notifications to track the
exercise. Any real remote service needs its own customer contract, tenancy and
data-isolation design, authenticated authorization model, audit retention,
support model, entitlement review, and security assessment. Those capabilities
are intentionally outside this project.

## 4. Outreach and marketing: hands-on career exploration

For IT students, developers, high-school learners, and college programs, use
the tool as a guided way to explore Red Hat concepts and practice safe
automation patterns before entering the workforce. It can support discussion
of roles, certification paths, source control, inventories, observability,
and approval-aware automation.

```mermaid
flowchart LR
  learner[Student or developer] --> intro[Guided OpenDemo workbook]
  intro --> practice[Disposable hands-on lab]
  practice --> portfolio[Redacted notes, diagrams, and reviewed code]
  portfolio --> pathway[Discuss current Red Hat training and certification pathways]
  pathway --> mentor[Instructor, mentor, or community follow-up]
```

This project cannot grant a Red Hat subscription, exam voucher, product
license, entitlement, certification, or employment credential. Instructors
and partners must use the current authorized Red Hat education, developer,
training, and subscription channels for any licensing or certification offer.
Do not promise access, benefits, or eligibility that those programs have not
confirmed.

## Scenario comparison

| Scenario | Intended setting | Permitted outcome | Explicit boundary |
| --- | --- | --- | --- |
| Consulting | Consultant laptop or customer-approved sandbox | Demonstration, architecture review, and redacted learning evidence | No production access or deployment |
| Education and enablement | Separate student or team labs | Collaborative exercises and repeatable workbooks | No shared credentials or privileged central lab |
| Partner service prototype | Partner-owned disposable lab | Model a time-boxed learning session | No remote installer, tenancy, billing, or production scheduling |
| Outreach and marketing | Student-owned or institution-approved lab | Career exploration and safe hands-on practice | No license, entitlement, voucher, or certification grant |

## Use the dashboard

Open **How To → Community of Practice scenarios** to choose the appropriate
pattern. The workbook is informational and always directs changing activity to
an owned disposable lab. It does not expose a remote-deploy or schedule button.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-10T14:44:11Z` — Requested by: user — Change: document consulting, education, partner-service, and marketing scenarios and clarify the non-production Community of Practice boundary — Synopsis: Added four scenario patterns, diagrams, comparison table, and explicit no-production guardrails.
