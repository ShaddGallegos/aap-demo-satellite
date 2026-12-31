---
type: Guide
title: Red Hat Infrastructure Standard scenario
description: Plan a catalog-driven RHIS request with provenance, lease, rollback, and acceptance boundaries.
---

# RHIS — Red Hat Infrastructure Standard

## Synopsis and purpose

Use **RHIS** to plan a catalog-driven Red Hat Infrastructure Standard request. It is
not permission to run an arbitrary installer or contact a remote target.

## Plan and install

```bash
aap-demo scenario describe --scenario rhis
aap-demo scenario plan --scenario rhis
aap-demo scenario configure
aap-demo create --rhis
```

`create --rhis` prepares the local RHIS foundation after prerequisite collection.
Actual catalog execution needs an approved immutable source, target, lease, rollback,
and credential-reference boundary.

## Operate and report

The planned RHIS engagement record includes catalog release and provenance, selected
components, environment/topology diagrams, node and network plan, repositories,
roles/playbooks, configuration decisions, integrations, acceptance use cases, resource
evidence, lease, rollback, and controlled disconnect/handoff steps.

## Boundaries

Report only redacted references. Never export Vault values, pull secrets, SSH keys, or
unapproved customer-system evidence.
