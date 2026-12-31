---
type: Guide
title: Proof of concept scenario
description: Plan a bounded, disposable evaluation against agreed acceptance criteria.
---

# Proof of concept

## Synopsis and purpose

Use **PoC** to measure agreed acceptance criteria in a disposable lab. It is not a
consulting assessment and has no customer connectivity by default.

## Plan and install

```bash
aap-demo scenario describe --scenario poc
aap-demo scenario plan --scenario poc --product aap,satellite --openshift sno
aap-demo scenario configure
aap-demo create --ansible --sno
```

Review the plan before recording it. The profile does not create a target or install
customer systems; `create` provisions only the selected local lab profile.

## Operate and report

Track each acceptance criterion, expected result, observed result, capacity estimate,
time box, and redacted evidence. The planned acceptance report distinguishes planned,
configured, verified, and accepted evidence.

## Boundaries

Name customer systems only after their owner, data classification, network path, and
retention policy are approved. Keep credentials in the encrypted Vault, not reports.
