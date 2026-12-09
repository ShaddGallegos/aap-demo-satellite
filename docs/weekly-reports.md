---
type: Guide
title: Project notifications and local mail
description: Review local-only project notifications and captured reports without operating an SMTP relay.
tags: [reports, notifications, operations, security]
---

# Project notifications and local mail

The **Local Capture Mailbox** is the project’s local-only inbox for
project-generated notices and captured email. It does not install a mail
server, create an open relay, or send data to the network.

The optional reporting command turns the sanitized operations-steward state
into a polished HTML report, a plain-text alternative, and a local RFC 5322
`.eml` message in that mailbox.

```bash
aap-demo reports generate
aap-demo reports send
```

`generate` creates the HTML and text files under `~/.aap-demo/reports/` with
private permissions. Open the HTML file in a browser to print it to PDF.
`send` creates the same report and routes an email-ready `.eml` message to the
private Local Capture Mailbox at `~/.aap-demo/reports/outbox/`. This makes the
content reviewable before any future external delivery is considered. If the
dashboard owner declined local capture during first-run setup, `send` refuses
to create a report message until the environment is reconfigured or zero-reset.

The localhost dashboard has a **Notifications** view that lists and opens the
plain-text part of every captured project message. It includes weekly reports
and supported project notifications, such as an offline-token renewal notice.
On its first use, it asks whether to enable report capture. That private local
choice controls report messages only; project notifications still route to the
local inbox. Run `aap-demo reports --reconfigure` to clear only the report
choice and be prompted once again; it preserves captured messages. A full
maintenance `--zero` reset also clears it. The dashboard never displays
rendered email HTML or raw message headers, so captured content cannot execute
in the browser.

## Contents and limits

The report includes current steward findings, enabled add-ons, known optional
capabilities that are not enabled, and clear advisory/CVE limits. It never
claims CVE coverage without an approved advisory source, and it never copies
raw logs, Vault values, credentials, customer IDs, or support attachments.

Generating a report runs the same read-only health checks as
[`aap-demo steward scan`](operations-steward.md). It does not launch jobs,
restart services, patch hosts, invoke an LLM or MCP tool, or contact a vendor.

## External email and scheduling

External delivery requires a customer-approved, authenticated SMTP relay,
named recipients, retention rules, and a review of the sanitized content.
Those details are intentionally not guessed or configured by this initial
feature. Do not run a local SMTP relay for this purpose: an incorrectly
configured relay can expose the host to abuse.

When delivery is added, SMTP credentials must live only in the encrypted
[credential Vault](credential-vault.md), and enabling a weekly schedule must
be a separate explicit action. The schedule must never send a report until a
user approves the recipient list and performs a test delivery.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-04T16:01:07Z` — Requested by: user — Change: route all project notifications and email to the Local Capture Mailbox with a unified name — Synopsis: Renamed the guide and documented the unified local inbox, project notices, and dashboard Notifications view.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
