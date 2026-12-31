---
type: Guide
title: Consulting assessment scenario
description: Capture scoped assessment evidence before any customer implementation or connection.
---

# Consulting assessment

## Synopsis and purpose

Use **Consulting** to organize an assessment, architecture decisions, risks, and a
customer handoff package. It records intent; it does not connect to a customer system.

## Plan and install

```bash
aap-demo scenario describe --scenario consulting
aap-demo scenario configure
aap-demo scenario plan --scenario consulting
aap-demo create --ansible --sno
```

The local lab can demonstrate AAP, Satellite, and reporting patterns. Remote access
requires a separately approved target, scoped credential reference, and recovery plan.

## Operate and report

The planned engagement journal records owners and contacts by reference, scope, dates,
products, topology, selected repositories/playbooks, configuration decisions, risks,
integrations, and handoff steps. The acceptance report records use cases, resource use,
expected and observed outcomes, external-system impact, exceptions, and sign-off.

## Boundaries

Do not place contact details, credentials, private URLs, or customer logs in exported
evidence. Use redacted references and the encrypted Vault.
