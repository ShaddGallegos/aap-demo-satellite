# Automation Orchestrator demos

These workflow exports are downloaded at enable time from
[ansible-tmm/aap-orchestrator-demos](https://github.com/ansible-tmm/aap-orchestrator-demos),
commit `abcc1a1482a` (resolves to the immutable upstream commit).

`aap-demo enable ao` downloads and synchronizes every JSON file from the selected
repository's `<demo>/ao/` directories after the AO,
AAP, and MCP integrations are ready. Synchronization is idempotent and updates an
existing workflow by name. At import time, AAP job-template nodes receive the
auto-wired AAP credential and `aap-demo AAP` integration, old `config` exports are
upgraded to `parameters`, and
agent nodes with empty tool selections use all tools from the auto-wired MCP
integration. When an LLM provider is configured, every agentic node is bound
to that provider's integration, credential, and discovered model ID (external mode defaults to `gpt-6-luna`; local
Ollama mode uses its configured Ollama model). Legacy webhook triggers are
authorized with the local AO service account required by current AO releases.
Running `aap-demo wire` reapplies the same binding to existing demo workflows.

The upstream demos that call ServiceNow, Lightspeed, or an LLM still require those
external integrations and credentials to be configured in AO. Environment-specific
LLM credential IDs are omitted unless `AO_AGENT_CREDENTIAL_ID` is set; this avoids
importing stale IDs from another AO instance. The AAP and MCP configuration used by
the demos is created automatically from the local `aap-demo` deployment; no token is
stored in this directory.

The normal synchronization path includes the `Sync AO Workflows from TMM` job template
in the `AAP Demo Control Plane` project and a direct idempotent importer. The importer
is authoritative for `AO_DEMOS_REPOSITORY` and `AO_DEMOS_REF`, so it supports a reviewed
fork without depending on a bundled workflow snapshot.
