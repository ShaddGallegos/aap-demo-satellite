---
type: Guide
title: Automation as a Service scenario
description: Plan a managed automation service with tenant isolation and operational evidence.
---

# Automation as a Service

## Synopsis and purpose

Use **AAS** to design a tenant-aware managed automation service. It focuses on tenancy,
operations, and service lifecycle rather than a one-off evaluation.

## Plan and install

```bash
aap-demo scenario describe --scenario aas
aap-demo scenario configure
aap-demo scenario plan --scenario aas
aap-demo create --ansible --sno
```

The scenario is planning-only. Tenant creation, identities, service credentials, and
customer connectivity require their separately approved adapters and policies.

## Operate and report

The planned AAS report covers tenant/service identity, tenant administrator, allowed
roles, entitlement, SLO/SLA targets, service health, usage, capacity, changes,
incidents, access-review status, onboarding, and offboarding evidence.

## Boundaries

Browser visibility never grants access. A future service must enforce tenant scope at
the API and native-product boundaries and retain only owner-approved evidence.
