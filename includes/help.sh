#!/usr/bin/env bash
# =============================================================================
# help.sh — show_help command (CLI usage/help text)
# =============================================================================
#
# Extracted from aap-demo.sh. Uses the grouped-by-task format validated by
# test/test-core-commands.sh; the addon list is printed from AVAILABLE_ADDONS
# so it cannot drift.

# Guard against double-sourcing
if [ -n "${_AAP_DEMO_HELP_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_HELP_LOADED=1

# One-line addon blurbs. Names with no blurb are still printed from
# AVAILABLE_ADDONS, keeping the help catalog aligned with the CLI catalog.
_help_addon_summary() {
  case "$1" in
    fleet)
      printf '%s\n' "Managed nodes for demos (requires AAP)"
      ;;
    gitea)
      printf '%s\n' "Retained local Gitea VM with host-backed NFS repositories"
      ;;
    grafana)
      printf '%s\n' "Retained local Grafana OSS VM; reconciled automatically by every create profile"
      ;;
    mcp-server)
      printf '%s\n' "MCP server for AI assistants (required by ao)"
      ;;
    portal)
      printf '%s\n' "Self-Service Portal (Helm; auto-detects arm64 vs amd64). Requires AAP 2.6+ and registry.redhat.io credentials (Helm auto-installed if missing)"
      ;;
    portal-operator)
      printf '%s\n' "AAP Automation Portal Operator (Technology Preview, AMD64 only)"
      ;;
    setup-pah)
      printf '%s\n' "Configure Private Automation Hub remotes and credentials"
      ;;
    ao)
      printf '%s\n' "Automation Orchestrator (prompts for LLM or no LLM)"
      ;;
    eda)
      printf '%s\n' "Enable the AAP Event-Driven Ansible service (no event sources or activations)"
      ;;
    ao-pr-testing)
      printf '%s\n' "PR validation workflow and read-only OpenShift MCP (requires ao)"
      ;;
    apme-eap)
      printf '%s\n' "APME early-access portal"
      ;;
    product-demos)
      printf '%s\n' "Non-Satellite Ansible Product Demos"
      ;;
    product-demo-satellite)
      printf '%s\n' "Satellite demo content (requires the Satellite lab or an external Satellite)"
      ;;
    product-demo-infrastructure)
      printf '%s\n' "Infrastructure demo templates (opt-in; never launched automatically)"
      ;;
    product-demo-eda)
      printf '%s\n' "Guarded Event-Driven Ansible demo integration (explicit opt-in required)"
      ;;
    rhel-leapp-upgrade)
      printf '%s\n' "Guarded RHEL Leapp major-upgrade AAP/AO asset pack (explicit opt-in required)"
      ;;
    pqc-readiness)
      printf '%s\n' "Read-only PQC readiness AAP/AO/Satellite asset pack (no crypto changes)"
      ;;
    fleet-reporting)
      printf '%s\n' "Fleet Reporting portal, dashboard, triage, and synthetic-event asset pack (no host changes)"
      ;;
    windows-operations-lab)
      printf '%s\n' "Guarded Windows patching and service-recovery asset pack (explicit opt-in required)"
      ;;
    windows-winpe-recovery)
      printf '%s\n' "Guarded Windows WinPE recovery planning and health-check asset pack (explicit opt-in required)"
      ;;
    opa)
      printf '%s\n' "Open Policy Agent integration"
      ;;
    local-cache)
      printf '%s\n' "Cache container images locally (~30GB). save, load, or clear"
      ;;
    ollama)
      printf '%s\n' "Deploy with aap-demo enable ollama (qwen2.5:3b, wires into AO as llm_provider)"
      ;;
    keycloak)
      printf '%s\n' "Keycloak OIDC provider for local AAP and AO authentication tests"
      ;;
    satellite-manifest)
      printf '%s\n' "Build a Satellite subscription manifest via the RHSM API"
      ;;
    openshift-delivery)
      printf '%s\n' "Optional OpenShift GitOps and Pipelines operators (no workloads created)"
      ;;
    openshift-security)
      printf '%s\n' "Optional RHACS Operator prerequisite (no Central or cluster monitoring created)"
      ;;
    openshift-quay)
      printf '%s\n' "Optional Red Hat Quay Operator prerequisite (no registry instance created)"
      ;;
    openshift-acm)
      printf '%s\n' "Optional ACM Operator prerequisite (no management hub or clusters created)"
      ;;
    lightspeed)
      printf '%s\n' "Ansible Lightspeed assistant backed by the local Ollama LLM"
      ;;
    lightwell)
      printf '%s\n' "Approval-gated local CI/CD and patch-simulation learning lab"
      ;;
    servicenow-ai-remediation)
      printf '%s\n' "Guarded ServiceNow approval and AI remediation asset pack"
      ;;
    *)
      ;;
  esac
}

_help_print_addons() {
  local addon summary
  local -a help_addons=()
  read -r -a help_addons <<<"${AVAILABLE_ADDONS-}"
  for addon in "${help_addons[@]}"; do
    [ -z "$addon" ] && continue
    summary="$(_help_addon_summary "$addon")"
    if [ -n "$summary" ]; then
      printf '  %-24s %s\n' "$addon" "$summary"
    else
      printf '  %s\n' "$addon"
    fi
  done
}

show_help() {
  cat <<EOF
aap-demo - Deploy AAP ${AAP_VERSION:-2.7} to OpenShift Local

Usage: aap-demo [options] <command>

Cluster
  create            Create the OpenShift Local cluster
  start             Start a stopped cluster (re-applies CoreDNS config)
  stop              Stop the cluster
  restart           Restart the demo, using service recovery when configured
  service           Manage demo shutdown, backup, and startup recovery
  ssh               SSH into the cluster node
  console           Show or open the full OpenShift web console
  destroy           Delete the local cluster
  repair            Repair the cluster after a crash
  trust-ca          Repair ingress certificate trust only
  setup             Run setup only (storage, CoreDNS)
  storage [DISK_GB] [PV_GB]
                    Show or change the VM disk and persistent-volume size
                    Disk must be at least 31GB and the PV pool at least 15GB
  kubeconfig        Extract and merge kubeconfig
  redeploy-all      Destroy the cluster and redeploy fresh

AAP
  deploy            Deploy AAP ${AAP_VERSION:-2.7} (operator + CR)
  status            Show cluster and AAP status
  readiness         Summarize safe demo prerequisites and next actions
  system-info       Export the environment inventory report
  watch             Watch deployment status
  idle              Scale AAP down or up
  clean             Remove the AAP deployment
  redeploy          Clean and redeploy AAP
  wire              Re-run addon wiring
  dashboard         Start the localhost dashboard
  maintenance       Preview or remove safe-to-delete VM data

Health
  preflight         Read-only tools, capacity, storage, and catalog checks
  diagnose          Check environment health
  check-integrations [--json]
                    Inspect enabled connections without running jobs or tools
  steward [scan|report]
                    Track best-practice findings and local alerts; no AI, repair, or ticket actions
  reports [generate|send] [--reconfigure]
                    Create a weekly HTML report and local captured email; no external delivery
  support-bundle [preview|create]
                    Create a private, redacted local support bundle; no upload
  must-gather       Collect AAP and cluster diagnostics
  redhat-status     Check Red Hat registry status

Addons
  enable            Enable an addon
  disable           Disable an addon
  fleet             Manage fleet node VMs
  keycloak          Configure Keycloak OIDC for AAP and AO
  gpu               Inspect or configure NVIDIA GPU passthrough for MicroShift

Other
  config            Configure aap-demo settings
  dependencies check|install TARGET
                    Inspect or explicitly install supported local host-tool prerequisites
  capabilities [--json]
                    List every valid project feature contract; only reviewed entries have dashboard actions
  credentials       Manage the optional offline-token keepalive
  cloud             Plan a private AWS, Azure, GCP, or VMware environment
  environment       Review a declarative local platform environment blueprint
  patch-lab         Plan an opt-in RHEL Leapp, Windows, Oracle Linux, Ubuntu, or SUSE patch lab
  scenario          Plan or interactively record a non-live scenario intake
  rhis-sync          Create a private local Gitea repo and synchronize an RHIS source checkout
  update            Pull latest code and reinstall
  v2 [args...]      Run the Python v2 CLI (for example: aap-demo v2 deploy)
  version           Show version and build timestamp
  help              Show this help

Options
  --kubeconfig=FILE   Path to kubeconfig file (default: ~/.aap-demo/kubeconfig.microshift)
  --context=NAME      kubectl context to use (default: current context)
  --branch=NAME       Branch used by update
  --backend=NAME      Fleet backend: qemu, kube-native, or all
  --ansible           With create: build the complete AAP/AO/MCP/EDA/Fleet demo
  --full-demo         Compatibility alias for --ansible
  --satellite         With create: build and configure only the local Satellite lab
                      (does not create CRC, AAP, Fleet, Product Demos, or Lightwell)
  --esd, --rhis       With create: build the local ESD foundation (AAP, local Gitea,
                      Satellite, and dashboard) after collecting all known approvals and prerequisites
  --RHIS              With scenario: open the simulated ESD dashboard only; no install or target access
  --lightspeed        With create: enable Ansible Lightspeed with local Ollama (implies --ansible)
  --lightwell         With create: prepare the Lightwell CI/CD profile (implies --ansible,
                      --satellite, --lightspeed, and --gitea); pair with --sno for
                      the reviewed Single-node OpenShift foundation
  --gitea, --gittea   Install/start a Fedora 45 Gitea VM outside CRC, using host NFS
                      Standalone or with create --full-demo; disable retains data
  --grafana           Reconcile only the retained Fedora 45 Grafana OSS VM outside CRC;
                      every create profile does this automatically and adds no data source
  --sno               With create: use Single Node OpenShift (full control plane +
                      web console); skips the tier prompt, fails if SNO minimums unmet
  --microshift        With create: use MicroShift (minimal edge runtime); skips the
                      tier prompt
  --show-secrets      Reveal credentials with interactive status only
  --no-import         With enable fleet --backend kube-native: skip AAP registration
  --refresh-catalog   Refresh supported addon catalogs
  --purge-data        Delete retained addon data when disabling
  --purge-creds       Delete retained addon credentials when disabling
  --apply             Apply a maintenance uninstall or GPU passthrough change

Environment
  NAMESPACE=<name>    Kubernetes namespace (default: aap-operator)
  QUIET=true          Suppress the disclaimer
  FORCE=true          Force reinstall even if AAP exists
  AAP_VERSION=2.6|2.7 AAP version to deploy (default: 2.7)
  AAP_DEMO_ALLOW_REMOTE_KUBECONFIG=true
                      Allow a remote kubeconfig context. Default is to
                      refuse, so oc login cannot retarget deploy or enable.
  AAP_DEMO_ANSIBLE    Use Ansible by default (true/false)
  AAP_PERSISTENT_IMAGE_STORE=true
                      Keep CRI-O image storage on a persistent qcow2 disk
                      (Linux/libvirt only; macOS uses the OCI image cache)
  AAP_IMAGE_STORE_DISK Path to the persistent image disk
  AAP_IMAGE_STORE_SIZE_GB  Persistent disk size (default: 60)
  AAP_IMAGE_STORE_FORMAT=true
                      Explicitly format a blank persistent disk once
  NFS_BACKING_STORAGE_SIZE=50Gi
                      RWX NFS backing PVC for Hub, PostgreSQL, and Redis
                      (whole GiB; must not exceed CRC_PV_SIZE)
  AO_LLM_PROVIDER=ollama|external|none
                      AO LLM provider selection

Notes
  idle                No argument shows state; true scales down; false scales up
  diagnose            Checks cluster, storage, SCCs, pod readiness, PVCs, HPA metrics, and DNS
  diagnose --ai       Analyze issues with Claude (requires the claude CLI)
  must-gather [dir]   Uses the AAP must-gather image. Output is
                      must-gather.local.<timestamp>, or the directory given
  destroy             --reset also clears config; --skip-cache skips the image cache
  status --json       Emit machine-readable status without secret values
  version --json      Emit non-secret version and build metadata
  readiness [--json]  Report non-destructive demo readiness; never runs jobs
  check-integrations --json
                      Emit a read-only integration evidence report without secrets
  system-info [--redact] [--json] [--output FILE]
                      Export redacted, JSON, or custom-path inventory
  steward [scan|report] [--output FILE]
                      Record read-only findings in FIX_TRACKING.md; no repair or external action
  reports [generate|send] [--reconfigure]
                      Write polished HTML/text reports and a local captured email; no SMTP relay
  support-bundle [preview|create] [--output DIRECTORY]
                      Preview or create an offline-scanned, owner-only redacted bundle.
                      It excludes Vault data, kubeconfig, keys, raw logs, and uploads.
  cloud requirements PROVIDER
  cloud profile init PROVIDER FILE [--force]
  cloud profile validate FILE | cloud plan FILE
  cloud preflight FILE [--aws-profile NAME|--gcloud-configuration NAME]
                      Create or validate a local-only AWS, Azure, GCP, or VMware
                      planning profile. AWS/GCP/Azure/VMware preflight uses only read-only discovery;
                      no command creates resources.
  environment profiles | init PROFILE FILE [--force]
  environment validate FILE | plan FILE | verify FILE
                      Create and review a non-secret local platform blueprint.
                      These commands never contact infrastructure or apply changes.
  patch-lab list | requirements PLATFORM | plan PLATFORM
  rhis-sync --source DIRECTORY --repo NAME [--branch NAME] [--message TEXT]
                      Creates the repository when absent, then stages, commits, and pushes.
                      Reads the local Gitea password only from encrypted Vault storage.
  patch-lab profile init PLATFORM FILE [--force]
  patch-lab profile validate FILE
  patch-lab prepare FILE --apply
                      Review an opt-in cross-platform patch plan. It never creates
                      WSUS, a VM, an AAP record, or a target. Prepare creates only
                      an explicitly enabled Satellite custom content catalog; it
                      never synchronizes content or provisions a machine.
                      Guide: docs/platform-patch-labs.md
  Cloud topology diagrams (AWS, GCP, Azure, VMware):
                        docs/cloud-provider-profiles.md
  dashboard [--port PORT] [--no-open]
                      Start a localhost dashboard on the selected port (8765 by default)
  console [--no-open] Show the console URL without opening a browser
  service install [--keep N] [--force-stop] [--stop-timeout SECONDS]
                      Install demo shutdown and startup recovery
  service retention N | backups | backup | status | disable
                      Manage service checkpoints and recovery
  credentials keepalive [setup|enable|status|disable|run]
                      Manage the opt-in offline-token keepalive
  credentials github [configure|status]
                      Store a GitHub PAT in the encrypted Vault and authenticate gh
  maintenance [--apply]
                      Preview or remove safe-to-delete VM data
  maintenance uninstall [--apply] [--reconfigure]
                      Remove CRC, Fleet, managed Satellite VM/disk, and local state.
                      --reconfigure also removes managed Vault entries.
                      Noninteractive apply requires
                      AAP_DEMO_UNINSTALL_CONFIRM=UNINSTALL with QUIET=true
  gpu [status|enable|disable] [--apply]
                      GPU enable stops/restarts CRC, assigns an isolated NVIDIA PCI
                      group, installs its guest runtime/device plugin, then verifies
                      Kubernetes advertises nvidia.com/gpu. Default: status.
  create --ansible    Build AAP, Product Demos, AO/Ollama/EDA, Fleet, and dashboard
  create --satellite  Build and configure only the local Satellite lab
  create --esd        Build the local ESD foundation after collecting known approvals and credentials
                      Every create profile records its own scoped approval and checks prerequisites first.
  create --ansible --satellite
                      Build the AAP full demo plus Satellite Demo content
  create --lightwell  Adds Satellite, Satellite Demo content, Lightspeed, retained Gitea, and Lightwell
  Grafana: installed and reconciled by every create profile
                      Retry the retained local Grafana observability VM: aap-demo --grafana
  PQC readiness: aap-demo enable pqc-readiness
                      Prepare read-only PQC discovery and remediation-review assets
  fleet               add, list, remove, destroy
                      --backend qemu|kube-native|all
                      add [N] --image <path> creates N RHEL VMs (requires: enable fleet)
                      (legacy Bash v1; local QEMU VMs only)
                      Kubernetes-native fleet: aap-demo fleet list (Kubernetes pod-backed nodes)
                      --no-import with --backend kube-native skips AAP registration
                      disable --backend kube-native delegates to the Python addon
  fleet auth [configure|status|reset]
                      Manage encrypted Red Hat credentials
  fleet add [count] --image <rhel9|rhel10|local-qcow2-path>
                      Download/cache an entitled image and create VMs
  fleet register      License AAP if needed, register nodes, and ping them
  fleet start         Start preserved Fleet VM overlays
  fleet ssh [index]   Open an admin SSH shell (default: node 1)
  fleet rhc-connect   Enroll running Fleet VMs in RHSM/Insights/remote management
  fleet satellite-register
                      Register running Fleet VMs to the Satellite lab (content
                      from local Pulp, hosts in the Satellite inventory)
  fleet list          List Fleet VM state
  fleet remove [count|name]
                      Deregister and remove newest or named VMs
  fleet destroy       Remove all Fleet VMs and AAP Fleet resources
  local-cache         save, load, or clear. Saves images from a running cluster
  keycloak configure  [--target aap|ao|all] [--map-groups] [--apply]
                      Dry-run unless --apply
                      --map-groups aligns Keycloak groups with AAP roles and AO groups
  aliases             deploy-all = deploy, rh-status = redhat-status

Available addons
EOF
  _help_print_addons
  cat <<EOF

Examples
  Choose the task you need below; do not run every group as one script.
  Text after # explains a command; you can type just the command before it.

  First deployment, step by step
    aap-demo create                       # Create the local cluster first
    aap-demo deploy                       # Install AAP into that cluster
    aap-demo watch                        # Follow progress; Ctrl+C stops watching
    aap-demo status                       # Find the web address and check readiness
    aap-demo status --show-secrets        # Reveal login details in your terminal
    Keep those credentials private; do not paste them into logs or messages.

  All-in-one demo instead of the manual deployment above (choose one)
    aap-demo create --ansible             # AAP, demo content, AO/Ollama/EDA, Fleet, dashboard
    aap-demo create --ansible --microshift
                                         # Choose the smaller MicroShift cluster
    aap-demo create --lightspeed --microshift
                                         # Ansible profile plus local-model Lightspeed
    aap-demo create --satellite           # Satellite lab only; no CRC or AAP
    aap-demo create --ansible --satellite --sno
                                         # Full OpenShift, AAP demo, Satellite and Satellite Demo
    aap-demo create --lightwell --sno    # Lightwell on Single-node OpenShift; includes
                                         # Satellite, Lightspeed, Gitea, and local Grafana
    aap-demo --gitea                      # Start only the retained local Gitea VM
    aap-demo --grafana                    # Retry only the retained local Grafana VM
    Satellite requires Red Hat subscriptions and a Linux KVM/libvirt host.
    Reruns reuse Satellite, but maintenance can stop services and reboot its VM.
    Maintenance uses one managed libvirt checkpoint, retained only on failure.
  Optional addons, after AAP is deployed (choose only what you need)
    aap-demo enable                       # List the available addons
    aap-demo enable portal                # Add the self-service portal
    aap-demo enable mcp-server            # Expose AAP tools to AI assistants
    aap-demo enable ollama                # Add the local language-model service
    aap-demo enable eda                   # Add Event-Driven Ansible; no event source/activation
    aap-demo enable ao                    # Add Automation Orchestrator
    aap-demo enable openshift-delivery    # Optional GitOps and Pipelines operators
    aap-demo enable openshift-security    # Optional RHACS Operator prerequisite only
    aap-demo enable openshift-quay        # Optional Red Hat Quay Operator prerequisite only
    aap-demo enable openshift-acm         # Optional ACM Operator prerequisite only
    aap-demo enable lightwell --prepare  # Reuse or create one owned 4-GiB Fleet host, then prepare Lightwell
    LIGHTWELL_APP_NODE=4 aap-demo enable lightwell --prepare
                                         # Reuse the reviewed Fleet application node 4 instead
    aap-demo enable product-demos         # Install the non-Satellite demo content
    PRODUCT_DEMOS_ENABLE_EDA=true aap-demo enable product-demo-eda
    aap-demo enable pqc-readiness         # Prepare read-only PQC readiness assets; no host is changed
                                         # Import guarded EDA templates after external prerequisites
    aap-demo enable fleet-reporting       # Prepare reporting, triage, and simulator assets; no host is changed
    RHEL_LEAPP_UPGRADE_PREPARE=true aap-demo enable rhel-leapp-upgrade
                                         # Prepare Leapp assets only; no host or OS is changed
    WINDOWS_OPERATIONS_LAB_PREPARE=true aap-demo enable windows-operations-lab
                                         # Prepare reviewed Windows operation playbooks; no target is changed
    WINPE_RECOVERY_LAB_PREPARE=true aap-demo enable windows-winpe-recovery
                                         # Prepare WinPE recovery runbook; no ISO, VM, or host is changed

  Add three RHEL practice machines (Fleet uses local QEMU VMs)
    aap-demo fleet auth                   # Securely configure Red Hat credentials
    aap-demo enable fleet                 # Enable Fleet before adding machines
    aap-demo fleet add 3 --image rhel9     # Download/cache RHEL 9 and create three VMs
    aap-demo fleet list                   # Check machine names and running state
    aap-demo fleet start                  # Start any preserved, stopped Fleet VMs
    aap-demo fleet register               # License AAP if needed, add hosts, test access
    aap-demo fleet ssh 1                  # Open node 1's admin shell; exit to return
    RHEL image downloads require an entitled Red Hat account.

  Connect an existing Satellite lab
    aap-demo enable satellite-manifest    # Generate/download a manifest; no import here
    aap-demo fleet satellite-register     # Register running Fleet nodes to Satellite
    aap-demo wire                         # Reconcile installed components and integrations
    The create --satellite profile also imports the manifest automatically.
    Satellite registration can migrate Fleet nodes away from direct Red Hat registration.

  Daily use: save resources without deleting your environment
    aap-demo idle                         # Check whether AAP is currently scaled down
    aap-demo idle true                    # Scale AAP down to save memory
    aap-demo idle false                   # Scale AAP back up
    aap-demo stop                         # Stop the local cluster
    aap-demo start                        # Resume the cluster and configured demo
    aap-demo dashboard                    # Open the local management dashboard
    aap-demo gpu status                    # Inspect NVIDIA GPU availability for MicroShift
    aap-demo gpu enable --apply            # Configure approved GPU passthrough; restarts CRC

  Check a problem before rebuilding
    aap-demo preflight                    # Check tools, capacity, storage, and catalogs
    aap-demo diagnose                     # Check workload, storage, and DNS health
    aap-demo must-gather                  # Save diagnostic files for troubleshooting
    aap-demo maintenance                  # Preview reclaimable VM data; deletes nothing
    Review diagnostic files before sharing them; they may contain sensitive details.

  Remove or rebuild only when you intend to lose the existing deployment
    WARNING: These operations remove resources/data. Back up anything you need first.
    aap-demo clean                        # Remove AAP but keep the cluster
    aap-demo redeploy-all                 # Delete the cluster and rebuild the deployment
    aap-demo destroy                      # Delete the local cluster

  More step-by-step guides:
    https://github.com/RedHatOfficial/aap-demo/blob/main/docs/guides/older-command.md

Requirements
  - OpenShift Local — https://console.redhat.com/openshift/create/local
  - On Linux: libvirt-daemon, libvirt-daemon-driver-storage, qemu-kvm

  For all deployments:
  - kubectl
  - On first interactive create, enter a Red Hat Customer Portal offline token
    when prompted; aap-demo retrieves and stores the pull secret in the encrypted Vault.
    Noninteractive create requires an existing Vault pull secret or offline token.
EOF
}
