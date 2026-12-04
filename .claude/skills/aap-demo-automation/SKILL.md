---
name: aap-demo-automation
description: Make aap-demo profiles and add-ons complete unattended execution after a single preflight stage. Use when adding or changing prompts, automation defaults, recovery, deferred work, or nested workflow commands.
---

# AAP Demo Automation

Use this skill when a user expects an aap-demo profile to complete without
hidden prompts or manual follow-up after its initial preflight. It does not
authorize external changes, bypass approvals, or treat a failed required
operation as successful.

## Build the preflight boundary

- Identify everything the selected profile needs before it enables `QUIET=true`:
  credentials, configuration, capacity, external-action notices, and feature
  consent.
- Collect interactive inputs at that boundary. A noninteractive invocation
  must either have its documented configuration or stop early with an
  actionable, non-secret explanation.
- For several guarded, preview, or experimental profile actions, present all
  outstanding contract notices together and ask once. On affirmative response,
  add only the reviewed feature IDs to `AAP_DEMO_FEATURE_CONSENT` before child
  commands run. Persist only the exact scopes, and only after that interactive
  response, using `aap_demo.safety.feature_consents` in the encrypted Vault.
- Treat a caller-provided `AAP_DEMO_FEATURE_CONSENT` as a temporary override:
  it must not be written back to the Vault. Reject global values such as `all`,
  `true`, and wildcards.

## Keep the workflow automatic and honest

- Give safe configuration recovery a bounded default. Recheck readiness after
  a recovery action; never claim recovery succeeded merely because it started.
- When an optional workload cannot safely run, record it as **deferred** with
  the reason, continue only independent phases, and send a safe local project
  notification for the dashboard. Required failures still stop the workflow.
- Pass safe state through environment variables or documented local state only.
  Keep secrets in the encrypted Vault; do not expose them in prompts, command
  arguments, logs, journals, reports, tests, or dashboard responses.
- Nested commands inherit only the exact configuration and consent scopes they
  need. Do not prompt again after the preflight boundary.

## Verify the whole path

- Test a new interactive profile: one consolidated consent prompt occurs before
  `QUIET=true`, and its approved scopes reach nested commands.
- Test a retained consent and a supplied environment consent separately; the
  latter must not be persisted.
- Test unavailable capacity or prerequisites: automatic recovery is bounded,
  optional work is deferred visibly, and required work fails clearly.
- Run the focused workflow and safety-gate tests, then `git diff --check`.

## Edit history

- `2026-12-04T19:25:24Z` — Requested by: user — Change: add a skill to ensure automated installations — Synopsis: Created the project automation skill for consolidated preflight, scoped consent, bounded recovery, and observable deferrals.
