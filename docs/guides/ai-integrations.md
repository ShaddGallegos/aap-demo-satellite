---
type: Guide
title: Local MCP and LLM integrations
description: Configure local AI assistants and distinguish native tools from indirect product access.
---

# Local MCP and LLM integrations

These features use the [older Bash command](older-command.md). They are for a
local demo, not an unattended production agent. Wait for any active create,
upgrade, or wiring operation to finish before changing integrations.

## What connects to what

| Product | Integration path | Boundary |
|---------|------------------|----------|
| Automation Orchestrator | AAP MCP tools and local Ollama | Existing AO integrations; verify the selected model and a real response. |
| Private Automation Hub | Collection metadata and execution-environment repository tools in AAP MCP | Hub is a content service, not an LLM host. AAP permissions still apply. |
| Satellite | AAP inventories, synchronized Satellite hosts, and Satellite job templates exposed through AAP/AO | Indirect access; does not provide every Satellite API. |
| Ansible Lightspeed and automation intelligent assistant | Local OpenAI-compatible Ollama endpoint, approved LLM service, and optional MCP integration | The assistant/MCP integration remains separately qualified; code-generation configuration is separate. |
| Self-Service Portal | RHDH Developer Lightspeed sidecar with Ollama; execution-environment builder MCP support | Separate from Ansible Lightspeed; chat tool execution needs separate verification. |

Satellite also has a native MCP server, introduced as Technology Preview in
Satellite 6.18. It requires its own compatible container, Satellite trust, and
per-client Foreman credentials. The installed AO MCP configuration does not expose
the two Foreman authentication headers. This workflow does not add a credential
translation proxy or claim native Satellite MCP is connected. Keep using the
existing AAP-mediated path unless deploying a separately supported client.

## Improvement direction

The project can improve its AI integrations without turning a diagnostic helper
into an ungoverned automation agent. The next work is recorded in
`RM-AI-02` through `RM-AI-05` in the [roadmap](../ROADMAP.md):

1. Show one dashboard catalog for each AI/MCP integration: installed version,
   maturity, configured versus verified state, model/provider, tool count and
   class, authorization scope, evidence age, and a safe next check. Never show
   tokens, prompts containing customer data, or a claim that a discovered tool
   is safe to run.
2. Add a policy-enforced MCP gateway. It must expose a small per-session,
   tenant-scoped allow-list, start with read-only discovery, require a separate
   native approval for a changing tool, and revoke access immediately on expiry
   or disablement. The dashboard is a status surface, not the policy engine.
3. Ground diagnostic answers in approved offline RHOKP content and redacted
   current evidence. Answers should cite their source, state uncertainty, and
   offer one safe next step; retrieval, prompt-injection, hallucination, and
   secret-redaction fixtures must be evaluated before a model change.
4. Let AO use AI only to propose bounded plans inside a governed workflow.
   Human approval, a reviewed adapter, rollback, and auditable correlation stay
   outside the model. A model must never inherit an administrator credential or
   standing permission to run a tool.

As of the current AAP documentation, the standalone AAP MCP server is generally
available and supported for AAP 2.6 and later, while the automation intelligent
assistant's MCP integration and Satellite's MCP server have separate Technology
Preview boundaries. Treat those as different integration paths with different
support, data, and authorization decisions; do not infer that one validates the
other.

The repository now includes a local-only AI/MCP status fixture schema in
[`aap_demo.ai_integration_status`](../../src/aap_demo/ai_integration_status.py).
It validates safe metadata such as state, maturity, provider label, tool class,
tool count, authorization scope, evidence state, and next safe check. It
rejects credentials and endpoint values and requires `external_actions: false`.
It is not yet a dashboard catalog, provider configuration, MCP connection, or
runtime qualification result.

## Configure

Use the existing local model rather than sending environment data to an external
LLM:

```bash
aap-demo enable ollama
aap-demo enable mcp-server
aap-demo enable ao
aap-demo wire
aap-demo enable lightspeed
PORTAL_LIGHTSPEED=true aap-demo enable portal
```

Each command changes the local environment. Enabling the Portal can also create
AAP OAuth applications and tokens. It requires additional CPU, memory, and disk.
Check available capacity first. Resource expansion needs available host headroom
and authorization. Do not change storage ownership to force deployment.

See [Lightspeed settings](../../addons/lightspeed/README.md) and
[Portal settings](../../addons/portal/README.md). Keep real credentials in the
existing encrypted credential store. The local Ollama placeholder is not a paid
provider key. Never put real access tokens in examples, committed Helm values,
command-line arguments, or shared diagnostic logs.

## Verify separately

1. Run `aap-demo check-integrations`. It inspects saved validation records and
   selected APIs; it does not execute tools or chat. Use
   `aap-demo check-integrations --json` for a machine-readable, secret-free
   evidence report with passed, failed, disabled, and not-tested checks.
2. Initialize an authenticated MCP session and list its actual tools. Check the
   read-only Hub collection and repository tools against the installed schema.
3. Execute an explicitly read-only tool and verify its upstream result, not only
   HTTP success. Do not test by launching an automation job.
4. Generate a harmless response from the configured local model, then test each
   assistant through its own authenticated application endpoint or UI.
5. For Satellite, verify the actual inventory synchronization and Fleet
   registration. An inventory name or a historical job is not current evidence.
6. For Portal, check the Lightspeed sidecar, authenticated MCP discovery, available
   tools, and a real assistant response independently. An execution-environment
   builder picker does not prove a running MCP server.

Report PASS, FAIL, DISABLED, or NOT TESTED for each connection. Keep Technology
Preview and unsupported native paths visible. A ready deployment, discovered tool,
or standalone Ollama response does not establish an end-to-end agent workflow.

The dashboard's **Check integrations (read-only)** button runs that same JSON
check only after the operator selects it. The operation panel summarizes the
evidence counts and retains the redacted JSON details for the current operation.
It does not run automatically during dashboard refreshes and cannot launch a
job or tool.

### Dashboard local-AI diagnostic control

The dashboard's **Notifications** view contains the advisory-only **AI Triage
Chat** panel. Its default **Red Hat OpenDemo local assistant** provider is the
owned local Ollama add-on, not a hosted AI service. When it is disabled, select
**Enable local AI** and confirm the browser prompt. That invokes the same local
add-on lifecycle as `aap-demo enable ollama`; it can obtain local model
artifacts, so make sure the host has the required capacity. It never supplies
an API key, switches to a hosted service, sends status automatically, runs an
automation job, or changes a managed target.

After the local assistant reports configured, paste only redacted local
evidence, select the consent checkbox, and submit one advisory request. Use
**Disable local AI** to stop the local assistant through its existing add-on
lifecycle. During enable/reconcile, aap-demo downloads the selected model and
requires one harmless local warm-up response before reporting it ready. The
model remains loaded for up to 30 minutes to avoid a slow first dashboard
request. Dashboard advisory generation allows up to three minutes for a cold or
resource-constrained local model, then gives a retryable, local-only failure.
If a model proposes a network-facing or raw infrastructure command, the
dashboard replaces it with a clearly labelled local `aap-demo diagnose`
fallback instead of displaying the unsafe suggestion.
The alternate custom provider accepts only a
loopback Ollama-compatible endpoint and is intentionally separate from the
project assistant.

### Repeatable tests

The normal [unit runner](../../test/run-unit-tests.sh) includes the isolated
Lightspeed, Portal, and integration-check regressions. These mock cluster commands
and cover credential escaping, ownership, readiness failures, and explicit error
propagation. They must not restart CRC or contact a real cluster.

The [live AI checks](../../test/test-ai-integrations-live.sh) are excluded from that
runner and require explicit opt-in and a kubeconfig for your local demo:

```bash
AAP_DEMO_RUN_LIVE_AI_TESTS=1 \
  KUBECONFIG="$HOME/.aap-demo/kubeconfig.microshift" \
  bash test/test-ai-integrations-live.sh
```

They test rejected missing/invalid MCP credentials, authenticated initialization,
a real read-only Hub repository tool call, and generation from AO's selected local
Ollama model. The test creates its own read-only AAP token, revokes it on exit, and
verifies that the revoked token is rejected. It does not launch jobs, patch hosts,
enable addons, or validate the Lightspeed/Portal chat UIs.

To also test the enabled native Lightspeed assistant, add
`AAP_DEMO_RUN_LIVE_LIGHTSPEED_TESTS=1` to that command. This rejects missing and
invalid authentication, then submits one harmless query through the AAP gateway.
Native chat requires read/write scope, so this check uses the existing
administrator authentication rather than broadening the temporary MCP token.
It explicitly disables tools and verifies the response contains no tool calls or
results. It creates a conversation; it does not launch automation or validate
the chat UI, native MCP tool execution, or Portal.

## Qualification handoff - 2026-11-17

CRC was recovered and verified at 12 CPUs and 49152 MiB. MCP authentication,
read-only Hub repository execution, and AO's selected Ollama model passed live
checks after restart convergence. This does not qualify every assistant.
Native Lightspeed deployments are ready, but repeated authenticated gateway
conversations intermittently return HTTP 502/504 near 60 seconds. Its live test
correctly fails. Portal runtime chat and native assistant MCP execution remain
unverified; do not publish on the basis of readiness or one successful response.

Hosted Red Hat Lightspeed/Insights is a separate integration. Satellite now has
a valid RHSM identity and an imported manifest. Native cloud-connector job
2 succeeded after repairing proxy-to-self SSH authorization; `rhcd` is active
and enabled. Fleet reporting, hosted inventory acceptance, and recommendations
remain unfinished.
See the [Satellite handoff](../../satellite-lab/README.md#hosted-red-hat-lightspeed-and-rhc)
and the [remaining roadmap](../ROADMAP.md#deferred-work).
The [Lightwell simulation](../../addons/lightwell/README.md) reuses the AO model
for tool-free notes and preserves explicit production approval; it does not
claim to repair native Lightspeed chat. Integration is not marked complete.
Resume using the
[non-destructive restart procedure](older-command.md#pause-for-travel-without-deleting-data),
then repeat the relevant live checks before claiming the integrations work.

## Product references

- [AAP AI integration](https://docs.redhat.com/en/documentation/red_hat_ansible_automation_platform/2.7/discover-ai_integration_in_ansible_automation_platform)
- [AAP chatbot configuration](https://docs.redhat.com/en/documentation/red_hat_ansible_automation_platform/2.7/extend-proc_create_chatbot_config_secret)
- [Satellite MCP](https://docs.redhat.com/en/documentation/red_hat_satellite/6.18/html/managing_hosts/connecting-ai-applications-to-the-mcp-server-for-satellite)
- [Developer Lightspeed configuration](https://docs.redhat.com/en/documentation/red_hat_developer_hub/1.10/html/interacting_with_red_hat_developer_lightspeed_for_red_hat_developer_hub/configure-to-initialize-the-ai-assistant_interacting-with-developer-lightspeed-for-rhdh)

## Edit history

- `2026-12-19T16:55:54Z` — Requested by: user — Change: add a dashboard control to enable or
  disable AI diagnostics — Synopsis: Documented the explicit local Ollama lifecycle control,
  advisory evidence-consent flow, and hosted-provider prohibition.
- `2026-12-23T18:02:35Z` — Requested by: user — Change: improve integrations, Lightspeed, LLM, MCP, and AI —
  Synopsis: Added the reviewed qualification, policy, grounded-knowledge, and governed-AO improvement direction.
- `2026-12-28T00:30:00Z` — Requested by: user — Change: repair local dashboard AI triage —
  Synopsis: Documented the enable-time local inference warm-up, bounded residency, and retryable advisory timeout.
