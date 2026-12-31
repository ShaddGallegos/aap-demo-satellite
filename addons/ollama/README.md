# Ollama Addon

Deploys [Ollama](https://ollama.com/) to a dedicated `aap-demo-ollama` namespace,
automatically uses an NVIDIA GPU exposed to Kubernetes when available, pre-pulls the
`qwen2.5:3b` model, and wires it into Automation Orchestrator as an `llm_provider`
integration with `qwen2.5:3b` set as the default model.

## Usage

```bash
aap-demo enable ollama     # Deploy Ollama + pull qwen2.5:3b + wire into AO
aap-demo disable ollama    # Remove Ollama (AO integration becomes invalid)
```

The addon automatically:

1. Deploys the `ollama/ollama` container with a 10Gi PVC for model storage
2. Pulls `qwen2.5:3b` (~2GB) from the Ollama registry at deploy time
3. Runs one harmless local warm-up response and retains the model in memory for
   up to 30 minutes, so the first dashboard advisory request does not pay the
   full cold-load delay
4. Wires Ollama into Automation Orchestrator as an `llm_provider` integration
   (named `aap-demo Ollama`) using the OpenAI-compatible `/v1` endpoint
5. Sets `qwen2.5:3b` as the default model on the AO integration

`aap-demo enable ao` prompts before installing this addon. Choose the external
Choose an external provider or **None** when the local Ollama download and
runtime are not appropriate for the host. Selecting either option does not
remove an Ollama addon that is already installed.

## Model selection

`qwen2.5:3b` is the default because it correctly generates OpenAI-format tool calls
and completes responses within AO's per-attempt timeout on CPU-only hardware.

| Model | Tool calls | CPU speed | Notes |
|-------|-----------|-----------|-------|
| `qwen2.5:3b` | ✓ correct JSON | fast (~10s) | **Default** |
| `qwen3.5:4b` | ✓ correct JSON | slow (~30s) | Hits AO timeout (thinking mode) |
| `phi4-mini` | ✗ broken format | fast | Outputs `<\|tool_call\|>` as text |

## Endpoints

| Access | URL |
|--------|-----|
| Route | `https://ollama.apps.<cluster-domain>` |
| OpenAI-compatible | `https://ollama.apps.<cluster-domain>/v1` |
| In-cluster | `http://ollama.aap-demo-ollama.svc.cluster.local:11434` |

## Test inference

```bash
curl -sk https://ollama.apps.127.0.0.1.nip.io/api/generate \
  -d '{"model":"qwen2.5:3b","prompt":"Hello","stream":false}'
```

## Pull additional models

```bash
OLLAMA_MODEL=mistral:7b aap-demo enable ollama
```

Re-running `aap-demo enable ollama` with a different `OLLAMA_MODEL` is safe — it is idempotent.
The new model will be set as the AO default on re-wire.

## GPU selection

The addon checks node allocatable resources for `nvidia.com/gpu`. When at least one GPU
is advertised, the Ollama pod requests one GPU and uses NVIDIA acceleration. Otherwise,
it falls back to CPU without making the pod unschedulable.

```bash
OLLAMA_GPU=auto aap-demo enable ollama    # Default: GPU when advertised, else CPU
OLLAMA_GPU=cpu aap-demo enable ollama     # Force CPU
OLLAMA_GPU=nvidia aap-demo enable ollama  # Require a GPU; fail if unavailable
```

Host hardware alone is insufficient: the Kubernetes node must advertise
`nvidia.com/gpu`, normally through the NVIDIA GPU Operator or device plugin. On a
Linux/libvirt MicroShift installation, a discrete NVIDIA GPU in its own IOMMU group can
be prepared with `aap-demo gpu enable --apply`. This explicitly stops and restarts CRC,
assigns the complete isolated PCI group, installs the NVIDIA guest runtime/device plugin,
and verifies the advertised resource. It is reversible with
`aap-demo gpu disable --apply`.

The GPU must be unused by the host. The command safely stops `nvidia-powerd`, but refuses
to detach a device owned by a graphical desktop or another application; run it from a text
console/SSH session after ending those GPU users.

## Resource usage

- **GPU**: requests one `nvidia.com/gpu` device when the cluster advertises one.
- **CPU**: requests 200m, limit 4 cores (used for inference when no GPU is available).
  The small request keeps an idle Ollama pod schedulable next to AAP on a single-node
  CRC VM. The limit still lets inference burst.
- **Memory**: requests 2Gi, limit 8Gi
- **Storage**: 10Gi RWO PVC on `topolvm-provisioner`. Set
  `OLLAMA_STORAGE_SIZE` to a whole GiB or TiB value (for example `20Gi` or
  `1Ti`) before enabling the add-on. A rerun retains a bound `ollama-data` PVC
  rather than attempting to shrink or replace it; expand existing storage with
  your reviewed Kubernetes storage procedure.

## Status

```bash
kubectl get deployment,pvc -n aap-demo-ollama
kubectl logs -n aap-demo-ollama -l app=ollama --tail=20
```

## Troubleshooting

### AO agent: `Failed to connect to LLM provider`

Ollama is allow-listed for AO SSRF, but MicroShift's DNS operator regularly wipes the CoreDNS
route rewrite. AAP and MCP stay reachable because those hostnames are pinned in AO pod
`hostAliases`; the Ollama route must be in that list too.

```bash
aap-demo diagnose   # restores CoreDNS rewrite when missing
aap-demo wire       # refreshes AO hostAliases + Ollama integration
```

Confirm the worker can reach the OpenAI-compatible endpoint:

```bash
WORKER=$(kubectl get pod -n automation-orchestrator \
  -l app.kubernetes.io/name=automation-orchestrator-worker \
  -o jsonpath='{.items[0].metadata.name}')
kubectl exec -n automation-orchestrator "$WORKER" -- cat /etc/hosts
kubectl exec -n automation-orchestrator "$WORKER" -- \
  curl -sk https://ollama.apps.127.0.0.1.nip.io/v1/models
```

`/etc/hosts` should map `ollama.apps.127.0.0.1.nip.io` to the ingress router ClusterIP, and
`/v1/models` should list `qwen2.5:3b`.

## Edit history

- `2026-12-28T00:30:00Z` — Requested by: user — Change: repair local dashboard AI triage —
  Synopsis: Added the documented model warm-up and bounded local residency behavior.
