---
type: Guide
title: Education lab scenario
description: Plan a guided learning environment with separate learner identities and reset evidence.
---

# Education lab

## Synopsis and purpose

Use **Education** for guided hands-on learning. It separates learner progress and
identities from production-like operations.

## Plan and install

```bash
aap-demo scenario describe --scenario education
aap-demo scenario configure
aap-demo scenario plan --scenario education
aap-demo create --ansible --sno
```

The profile records a non-live plan. A production course, identity source, grading, and
reset policy need Education-owner approval before a live learner environment is created.

## Operate and report

Maintain course, lab, cohort, instructor-control, learner-progress, reset, and
completion evidence. Reports must separate synthetic learning evidence from customer
or production data.

## Boundaries

Use isolated learner identities and an approved reset scope. Do not retain learner or
customer data beyond the approved education retention period.
