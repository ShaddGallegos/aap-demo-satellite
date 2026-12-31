---
type: Guide
title: Product demonstration scenario
description: Prepare a repeatable, synthetic-data product story without customer connectivity.
---

# Product demonstration

## Synopsis and purpose

Use **Demo** to tell a repeatable product-value story in an isolated local lab.
It uses deterministic synthetic data and is not an evaluation, delivery plan, or customer deployment.

## Plan and install

```bash
aap-demo scenario describe --scenario demo
aap-demo scenario configure
aap-demo scenario plan --scenario demo
aap-demo create --ansible --sno
```

The scenario commands record a non-live plan only. `create` installs the local lab;
review its prompts before continuing.

## Operate and report

Use the dashboard's Demo workspace for the presenter checklist, selected story, and
synthetic-data reset status. Retain only redacted local evidence. A future report
will summarize the story, selected use cases, product versions, and reset evidence.

## Boundaries

Do not add customer contacts, customer data, credentials, or remote targets to this scenario.
Use the encrypted Vault for credentials needed by the local installer.
