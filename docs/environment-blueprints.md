---
type: Guide
title: Environment blueprints
description: Reviewable, non-secret plans for a local aap-demo platform environment.
tags: [platform, planning, governance, security]
---

# Environment blueprints

An environment blueprint describes a complete local demo intent in one
reviewable JSON file: the cluster preset, a create profile, optional add-ons,
ownership, approval contact, lifecycle, governance constraints, and references
to Vault keys. It is a plan, not a credential file or an infrastructure
provisioner.

Blueprint commands are intentionally offline. They do not read the Vault,
contact a cluster or provider, create a VM, launch an AAP job, send email, open
a ticket, or make a billable change.

## Start with a profile

### Dashboard builder (recommended)

Open the local dashboard and choose **Platform plans**. The guided builder lets
you select a foundation, choose Single-node OpenShift or MicroShift, click to
add optional capabilities, and drag selected capabilities into a preferred
review order. It asks only for the plan name, description, customer ID,
operator, approval contact, and cost center. Those accountability labels are
saved locally but are redacted from later dashboard reads.

The browser never accepts a password, token, private key, pull secret, cloud
key, or credential-reference value. Credential references are derived from the
selected profile, and the saved JSON is mode `0600` beneath
`~/.aap-demo/environments/`. **Save local platform plan** does not validate
credentials, create a cluster, contact a provider, or launch a lifecycle
operation.

Review the redacted preview and save it, then use the plan commands below when
you want command-line evidence as part of an approval record.

### Select and deploy a saved blueprint

The **Environment blueprints** panel on the dashboard Overview lists saved
plans. Select **Select and deploy** beside one plan only after the named
approval contact has reviewed it. The confirmation names the foundation and
number of optional add-ons before it starts. It then runs these existing local
CLI actions in order:

1. `aap-demo environment verify` for the exact saved file.
2. `aap-demo create` with the blueprint's profile and cluster preset.
3. `aap-demo enable` once for each selected optional add-on, stopping at the
   first failure.

The operation panel streams redacted output and retains the result for local
troubleshooting. The dashboard does not collect credentials or approval data;
the required credentials, pre-approved feature consents, and any vendor
prerequisites must already be available through the encrypted Vault and normal
aap-demo setup. A missing prerequisite is reported safely and leaves remaining
optional add-ons unstarted.

### Command line

```bash
aap-demo environment profiles
aap-demo environment init local-lightwell ~/.aap-demo/environments/local-lightwell.json
```

The generated file is mode `0600`. Fill in only the ownership placeholders:
customer ID, operator, approval contact, and cost center. Do not put a
password, token, private key, pull secret, cloud key, customer record, or live
endpoint credential in it. Credential values stay in the encrypted Vault;
blueprints may name only an `aap_demo.*` or `external:` reference.

Validate and review the safe command sequence:

```bash
aap-demo environment validate ~/.aap-demo/environments/local-lightwell.json
aap-demo environment plan ~/.aap-demo/environments/local-lightwell.json
aap-demo environment verify ~/.aap-demo/environments/local-lightwell.json
```

The `local-lightwell` profile plans the existing Lightwell SNO foundation plus
optional delivery, security, registry, and multicluster operator prerequisites.
Those optional add-ons remain separately reviewed actions; an installed
operator does not claim to create a GitOps workload, RHACS Central, Quay
registry, ACM hub, or managed cluster.

`governed-platform` is a smaller AAP foundation profile for demonstrating
policy, identity, delivery, and observability work without implying that any
external integration is configured.

## Safety boundary

There is deliberately no `environment apply` or `environment destroy` CLI
command. The dashboard deployment control is an explicit local action: it
validates one selected blueprint and invokes the existing explicit commands.
It never turns the file into a provider credential or silently approves a
guarded feature. The equivalent commands remain available for terminal review:

```bash
aap-demo create --lightwell --sno
aap-demo enable openshift-delivery
```

Run those commands only after the named approval contact has reviewed the plan,
the prerequisites for each add-on, capacity, retained data, external effects,
and the teardown path. Cloud and VMware remain read-only planning/preflight
adapters; see [Cloud and VMware planning profiles](cloud-provider-profiles.md).

## What comes next

Cloud and VMware remain read-only planning/preflight adapters. Any future
provider deployment adapter must separately require provider-specific evidence,
an explicit scoped approval artifact, a declared teardown policy, and narrow
Vault-backed identities. It must refuse public management access, plaintext
secrets, unbounded cost, or an unowned resource.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-08T18:10:09Z` — Requested by: user — Change: add a button to select and deploy a blueprint — Synopsis: Documented the explicit dashboard deployment sequence, confirmation, prerequisite boundary, and failure handling.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
