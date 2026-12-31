#!/usr/bin/env bash
# =============================================================================
# aap-demo - AAP Deployment Tool
# =============================================================================
#
# Deploy Ansible Automation Platform 2.6 or 2.7 to OpenShift Local.
#
# Usage:
#   ./aap-demo.sh                     # Deploy selected AAP version (default: 2.7)
#   ./aap-demo.sh clean               # Remove AAP deployment
#   ./aap-demo.sh destroy             # Delete entire cluster
#   ./aap-demo.sh stop                # Stop OpenShift Local cluster
#   ./aap-demo.sh start               # Resume the configured demo and wait for readiness
#   ./aap-demo.sh repair              # Repair after crash
#   ./aap-demo.sh setup               # Setup only (no deploy)
#   ./aap-demo.sh create              # Create cluster only
#
# Environment variables:
#   AAP_VERSION  - AAP version to deploy: 2.6 or 2.7 (default: 2.7)
#   NAMESPACE    - Kubernetes namespace (default: aap-operator)
#   QUIET        - Suppress disclaimer (true/false)
#   FORCE        - Force reinstall even if AAP exists (true/false)
#
# =============================================================================

set -e

_err() { printf '\033[0;31mERROR:\033[0m %s\n' "$*" >&2; }

_aap_demo_error_trap() {
  local line="$1" rc="$2"
  # EX_TEMPFAIL is an expected, already-explained deferred outcome used by
  # bounded Controller staging. Do not obscure its actionable add-on message
  # with an inaccurate "unexpected" CLI error.
  [ "$rc" -eq 75 ] && return 0
  _err "aap-demo.sh failed unexpectedly at line ${line} (exit code ${rc})"
}

trap '_aap_demo_error_trap "$LINENO" "$?"' ERR

# Resolve symlinks to get actual script directory
SOURCE="${BASH_SOURCE[0]}"
while [ -L "$SOURCE" ]; do
  DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"
  SOURCE="$(readlink "$SOURCE")"
  [[ $SOURCE != /* ]] && SOURCE="$DIR/$SOURCE"
done
SCRIPT_DIR="$(cd -P "$(dirname "$SOURCE")" && pwd)"

# shellcheck source=includes/aap-demo-version.sh
source "${SCRIPT_DIR}/includes/aap-demo-version.sh"

# shellcheck source=includes/aap-demo-paths.sh
source "${SCRIPT_DIR}/includes/aap-demo-paths.sh"
# shellcheck source=includes/config-load.sh
source "${SCRIPT_DIR}/includes/config-load.sh"
# shellcheck source=includes/host-prerequisites.sh
source "${SCRIPT_DIR}/includes/host-prerequisites.sh"
# shellcheck source=includes/dependency-resolver.sh
source "${SCRIPT_DIR}/includes/dependency-resolver.sh"
# shellcheck source=includes/addon-state.sh
source "${SCRIPT_DIR}/includes/addon-state.sh"
# shellcheck source=includes/preset.sh
source "${SCRIPT_DIR}/includes/preset.sh"
# shellcheck source=includes/cmd-dashboard.sh
source "${SCRIPT_DIR}/includes/cmd-dashboard.sh"
# shellcheck source=includes/cmd-status.sh
source "${SCRIPT_DIR}/includes/cmd-status.sh"
# shellcheck source=includes/workflow-journal.sh
source "${SCRIPT_DIR}/includes/workflow-journal.sh"
# shellcheck source=includes/integration-check.sh
source "${SCRIPT_DIR}/includes/integration-check.sh"
# shellcheck source=includes/addon-contract.sh
source "${SCRIPT_DIR}/includes/addon-contract.sh"
# shellcheck source=includes/feature-gate.sh
source "${SCRIPT_DIR}/includes/feature-gate.sh"
# shellcheck source=includes/steward.sh
source "${SCRIPT_DIR}/includes/steward.sh"
# shellcheck source=includes/reports.sh
source "${SCRIPT_DIR}/includes/reports.sh"
# shellcheck source=includes/support-bundle.sh
source "${SCRIPT_DIR}/includes/support-bundle.sh"
# shellcheck source=includes/cloud-profile.sh
source "${SCRIPT_DIR}/includes/cloud-profile.sh"
# shellcheck source=includes/environment-blueprint.sh
source "${SCRIPT_DIR}/includes/environment-blueprint.sh"
# shellcheck source=includes/platform-patch-lab.sh
source "${SCRIPT_DIR}/includes/platform-patch-lab.sh"
# shellcheck source=includes/help.sh
source "${SCRIPT_DIR}/includes/help.sh"
# shellcheck source=includes/cmd-fleet.sh
source "${SCRIPT_DIR}/includes/cmd-fleet.sh"
# shellcheck source=includes/operation-lock.sh
source "${SCRIPT_DIR}/includes/operation-lock.sh"
# shellcheck source=includes/operation-state.sh
source "${SCRIPT_DIR}/includes/operation-state.sh"
# shellcheck source=includes/kubernetes-readiness.sh
source "${SCRIPT_DIR}/includes/kubernetes-readiness.sh"
# shellcheck source=includes/resource-preflight.sh
source "${SCRIPT_DIR}/includes/resource-preflight.sh"
# shellcheck source=includes/host-security.sh
source "${SCRIPT_DIR}/includes/host-security.sh"
# shellcheck source=includes/ao-llm.sh
source "${SCRIPT_DIR}/includes/ao-llm.sh"
# shellcheck source=includes/credential-vault.sh
source "${SCRIPT_DIR}/includes/credential-vault.sh"
# shellcheck source=includes/rhis-gitea.sh
source "${SCRIPT_DIR}/includes/rhis-gitea.sh"
# shellcheck source=includes/github-auth.sh
source "${SCRIPT_DIR}/includes/github-auth.sh"
# shellcheck source=includes/addon-restore.sh
source "${SCRIPT_DIR}/includes/addon-restore.sh"
# shellcheck source=includes/kubeconfig-guard.sh
source "${SCRIPT_DIR}/includes/kubeconfig-guard.sh"
# shellcheck source=includes/json-utils.sh
source "${SCRIPT_DIR}/includes/json-utils.sh"

# shellcheck source=includes/persistent-crio-store.sh
source "${SCRIPT_DIR}/includes/persistent-crio-store.sh"

# shellcheck source=includes/aap-readiness.sh
source "${SCRIPT_DIR}/includes/aap-readiness.sh"
# shellcheck source=includes/storage-capacity.sh
source "${SCRIPT_DIR}/includes/storage-capacity.sh"
# shellcheck source=includes/system-inventory.sh
source "${SCRIPT_DIR}/includes/system-inventory.sh"
# shellcheck source=includes/system-info-document.sh
source "${SCRIPT_DIR}/includes/system-info-document.sh"
# shellcheck source=includes/maintenance.sh
source "${SCRIPT_DIR}/includes/maintenance.sh"
# shellcheck source=includes/demo-start.sh
source "${SCRIPT_DIR}/includes/demo-start.sh"
# shellcheck source=includes/crc-storage.sh
source "${SCRIPT_DIR}/includes/crc-storage.sh"
# shellcheck source=includes/state-service.sh
source "${SCRIPT_DIR}/includes/state-service.sh"
# shellcheck source=includes/gpu-passthrough.sh
source "${SCRIPT_DIR}/includes/gpu-passthrough.sh"

# KUBECONFIG is set later by setup_kubeconfig() after argument parsing

# Recommended CRC/MicroShift version for stable deployments
# Older versions may encounter VM transport or operator catalog issues.
CRC_RECOMMENDED_VERSION="4.22"

# Minimum CRC/MicroShift version threshold for deployment
# Default: 4.22 (avoids signature validation issues)
# Override to lower value to force deployment on older versions (advanced users only)
CRC_VERSION="${CRC_VERSION:-4.22}"

# Default values
_NAMESPACE_EXPLICIT="${NAMESPACE:+true}"
NAMESPACE="${NAMESPACE:-aap-operator}"
QUIET="${QUIET:-false}"
FORCE="${FORCE:-false}"
FLEET_BACKEND="${FLEET_BACKEND:-qemu}"
# A comma-separated, feature-specific override for non-interactive workflows.
# Interactive full-demo acknowledgement is retained in the encrypted Vault;
# this environment value is intentionally ephemeral and takes precedence.
AAP_DEMO_FEATURE_CONSENT="${AAP_DEMO_FEATURE_CONSENT:-}"
_AAP_DEMO_KUBECONFIG_FROM_ENV="${KUBECONFIG+x}"

# Config file for persistent settings
AAP_DEMO_CONFIG="${AAP_DEMO_CONFIG:-$HOME/.aap-demo/config}"
AAP_DEMO_CONFIG_FILE="$AAP_DEMO_CONFIG"
export AAP_DEMO_CONFIG AAP_DEMO_CONFIG_FILE

# Load the saved non-secret settings after defaults, preserving explicit env.
aap_demo_load_config
AAP_DEMO_AUTO_SCALE_APD_CPU="${AAP_DEMO_AUTO_SCALE_APD_CPU:-true}"

# shellcheck source=includes/aap-version.sh
source "${SCRIPT_DIR}/includes/aap-version.sh"
aap_demo_configure_aap_version "${AAP_VERSION:-2.7}" || exit 1

# Collection authentication environment variables
GALAXY_TOKEN_FILE="${GALAXY_TOKEN_FILE:-$AAP_DEMO_DIR/galaxy-token}"
PAH_CONFIG_FILE="${PAH_CONFIG_FILE:-$AAP_DEMO_DIR/pah-config.yml}"
SKIP_COLLECTIONS="${SKIP_COLLECTIONS:-false}"

# Infrastructure type (OpenShift Local only)
INFRA_TYPE="crc"
KUBECTL_CONTEXT=""
KUBECTL_KUBECONFIG=""

# Parse command line arguments
COMMAND=""
EXTRA_ARGS=()
V2_ARGS=()
V2_MODE=false
PENDING_FLAG=""
OUTPUT_JSON=false
REDACT=false
SYSTEM_INFO_OUTPUT=""
DASHBOARD_NO_OPEN=false
DASHBOARD_PORT="${AAP_DEMO_DASHBOARD_PORT:-8765}"
DASHBOARD_PORT_EXPLICIT=false
MAINTENANCE_APPLY=false
PATCH_LAB_APPLY=false
MAINTENANCE_RECONFIGURE=false
# Deliberately undocumented factory-reset path. It is accepted only by the
# maintenance uninstall dispatcher and has its own confirmation in that helper.
MAINTENANCE_ZERO=false
FULL_DEMO=false
FULL_DEMO_SATELLITE=false
SATELLITE_ONLY=false
FULL_DEMO_LIGHTSPEED=false
FULL_DEMO_LIGHTWELL=false
FULL_DEMO_GITEA=false
FULL_DEMO_GRAFANA=false
SHOW_SECRETS=false
RHIS_SCENARIO=false
ESD_CREATE=false

for arg in "$@"; do
  if [ "$V2_MODE" = true ]; then
    V2_ARGS+=("$arg")
    continue
  fi
  # Fleet owns all positional subcommands (register, add, list, auth, and
  # node actions). Without this guard `fleet register` is parsed as a new
  # top-level command, which can fall through into an unrelated lifecycle
  # action when invoked by addon wiring.
  if [ "$COMMAND" = fleet ] && [ "$arg" != --backend ] && [[ "$arg" != --backend=* ]]; then
    EXTRA_ARGS+=("$arg")
    continue
  fi
  # The dependency command owns its action and target arguments.  Several
  # valid targets share top-level command names (for example, "dashboard").
  if [ "$COMMAND" = dependencies ]; then
    EXTRA_ARGS+=("$arg")
    continue
  fi
  if [ "$COMMAND" = service ]; then
    EXTRA_ARGS+=("$arg")
    continue
  fi
  # Handle pending flag value
  if [ -n "$PENDING_FLAG" ]; then
    case "$PENDING_FLAG" in
      branch)
        UPDATE_BRANCH="$arg"
        ;;
      context)
        KUBECTL_CONTEXT="$arg"
        ;;
      kubeconfig)
        KUBECTL_KUBECONFIG="$arg"
        ;;
      output)
        SYSTEM_INFO_OUTPUT="$arg"
        ;;
      backend)
        FLEET_BACKEND="$arg"
        ;;
      dashboard-port)
        DASHBOARD_PORT="$arg"
        DASHBOARD_PORT_EXPLICIT=true
        ;;
    esac
    PENDING_FLAG=""
    continue
  fi

  # shellcheck disable=SC2221,SC2222
  case "$arg" in
    --branch=*)
      UPDATE_BRANCH="${arg#*=}"
      ;;
    --branch)
      PENDING_FLAG="branch"
      ;;
    --context=*)
      KUBECTL_CONTEXT="${arg#*=}"
      ;;
    --context)
      PENDING_FLAG="context"
      ;;
    --kubeconfig=*)
      KUBECTL_KUBECONFIG="${arg#*=}"
      ;;
    --kubeconfig)
      PENDING_FLAG="kubeconfig"
      ;;
    --output=*)
      SYSTEM_INFO_OUTPUT="${arg#*=}"
      ;;
    --output)
      PENDING_FLAG="output"
      ;;
    --json)
      OUTPUT_JSON=true
      ;;
    --redact)
      REDACT=true
      ;;
    --no-open)
      DASHBOARD_NO_OPEN=true
      ;;
    --ansible | --full-demo)
      # --full-demo remains a compatibility alias for the original complete
      # Ansible/AAP + AO/MCP/Fleet demonstration profile.
      FULL_DEMO=true
      ;;
    --satellite)
      # Satellite is a self-contained local lab.  It does not need CRC or AAP
      # unless the caller explicitly also selects the Ansible full-demo profile.
      SATELLITE_ONLY=true
      ;;
    --lightwell)
      FULL_DEMO_LIGHTWELL=true
      ;;
    --lightspeed)
      FULL_DEMO_LIGHTSPEED=true
      ;;
    --gitea | --gittea)
      FULL_DEMO_GITEA=true
      ;;
    --grafana)
      FULL_DEMO_GRAFANA=true
      ;;
    --sno)
      # Hands-free tier selection: full single-node OpenShift (skips the
      # interactive tier prompt). Validated against hardware minimums in create.
      CRC_PRESET="openshift"
      AAP_DEMO_TIER_PROMPT=false
      export CRC_PRESET AAP_DEMO_TIER_PROMPT
      ;;
    --microshift)
      # Hands-free tier selection: minimal edge runtime (skips the tier prompt).
      CRC_PRESET="microshift"
      AAP_DEMO_TIER_PROMPT=false
      export CRC_PRESET AAP_DEMO_TIER_PROMPT
      ;;
    --show-secrets)
      SHOW_SECRETS=true
      ;;
    --RHIS)
      RHIS_SCENARIO=true
      ;;
    --esd | --rhis)
      ESD_CREATE=true
      ;;
    status)
      if [ "$COMMAND" = "cloud" ]; then
        EXTRA_ARGS+=("$arg")
      elif [ "$COMMAND" = "gpu" ]; then
        EXTRA_ARGS+=("$arg")
      elif [ "$COMMAND" = "fleet" ] && [ "${EXTRA_ARGS[0]:-}" = "auth" ]; then
        EXTRA_ARGS+=("$arg")
      elif [ "$COMMAND" = "credentials" ]; then
        EXTRA_ARGS+=("$arg")
      else
        COMMAND="$arg"
      fi
      ;;
    start | ssh)
      if [ "$COMMAND" = "fleet" ]; then
        EXTRA_ARGS+=("$arg")
      else
        COMMAND="$arg"
      fi
      ;;
    fleet)
      if [ "$COMMAND" = "enable" ] || [ "$COMMAND" = "disable" ]; then
        EXTRA_ARGS+=("$arg")
      elif [ -z "$COMMAND" ]; then
        COMMAND="fleet"
      else
        echo "Unknown argument for '$COMMAND': $arg"
        echo "Run '$0 help' for usage"
        exit 1
      fi
      ;;
    --backend=*)
      FLEET_BACKEND="${arg#*=}"
      ;;
    --backend)
      PENDING_FLAG="backend"
      ;;
    --port)
      PENDING_FLAG="dashboard-port"
      ;;
    --port=*)
      DASHBOARD_PORT="${arg#*=}"
      DASHBOARD_PORT_EXPLICIT=true
      ;;
    create)
      if [ "$COMMAND" = "support-bundle" ]; then
        EXTRA_ARGS+=("$arg")
      else
        COMMAND="$arg"
      fi
      ;;
    deploy | deploy-all | repair | trust-ca | clean | maintenance | credentials | stop | restart | service | setup | storage | watch | update | config | redeploy | redeploy-all | redhat-status | rh-status | kubeconfig | idle | preflight | capabilities | dependencies | diagnose | check-integrations | readiness | steward | reports | support-bundle | cloud | environment | patch-lab | must-gather | enable | disable | wire | system-info | dashboard | console | keycloak | gpu | scenario | rhis-sync | v2 | version | help | --help | -h | --version | -V)
      if [ "$COMMAND" = "cloud" ]; then
        EXTRA_ARGS+=("$arg")
      elif [ "$COMMAND" = "gpu" ]; then
        EXTRA_ARGS+=("$arg")
      elif [ "$COMMAND" = "credentials" ]; then
        EXTRA_ARGS+=("$arg")
      elif [ "$COMMAND" = "fleet" ]; then
        # start/stop/restart are also fleet node power actions; keep them as
        # fleet args when the fleet command is already selected.
        EXTRA_ARGS+=("$arg")
      else
        case "$arg" in
          --version | -V) COMMAND="version" ;;
          keycloak)
            if [ -z "$COMMAND" ]; then COMMAND="keycloak"; else EXTRA_ARGS+=("$arg"); fi
            ;;
          --help | -h)
            if [ "$COMMAND" = "enable" ] || [ "$COMMAND" = "steward" ] || [ "$COMMAND" = "reports" ] || [ "$COMMAND" = "support-bundle" ] || [ "$COMMAND" = "cloud" ] || [ "$COMMAND" = "environment" ] || [ "$COMMAND" = "patch-lab" ] || [ "$COMMAND" = "scenario" ] || [ "$COMMAND" = "rhis-sync" ] || [ "$COMMAND" = "dependencies" ]; then
              EXTRA_ARGS+=("$arg")
            else
              COMMAND="help"
            fi
            ;;
          help)
            if [ "$COMMAND" = "steward" ] || [ "$COMMAND" = "reports" ] || [ "$COMMAND" = "support-bundle" ] || [ "$COMMAND" = "cloud" ] || [ "$COMMAND" = "environment" ] || [ "$COMMAND" = "patch-lab" ] || [ "$COMMAND" = "scenario" ] || [ "$COMMAND" = "rhis-sync" ] || [ "$COMMAND" = "dependencies" ]; then
              EXTRA_ARGS+=("$arg")
            else
              COMMAND="help"
            fi
            ;;
          v2)
            COMMAND="v2"
            V2_MODE=true
            ;;
          *) COMMAND="$arg" ;;
        esac
      fi
      ;;
    destroy)
      # Fleet owns destroy as a subcommand; otherwise destroy is top-level.
      if [ "$COMMAND" = "fleet" ]; then
        EXTRA_ARGS+=("$arg")
      elif [ -n "$COMMAND" ]; then
        echo "Unknown argument for '$COMMAND': $arg"
        echo "Run '$0 help' for usage"
        exit 1
      else
        COMMAND="$arg"
      fi
      ;;
    --prepare)
      if [ "$COMMAND" != enable ] || [ "${EXTRA_ARGS[0]:-}" != lightwell ]; then
        echo "ERROR: --prepare is supported only by enable lightwell" >&2
        exit 2
      fi
      EXTRA_ARGS+=("$arg")
      ;;
    --ai | --reset | --skip-cache | --force | --refresh-catalog | --purge-data | --purge-creds | --no-import)
      # Flags for diagnose --ai, destroy --reset, addon deploy.sh options.
      # --no-import is forwarded to Python for: enable fleet --backend kube-native
      EXTRA_ARGS+=("$arg")
      ;;
    --apply)
      if [ "$COMMAND" = patch-lab ]; then
        PATCH_LAB_APPLY=true
      else
        MAINTENANCE_APPLY=true
      fi
      ;;
    --reconfigure)
      MAINTENANCE_RECONFIGURE=true
      ;;
    --zero)
      MAINTENANCE_ZERO=true
      ;;
    add | remove | list)
      # Subcommand args for fleet command
      EXTRA_ARGS+=("$arg")
      ;;
    fleet | mcp-server | portal | portal-operator | setup-pah | ao | ao-eap | ao-pr-testing | apme-eap | local-cache | eda | product-demos-base | product-demos | product-demo-linux | product-demo-windows | product-demo-network | product-demo-cloud | product-demo-openshift | product-demo-satellite | product-demo-infrastructure | product-demo-eda | rhel-leapp-upgrade | pqc-readiness | fleet-reporting | windows-operations-lab | windows-winpe-recovery | opa | ollama | keycloak | satellite-manifest | openshift-delivery | openshift-security | openshift-quay | openshift-acm | lightspeed | lightwell | gitea | gittea | grafana)
      # Addon names for enable/disable commands
      EXTRA_ARGS+=("$arg")
      ;;
    save | load | clear)
      if [ "$COMMAND" = "enable" ] || [ "$COMMAND" = "disable" ]; then
        EXTRA_ARGS+=("$arg")
      else
        echo "Unknown argument: $arg" >&2
        echo "Run 'aap-demo help' for usage" >&2
        exit 1
      fi
      ;;
    true | false)
      # Boolean args for idle command
      EXTRA_ARGS+=("$arg")
      ;;
    github)
      # Pass-through arg for config command
      EXTRA_ARGS+=("$arg")
      ;;
    *=*)
      # Handle KEY=VALUE arguments
      # shellcheck disable=SC2163
      export "$arg"
      ;;
    *)
      # Commands that accept arbitrary args
      if [ "$COMMAND" = "must-gather" ] || [ "$COMMAND" = "clean" ] \
        || [ "$COMMAND" = "fleet" ] || [ "$COMMAND" = "maintenance" ] \
        || [ "$COMMAND" = "credentials" ] || [ "$COMMAND" = "keycloak" ] \
        || [ "$COMMAND" = "storage" ] || [ "$COMMAND" = "steward" ] || [ "$COMMAND" = "reports" ] || [ "$COMMAND" = "support-bundle" ] || [ "$COMMAND" = "cloud" ] || [ "$COMMAND" = "environment" ] || [ "$COMMAND" = "patch-lab" ] || [ "$COMMAND" = "scenario" ] || [ "$COMMAND" = "rhis-sync" ] || [ "$COMMAND" = "dependencies" ]; then
        EXTRA_ARGS+=("$arg")
      elif [ -n "$COMMAND" ]; then
        echo "Unknown argument for '$COMMAND': $arg"
        echo "Run '$0 help' for usage"
        exit 1
      else
        echo "Unknown argument: $arg"
        echo "Run '$0 help' for usage"
        exit 1
      fi
      ;;
  esac
done

# Resolve create-profile dependencies in one place. The original full-demo
# remains the Ansible/AAP foundation. Satellite alone is intentionally separate
# so its large, independent local VM can be built without CRC or AAP.
if { [ -z "$COMMAND" ] || [ "$COMMAND" = create ]; }; then
  if [ "$FULL_DEMO_SATELLITE" = true ] || [ "$FULL_DEMO_LIGHTSPEED" = true ] \
    || [ "$FULL_DEMO_LIGHTWELL" = true ]; then
    FULL_DEMO=true
  fi
  if [ "$SATELLITE_ONLY" = true ] && [ "$FULL_DEMO" = true ]; then
    FULL_DEMO_SATELLITE=true
  fi
  if [ "$FULL_DEMO_LIGHTWELL" = true ]; then
    # Lightwell depends on the complete local AAP/AO/MCP/Fleet environment,
    # Satellite, the local Lightspeed assistant, and its retained Gitea service.
    FULL_DEMO_SATELLITE=true
    FULL_DEMO_LIGHTSPEED=true
    FULL_DEMO_GITEA=true
  fi
fi

if [ -z "$COMMAND" ] && { [ "$FULL_DEMO" = true ] || [ "$SATELLITE_ONLY" = true ]; }; then
  COMMAND=create
elif [ -z "$COMMAND" ] && { [ "$FULL_DEMO_GITEA" = true ] || [ "$FULL_DEMO_GRAFANA" = true ]; }; then
  COMMAND=enable
  if [ "$FULL_DEMO_GITEA" = true ]; then EXTRA_ARGS=(gitea); else EXTRA_ARGS=(grafana); fi
fi

# Lowercase --rhis is the installable local ESD profile. Keep uppercase --RHIS
# as the existing simulated dashboard shortcut so scripts cannot accidentally
# gain a live RHIS path. The ESD profile collects all known prerequisites before
# its first workflow phase and never accepts remote RHIS target credentials.
if [ "$ESD_CREATE" = true ]; then
  if [ -n "$COMMAND" ] && [ "$COMMAND" != create ]; then
    echo "ERROR: --esd/--rhis is supported only with 'aap-demo create'" >&2
    exit 2
  fi
  COMMAND=create
  FULL_DEMO=true
  FULL_DEMO_SATELLITE=true
  FULL_DEMO_GITEA=true
fi

if [ "$RHIS_SCENARIO" = true ]; then
  if [ -n "$COMMAND" ] && [ "$COMMAND" != scenario ]; then
    echo "ERROR: --RHIS is supported only with 'aap-demo scenario'" >&2
    exit 2
  fi
  COMMAND=scenario
  EXTRA_ARGS=(record --scenario esd --yes)
fi

# Check for unprocessed pending flag
if [ -n "$PENDING_FLAG" ]; then
  echo "ERROR: --$PENDING_FLAG requires a value"
  exit 1
fi

if [ "$OUTPUT_JSON" = true ] && [ "$COMMAND" != status ] && [ "$COMMAND" != system-info ] && [ "$COMMAND" != readiness ] && [ "$COMMAND" != capabilities ] && [ "$COMMAND" != check-integrations ] && [ "$COMMAND" != version ]; then
  echo "ERROR: --json is supported only by status, system-info, readiness, capabilities, check-integrations, and version" >&2
  exit 1
fi
if [ "$SHOW_SECRETS" = true ]; then
  if [ "$COMMAND" != status ]; then
    echo "ERROR: --show-secrets is supported only by status" >&2
    exit 1
  fi
  if [ ! -t 1 ] || [ ! -r /dev/tty ]; then
    echo "ERROR: --show-secrets requires an interactive terminal" >&2
    exit 1
  fi
fi
if [ "$REDACT" = true ] && [ "$COMMAND" != system-info ]; then
  echo "ERROR: --redact is supported only by system-info" >&2
  exit 1
fi
if [ -n "$SYSTEM_INFO_OUTPUT" ] && [ "$COMMAND" != system-info ] && [ "$COMMAND" != steward ] && [ "$COMMAND" != support-bundle ]; then
  echo "ERROR: --output is supported only by system-info, steward, and support-bundle" >&2
  exit 1
fi
if [ "$DASHBOARD_NO_OPEN" = true ] \
  && ! { [ "$COMMAND" = dashboard ] || [ "$COMMAND" = console ] || { [ "$COMMAND" = scenario ] && [ "$RHIS_SCENARIO" = true ]; } || { [ "$COMMAND" = create ] && [ "$FULL_DEMO" = true ]; }; }; then
  echo "ERROR: --no-open is supported only by dashboard and console" >&2
  exit 1
fi
if [ "$DASHBOARD_PORT_EXPLICIT" = true ] \
  && ! { [ "$COMMAND" = dashboard ] || { [ "$COMMAND" = scenario ] && [ "$RHIS_SCENARIO" = true ]; }; }; then
  echo "ERROR: --port is supported only by dashboard and scenario --RHIS" >&2
  exit 1
fi
if [ "$FULL_DEMO" = true ] && [ "$COMMAND" != create ]; then
  echo "ERROR: --full-demo is supported only by create" >&2
  exit 1
fi
if [ "$SATELLITE_ONLY" = true ] && [ "$COMMAND" != create ]; then
  echo "ERROR: --satellite is supported only by create" >&2
  exit 1
fi
if [ "$FULL_DEMO_LIGHTSPEED" = true ] && ! { [ "$COMMAND" = create ] && [ "$FULL_DEMO" = true ]; }; then
  echo "ERROR: --lightspeed is supported only by create (it enables --ansible)" >&2
  exit 1
fi
if [ "$FULL_DEMO_LIGHTWELL" = true ] && [ "$COMMAND" != create ]; then
  echo "ERROR: --lightwell is supported only by create (it enables its required profiles)" >&2
  exit 1
fi
if [ "$FULL_DEMO_GITEA" = true ] && ! {
  { [ "$COMMAND" = create ] && [ "$FULL_DEMO" = true ]; } \
    || { [ "$COMMAND" = enable ] && [ "${EXTRA_ARGS[0]:-}" = gitea ]; }
}; then
  echo "ERROR: --gitea/--gittea is standalone or used with create --full-demo" >&2
  exit 1
fi
if [ "$FULL_DEMO_GRAFANA" = true ] && ! { [ "$COMMAND" = enable ] && [ "${EXTRA_ARGS[0]:-}" = grafana ]; }; then
  echo "ERROR: --grafana reconciles only the standalone local Grafana VM" >&2
  exit 1
fi
if [ "$MAINTENANCE_APPLY" = true ] && [ "$COMMAND" != maintenance ] && [ "$COMMAND" != gpu ]; then
  echo "ERROR: --apply is supported only by maintenance and gpu" >&2
  exit 1
fi
if [ "$PATCH_LAB_APPLY" = true ] && [ "$COMMAND" != patch-lab ]; then
  echo "ERROR: --apply is supported only by maintenance, gpu, and patch-lab prepare" >&2
  exit 1
fi
if [ "$PATCH_LAB_APPLY" = true ] && [ "${EXTRA_ARGS[0]:-}" != prepare ]; then
  echo "ERROR: --apply is supported only by patch-lab prepare" >&2
  exit 1
fi
if [ "$MAINTENANCE_RECONFIGURE" = true ] && [ "$COMMAND" != maintenance ] && [ "$COMMAND" != reports ]; then
  echo "ERROR: --reconfigure is supported only by maintenance uninstall and reports" >&2
  exit 1
fi
if [ "$MAINTENANCE_ZERO" = true ] && [ "$COMMAND" != maintenance ]; then
  echo "ERROR: --zero is supported only by maintenance uninstall" >&2
  exit 1
fi
if [ "$MAINTENANCE_ZERO" = true ] && [ "$MAINTENANCE_APPLY" != true ]; then
  echo "ERROR: --zero requires maintenance uninstall --apply" >&2
  exit 1
fi
if [ "$MAINTENANCE_ZERO" = true ] && [ "$MAINTENANCE_RECONFIGURE" = true ]; then
  echo "ERROR: --zero already removes the entire credential Vault; do not combine it with --reconfigure" >&2
  exit 1
fi

# --skip-cache is accepted as a deploy optimization flag as well as for the
# destroy command. Keep the setting in the environment so child addon scripts
# inherit the same behavior.
for _arg in "${EXTRA_ARGS[@]}"; do
  if [ "$_arg" = "--skip-cache" ]; then
    AAP_DEMO_SKIP_CACHE=true
    export AAP_DEMO_SKIP_CACHE
  fi
done

# Fleet VMs and the host-side image cache are deferred from the Windows build.
# Keep the Linux/macOS Bash behavior unchanged.
case "$(uname -s)" in
  MINGW* | MSYS* | CYGWIN*)
    AAP_DEMO_SKIP_CACHE=true
    _DESTROY_SKIP_CACHE=true
    export AAP_DEMO_SKIP_CACHE
    ;;
esac

# Load infrastructure abstraction layer
source "${SCRIPT_DIR}/includes/infra-api.sh"
# shellcheck source=includes/ingress-ca-trust.sh
source "${SCRIPT_DIR}/includes/ingress-ca-trust.sh"

# -----------------------------------------------------------------------------
# Infrastructure Type Handling
# -----------------------------------------------------------------------------

# Setup KUBECONFIG based on infrastructure type.
# Refuse a remote current context before any API call. oc login rewrites this
# file when the shell exports it, and cluster-info would otherwise succeed.
setup_kubeconfig() {
  check_kubectl || exit 1
  # Apply --kubeconfig override first (takes precedence)
  if [ -n "$KUBECTL_KUBECONFIG" ]; then
    if [ ! -f "$KUBECTL_KUBECONFIG" ]; then
      echo "ERROR: Kubeconfig file not found: $KUBECTL_KUBECONFIG"
      exit 1
    fi
    export KUBECONFIG="$KUBECTL_KUBECONFIG"
  else
    mkdir -p "$AAP_DEMO_DIR"
    KUBECONFIG="$(aap_demo_resolve_kubeconfig)"
    export KUBECONFIG
  fi

  # Apply context override if specified
  if [ -n "$KUBECTL_CONTEXT" ]; then
    if ! kubectl config use-context "$KUBECTL_CONTEXT" >/dev/null 2>&1; then
      echo "ERROR: Context '$KUBECTL_CONTEXT' not found"
      echo ""
      echo "Available contexts:"
      kubectl config get-contexts -o name 2>/dev/null | sed 's/^/  /' || echo "  (none)"
      exit 1
    fi
  fi

  # Refuse a remote current context unless AAP_DEMO_ALLOW_REMOTE_KUBECONFIG=true.
  if ! aap_demo_reject_remote_kubeconfig; then
    exit 1
  fi

  # Refresh from the VM only after the current context is local. A reachable
  # remote context used to skip this refresh and keep the remote target.
  if [ -z "$KUBECTL_KUBECONFIG" ]; then
    if ! kubectl cluster-info --request-timeout=3s &>/dev/null 2>&1; then
      # Ensure infra backend is loaded to set CRC_SSH_KEY
      _infra_ensure_backend 2>/dev/null || true
      if [ "$(aap_demo_detect_crc_preset)" = "openshift" ]; then
        if [ -s "$HOME/.crc/machines/crc/kubeconfig" ]; then
          cp "$HOME/.crc/machines/crc/kubeconfig" "$AAP_DEMO_KUBECONFIG"
          chmod 600 "$AAP_DEMO_KUBECONFIG"
          export KUBECONFIG="$AAP_DEMO_KUBECONFIG"
        fi
      elif [ -n "$CRC_SSH_KEY" ]; then
        if ssh -p 2222 -i "$CRC_SSH_KEY" \
          -o StrictHostKeyChecking=accept-new -o LogLevel=ERROR \
          -o ConnectTimeout=2 -o BatchMode=yes \
          core@127.0.0.1 "sudo cat $(aap_demo_microshift_kubeconfig_vm_path)" \
          >"${AAP_DEMO_KUBECONFIG}.tmp" 2>/dev/null; then
          mv "${AAP_DEMO_KUBECONFIG}.tmp" "$AAP_DEMO_KUBECONFIG"
          chmod 600 "$AAP_DEMO_KUBECONFIG"
          export KUBECONFIG="$AAP_DEMO_KUBECONFIG"
          if ! aap_demo_reject_remote_kubeconfig; then
            exit 1
          fi
        else
          rm -f "${AAP_DEMO_KUBECONFIG}.tmp"
        fi
      fi
    fi
  fi

  if [ -z "$KUBECTL_KUBECONFIG" ]; then
    aap_demo_offer_kubeconfig_shell_setup "$QUIET" "$_AAP_DEMO_KUBECONFIG_FROM_ENV"
  fi
}

# Verify cluster state
verify_cluster_type() {
  local state
  state=$(infra_get_state)
  if [ "$state" = "not_created" ]; then
    echo "WARNING: No cluster exists"
    echo "  Run 'aap-demo create' first"
    echo ""
  elif [ "$state" = "stopped" ]; then
    echo "WARNING: Cluster exists but is stopped"
    echo "  Run 'crc start' to start it"
    echo ""
  fi
  return 0
}

show_welcome() {
  cat <<EOF
aap-demo - Deploy AAP $AAP_VERSION to OpenShift Local

Usage: aap-demo [options] <command>

Cluster
  create            Create the OpenShift Local cluster
  start             Start a stopped cluster
  stop              Stop the cluster
  ssh               SSH into the cluster node

AAP
  deploy            Deploy AAP $AAP_VERSION
  status            Show cluster and AAP status
  idle              Scale AAP down or up

  storage [DISK] [PV]  Show or change the VM disk and persistent-volume size
  destroy            Delete the local cluster

Health
  diagnose          Check environment health

Addons
  enable            Enable an addon
  fleet             Manage fleet node VMs

Examples
  aap-demo create
  aap-demo deploy
  aap-demo status

Run 'aap-demo help' for the full command reference.
EOF
}

# show_help moved to includes/help.sh

# -----------------------------------------------------------------------------
# Pull Secret Selection
# -----------------------------------------------------------------------------
determine_pull_secret() {
  aap_demo_pull_secret_get
}

# -----------------------------------------------------------------------------
# Commands
# -----------------------------------------------------------------------------

cmd_repair() {
  NAMESPACE="${NAMESPACE:-aap-operator}"
  export KUBECONFIG="${KUBECONFIG:-$(aap_demo_resolve_kubeconfig)}"

  echo "Running repair..."
  echo ""

  _grant_sccs "$NAMESPACE"

  verify_coredns

  install_ingress_ca_trust

  local _problem_pods
  _problem_pods=$(kubectl get pods -n "$NAMESPACE" --no-headers 2>/dev/null | grep -E "CrashLoopBackOff|Error|ImagePullBackOff" | awk '{print $1}' || true)
  if [ -n "$_problem_pods" ]; then
    echo "  Restarting problem pods..."
    while IFS= read -r pod; do
      [ -z "$pod" ] && continue
      kubectl delete pod "$pod" -n "$NAMESPACE" 2>/dev/null || true
    done <<<"$_problem_pods"
  fi

  echo ""
  echo "✓ In-cluster repair complete"
  echo ""
  echo "If issues persist (ImagePullBackOff, NFS/storage, wedged VM):"
  echo "  crc stop && crc start"
}

cmd_trust_ca() {
  NAMESPACE="${NAMESPACE:-aap-operator}"
  export KUBECONFIG="${KUBECONFIG:-$(aap_demo_resolve_kubeconfig)}"
  fix_ingress_ca_trust
}

# Shared function: display cluster info for warnings
# shellcheck disable=SC2120
_show_cluster_info() {
  local _CLUSTER _API _AAP_COUNT _POD_COUNT
  _CLUSTER=$(kubectl config current-context 2>/dev/null) || _CLUSTER="unknown"
  _API=$(kubectl cluster-info --request-timeout=2s 2>/dev/null | head -1 | sed 's/.*is running at //' | sed 's/\x1b\[[0-9;]*m//g') || _API="unknown"
  _AAP_COUNT=$(kubectl get aap -n "${NAMESPACE:-aap-operator}" --no-headers --request-timeout=2s 2>/dev/null | wc -l | tr -d ' ') || _AAP_COUNT="0"
  _POD_COUNT=$(kubectl get pods -A --no-headers --request-timeout=2s 2>/dev/null | wc -l | tr -d ' ') || _POD_COUNT="0"

  echo "  Infra:            crc"
  echo "  Cluster Context:  ${_CLUSTER}"
  echo "  API Server:       ${_API}"
  echo "  Namespace:        ${NAMESPACE:-aap-operator}"
  echo "  AAP Instances:    ${_AAP_COUNT}"
  if [ -n "${1:-}" ]; then
    echo "  Total Pods:       ${_POD_COUNT}"
  fi
  return 0
}

# Prune unused container images on cluster VM
_prune_unused_images() {

  _infra_ensure_backend 2>/dev/null || return 0

  echo ""
  echo "Pruning unused container images..."
  local _prune_output
  _prune_output=$(infra_exec_cmd bash -c 'sudo crictl rmi --prune 2>&1' 2>/dev/null) || _prune_output=""
  local _pruned
  _pruned=$(echo "$_prune_output" | grep -ci "deleted" 2>/dev/null) || _pruned=0

  if [ "$_pruned" -gt 0 ] 2>/dev/null; then
    echo "  ✓ Pruned ${_pruned} unused images"
  else
    echo "  ✓ No unused images to prune"
  fi
}

# Check disk space on the CRC VM
# Warns at >80% usage, errors at >95%
_check_disk_space() {
  _infra_ensure_backend 2>/dev/null || return 0

  local disk_usage=""
  disk_usage=$(aap_demo_vm_disk_usage_pct 2>/dev/null) || true

  if [ -z "$disk_usage" ]; then
    return 0
  fi

  if [ "$disk_usage" -ge 95 ] 2>/dev/null; then
    echo ""
    echo "ERROR: Cluster VM disk is ${disk_usage}% full"
    echo ""
    echo "  Free space by pruning unused container images:"
    echo "    aap-demo ssh"
    echo "    sudo crictl rmi --prune"
    echo ""
    echo "  Or destroy and recreate with a larger disk:"
    echo "    aap-demo destroy && aap-demo create"
    return 1
  elif [ "$disk_usage" -ge 80 ] 2>/dev/null; then
    echo ""
    printf "  \033[1;33mWARNING: Cluster VM disk is ${disk_usage}%% full\033[0m\n"
    echo "  Consider pruning unused images: aap-demo ssh && sudo crictl rmi --prune"
    echo ""
  fi
  return 0
}

# Verify cluster is accessible — used before deploy, enable, and other cluster operations
_verify_crc_version() {
  # Check that the installed CRC version matches the required version
  local installed_version

  # Get installed CRC version from status
  local _crc_status_json
  _crc_status_json=$(crc status -o json 2>/dev/null || echo '{}')
  installed_version=$(aap_demo_json_value openshiftVersion "$_crc_status_json" 2>/dev/null \
    | grep -oE '^[0-9]+\.[0-9]+' || echo "")

  if [ -z "$installed_version" ]; then
    echo ""
    echo "ERROR: Could not detect CRC version"
    echo ""
    echo "Ensure CRC cluster is created and running:"
    echo "  aap-demo create"
    echo ""
    echo "Or bypass version check with explicit override:"
    echo "  CRC_VERSION=4.22 aap-demo deploy"
    echo ""
    return 1
  fi

  # Parse major.minor from installed version
  local major="${installed_version%%.*}"
  local minor="${installed_version#*.}"
  minor="${minor%%.*}" # Handle 4.22.5 → 4.22

  # Parse major.minor from required version (CRC_VERSION)
  local req_major="${CRC_VERSION%%.*}"
  local req_minor="${CRC_VERSION#*.}"
  req_minor="${req_minor%%.*}" # Handle 4.22.5 → 4.22

  # Always warn when the actual cluster is below the recommended version,
  # including when an advanced CRC_VERSION override allows deployment.
  local recommended_major="${CRC_RECOMMENDED_VERSION%%.*}"
  local recommended_minor="${CRC_RECOMMENDED_VERSION#*.}"
  recommended_minor="${recommended_minor%%.*}"
  if [ "$major" -lt "$recommended_major" ] \
    || { [ "$major" -eq "$recommended_major" ] && [ "$minor" -lt "$recommended_minor" ]; }; then
    echo ""
    echo "WARNING: CRC/MicroShift version is below the recommended version"
    echo "  Recommended: $CRC_RECOMMENDED_VERSION or newer"
    echo "  Installed: $installed_version"
    echo "  You may encounter deployment or VM stability issues on older versions."
    echo "  Download latest CRC: https://console.redhat.com/openshift/create/local"
    echo ""
  fi

  # Reject if installed < CRC_VERSION (same logic as needs_signature_policy_relaxation)
  if [ "$major" -lt "$req_major" ] || { [ "$major" -eq "$req_major" ] && [ "$minor" -lt "$req_minor" ]; }; then
    echo ""
    echo "ERROR: CRC version too old"
    echo "  Required: $CRC_VERSION or newer"
    echo "  Installed: $installed_version"
    echo ""
    echo "MicroShift 4.22+ is required to avoid signature validation issues with the operator catalog."
    echo ""
    echo "To fix:"
    echo "  1. Delete the current cluster: aap-demo destroy"
    echo "  2. Download latest CRC: https://console.redhat.com/openshift/create/local"
    echo "  3. Install and create new cluster: aap-demo create"
    echo ""
    echo "Or override the version check: CRC_VERSION=$installed_version aap-demo deploy"
    echo ""
    return 1
  fi

  return 0
}

_verify_cluster() {
  setup_kubeconfig
  if kubectl cluster-info &>/dev/null 2>&1; then
    return 0
  fi

  # Cluster not accessible — try to recover
  local cluster_state
  cluster_state=$(infra_get_state 2>/dev/null || echo "not_created")

  if [ "$cluster_state" = "stopped" ]; then
    echo "Cluster is stopped. Starting..."
    _start_crc_cluster
    setup_kubeconfig
    if kubectl cluster-info &>/dev/null 2>&1; then
      return 0
    fi
  elif [ "$cluster_state" = "not_created" ]; then
    echo ""
    echo "No cluster found."
    echo ""
    if [ -t 0 ]; then
      printf "Create one now? [Y/n]: "
      read -t 15 -r _create_choice || true
      if [ -z "$_create_choice" ] || [[ "$_create_choice" =~ ^[Yy] ]]; then
        cmd_create || return 1
        setup_kubeconfig
        if kubectl cluster-info &>/dev/null 2>&1; then
          return 0
        fi
      fi
    else
      echo "  Run: aap-demo create"
    fi
  fi

  echo ""
  echo "ERROR: Cluster is not accessible"
  echo "  Run: aap-demo create   # Create a new cluster"
  echo "  Run: crc start    # Start a stopped cluster"
  echo "  Run: aap-demo status   # Check cluster status"
  return 1
}

# Wait for MicroShift's OVN components before starting OLM/AAP installation.
# The Kubernetes API can be reachable while the node CNI is still unhealthy,
# which leaves newly-created operator pods stuck in ContainerCreating.
_wait_for_ovn_ready() {
  local ovn_namespace="openshift-ovn-kubernetes"
  local timeout="${AAP_OVN_TIMEOUT:-180}"
  local interval=5
  local elapsed=0
  local node_desired node_ready master_desired master_ready
  local master_required=true

  if ! kubectl get namespace "$ovn_namespace" &>/dev/null; then
    echo ""
    echo "ERROR: OVN namespace '$ovn_namespace' was not found"
    echo "  The cluster network is not ready for AAP deployment."
    return 1
  fi

  echo "Waiting for OVN networking to become ready..."
  if ! kubectl get daemonset ovnkube-master -n "$ovn_namespace" >/dev/null 2>&1; then
    master_required=false
  fi

  while [ "$elapsed" -lt "$timeout" ]; do
    node_desired=$(kubectl get daemonset ovnkube-node -n "$ovn_namespace" \
      -o jsonpath='{.status.desiredNumberScheduled}' 2>/dev/null || echo "")
    node_ready=$(kubectl get daemonset ovnkube-node -n "$ovn_namespace" \
      -o jsonpath='{.status.numberReady}' 2>/dev/null || echo "")
    if [ "$master_required" = true ]; then
      master_desired=$(kubectl get daemonset ovnkube-master -n "$ovn_namespace" \
        -o jsonpath='{.status.desiredNumberScheduled}' 2>/dev/null || echo "")
      master_ready=$(kubectl get daemonset ovnkube-master -n "$ovn_namespace" \
        -o jsonpath='{.status.numberReady}' 2>/dev/null || echo "")
    else
      master_desired="0"
      master_ready="0"
    fi

    if [ "$node_desired" -gt 0 ] 2>/dev/null \
      && [ "$node_ready" -eq "$node_desired" ] 2>/dev/null \
      && { [ "$master_required" = false ] \
        || { [ "$master_desired" -gt 0 ] 2>/dev/null \
          && [ "$master_ready" -eq "$master_desired" ] 2>/dev/null; }; }; then
      echo "  ✓ OVN networking is ready"
      return 0
    fi

    printf "  Waiting for OVN... node %s/%s, master %s/%s (%ss/%ss)\n" \
      "${node_ready:-0}" "${node_desired:-0}" \
      "${master_ready:-0}" "${master_desired:-0}" "$elapsed" "$timeout"
    sleep "$interval"
    elapsed=$((elapsed + interval))
  done

  echo ""
  echo "ERROR: OVN networking was not ready after ${timeout}s"
  echo "  Check: kubectl get pods -n ${ovn_namespace} -o wide"
  echo "  Check: kubectl get events -n ${ovn_namespace} --sort-by=.lastTimestamp"
  kubectl get daemonset ovnkube-node ovnkube-master -n "$ovn_namespace" 2>/dev/null || true
  kubectl get pods -n "$ovn_namespace" -o wide 2>/dev/null || true
  return 1
}

cmd_clean() {
  setup_kubeconfig
  _clean_operator
}

_clean_operator() {
  local ns="${NAMESPACE:-aap-operator}"

  echo ""
  printf "\033[1maap-demo clean\033[0m - Removing AAP operator deployment...\n"
  echo ""

  echo "WARNING: AAP CLEANUP - DESTRUCTIVE OPERATION!"
  echo ""
  _show_cluster_info
  echo ""

  local _aap_count
  _aap_count=$(kubectl get aap -n "$ns" --no-headers --request-timeout=2s 2>/dev/null | wc -l | tr -d ' ')
  if [ "${_aap_count:-0}" -gt 0 ] 2>/dev/null; then
    echo "  AAP resources that will be DELETED:"
    kubectl get aap -n "$ns" --no-headers --request-timeout=2s 2>/dev/null | awk '{print "    - " $1}'
    echo ""
  fi

  echo "This will DELETE the namespace '$ns' and all resources within it!"
  echo ""

  if [ "${QUIET:-false}" != "true" ]; then
    echo "Press Ctrl+C to cancel, or press Enter to continue immediately..."
    echo "Auto-continuing in 10 seconds..."
    read -t 10 -r || true
    echo ""
  fi

  if kubectl get namespace "$ns" >/dev/null 2>&1; then
    # Clean up OLM resources created by operator-sdk run bundle
    if command -v operator-sdk &>/dev/null; then
      echo "  Cleaning up OLM resources..."
      operator-sdk cleanup ansible-automation-platform-operator -n "$ns" 2>/dev/null || true
      # Ensure OLM operators weren't scaled down by cleanup
      kubectl scale deploy catalog-operator olm-operator -n olm --replicas=1 2>/dev/null || true
    fi

    # Remove ownerReferences from child CRs to prevent cascade deletion deadlock
    # (blockOwnerDeletion: true causes namespace termination to hang)
    for aap_cr in $(kubectl get aap -n "$ns" --no-headers -o name 2>/dev/null); do
      echo "  Removing owner references from children..."
      kubectl patch "$aap_cr" -n "$ns" --type merge -p '{"spec":{"remove_owner_references_from_children": true}}' 2>/dev/null || true
      # Give the operator a moment to reconcile and strip ownerRefs
      sleep 3
      echo "  Deleting AAP CR..."
      kubectl delete "$aap_cr" -n "$ns" --timeout=30s 2>/dev/null || true
    done

    echo "Deleting namespace $ns..."
    kubectl delete namespace "$ns" --timeout=60s 2>/dev/null || true
    echo "✓ AAP operator deployment removed"

    # Prune unused container images on cluster VM to reclaim disk space
    _prune_unused_images
  else
    echo "Namespace $ns not found - nothing to clean"
  fi
}

cmd_storage() {
  local requested_disk="${1:-}"
  local requested_pv="${2:-}"
  # shellcheck source=includes/crc-storage.sh
  source "${SCRIPT_DIR}/includes/crc-storage.sh"

  if [ "$#" -gt 2 ]; then
    printf "Usage: aap-demo storage [DISK_GB] [PV_GB]\n" >&2
    exit 1
  fi

  aap_demo_resolve_crc_storage
  local current_disk="$CRC_DISK"
  local current_pv="$CRC_PV_SIZE"

  if [ -z "$requested_disk" ]; then
    aap_demo_print_crc_storage "$current_disk" "$current_pv"
    aap_demo_note_crc_storage_limits "$current_disk"
    aap_demo_note_existing_crc_disk || true
    if [ "${QUIET:-false}" = "true" ] || ! aap_demo_resource_prompt_enabled; then
      return 0
    fi
    echo ""
    echo "Enter a new size, or press Enter to keep the current value."
    if ! aap_demo_prompt_crc_storage; then
      exit 1
    fi
  else
    CRC_DISK="$requested_disk"
    if [ -n "$requested_pv" ]; then
      CRC_PV_SIZE="$requested_pv"
    fi
    if ! aap_demo_validate_crc_storage "$CRC_DISK" "$CRC_PV_SIZE"; then
      printf 'Usage: aap-demo storage DISK_GB [PV_GB]\n' >&2
      exit 1
    fi
  fi

  if ! aap_demo_apply_crc_storage_config "$CRC_DISK" "$CRC_PV_SIZE"; then
    exit 1
  fi
  aap_demo_save_crc_storage
  aap_demo_print_crc_storage "$CRC_DISK" "$CRC_PV_SIZE"
  aap_demo_note_crc_storage_limits "$CRC_DISK"
  if ! aap_demo_note_existing_crc_disk; then
    printf 'Saved. The next aap-demo create will use this size.\n'
  fi
}

cmd_config() {
  local key="${1:-}"
  local value="${2:-}"

  # Ensure config directory exists
  mkdir -p "$(dirname "$AAP_DEMO_CONFIG")"
}

cmd_version() {
  if [ "$OUTPUT_JSON" = true ]; then
    aap_demo_print_version_json
  else
    aap_demo_print_version
  fi
}

cmd_update() {
  echo ""
  printf "\033[1maap-demo update\033[0m - Pulling latest code and reinstalling...\n"
  printf "  Current:   %s\n" "$(aap_demo_version_short)"
  echo ""

  local repo_root="$SCRIPT_DIR"
  if [ ! -f "${repo_root}/aap-demo.sh" ]; then
    _err "aap-demo repo not found at ${repo_root}"
    echo "  Run from the repo directory or reinstall with ./install.sh"
    return 1
  fi

  if ! git -C "$repo_root" rev-parse --is-inside-work-tree &>/dev/null; then
    _err "Not a git repository: ${repo_root}"
    return 1
  fi

  echo "  Pulling latest code..."
  if ! git -C "$repo_root" pull; then
    _err "git pull failed"
    return 1
  fi

  echo "  Reinstalling launcher..."
  if ! bash "${repo_root}/install.sh"; then
    _err "install.sh failed"
    return 1
  fi

  echo ""
  echo "  ✓ Update complete"
  aap_demo_reload_version
  printf "  Now:       %s\n" "$(aap_demo_version_short)"
  printf "  Built:     %s\n" "$AAP_DEMO_GIT_DATE"
}

cmd_redhat_status() {
  echo ""
  printf "\033[1maap-demo redhat-status\033[0m - Checking Red Hat service status...\n"
  echo ""

  RSS_URL="https://status.redhat.com/history.rss"

  # Fetch RSS feed
  RSS_CONTENT=$(curl -s --connect-timeout 5 "$RSS_URL" 2>/dev/null)
  if [ -z "$RSS_CONTENT" ]; then
    echo "Unable to fetch status from $RSS_URL"
    exit 1
  fi

  # Parse active incidents (not Resolved/Completed)
  # Filter for registry-related issues
  echo "Active Incidents:"
  echo "================="

  # Extract items and check for active registry issues
  ACTIVE_FOUND=false
  while IFS= read -r item; do
    # Skip resolved/completed items
    if echo "$item" | grep -qi "Resolved\|Completed"; then
      continue
    fi

    # Check if it's registry-related or recent (within last 24h would need date parsing)
    if echo "$item" | grep -qi "registry\|quay\|rhsso\|login\|403\|authentication"; then
      TITLE=$(echo "$item" | sed -n 's/.*<title>\([^<]*\)<\/title>.*/\1/p' | head -1 | sed 's/&amp;/\&/g; s/&lt;/</g; s/&gt;/>/g')
      STATUS=$(echo "$item" | grep -oE "(Investigating|Identified|Monitoring|In progress|Update)" | head -1)
      LINK=$(echo "$item" | sed -n 's/.*<link>\([^<]*\)<\/link>.*/\1/p' | head -1)

      if [ -n "$TITLE" ]; then
        ACTIVE_FOUND=true
        echo ""
        printf "  \033[1;33m⚠ %s\033[0m\n" "$TITLE"
        [ -n "$STATUS" ] && echo "    Status: $STATUS"
        [ -n "$LINK" ] && echo "    Details: $LINK"
      fi
    fi
  done <<<"$(echo "$RSS_CONTENT" | tr '\n' ' ' | sed 's/<item>/\n<item>/g')"

  if [ "$ACTIVE_FOUND" = false ]; then
    printf "  \033[1;32m✓ No active registry-related incidents\033[0m\n"
  fi

  echo ""
  echo "Full status: https://status.redhat.com"
}

cmd_idle() {
  local value="${1:-}"

  # Check if AAP CR exists
  local AAP_NAME
  AAP_NAME=$(kubectl get aap -n "$NAMESPACE" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null)
  if [ -z "$AAP_NAME" ]; then
    echo "✗ No AAP instance found in namespace $NAMESPACE"
    exit 1
  fi

  local CURRENT
  CURRENT=$(kubectl get aap "$AAP_NAME" -n "$NAMESPACE" -o jsonpath='{.spec.idle_aap}' 2>/dev/null)

  # No argument: show current state
  if [ -z "$value" ]; then
    if [ "$CURRENT" = "true" ]; then
      echo "AAP '$AAP_NAME' is idle (scaled down)"
      echo "  Resume with: aap-demo idle false"
    else
      echo "AAP '$AAP_NAME' is running"
      echo "  Scale down with: aap-demo idle true"
    fi
    return 0
  fi

  case "$value" in
    true)
      if [ "$CURRENT" = "true" ]; then
        echo "AAP '$AAP_NAME' is already idle"
        return 0
      fi
      echo ""
      printf "\033[1maap-demo idle true\033[0m - Scaling down AAP deployment...\n"
      kubectl patch aap "$AAP_NAME" -n "$NAMESPACE" --type merge -p '{"spec":{"idle_aap":true}}'
      echo ""
      echo "✓ AAP '$AAP_NAME' set to idle"
      echo "  The operator will scale down all components (this may take a minute)"
      echo "  Resume with: aap-demo idle false"
      ;;
    false)
      if [ "$CURRENT" != "true" ]; then
        echo "AAP '$AAP_NAME' is already running"
        return 0
      fi
      echo ""
      printf "\033[1maap-demo idle false\033[0m - Scaling up AAP deployment...\n"
      kubectl patch aap "$AAP_NAME" -n "$NAMESPACE" --type merge -p '{"spec":{"idle_aap":false}}'
      echo ""
      echo "✓ AAP '$AAP_NAME' waking up"
      echo "  The operator will scale up all components (this may take a few minutes)"
      echo "  Monitor with: aap-demo watch"
      ;;
    *)
      echo "Usage: aap-demo idle [true|false]"
      echo "  true   Scale down all AAP components"
      echo "  false  Scale up all AAP components"
      echo "  (no arg) Show current idle state"
      exit 1
      ;;
  esac
}

cmd_must_gather() {
  echo ""
  printf "\033[1maap-demo must-gather\033[0m - Collecting diagnostic information...\n"
  echo ""

  local dest_dir="${1:-must-gather.local.$(date +%Y%m%d%H%M%S)}"
  local aap_image="registry.redhat.io/ansible-automation-platform-26/aap-must-gather-rhel9:latest"

  echo "Output directory: ${dest_dir}"
  echo ""

  mkdir -p "${dest_dir}/aap-demo"

  # Collect aap-demo specific diagnostics
  echo "Collecting aap-demo diagnostics..."
  cp "$AAP_DEMO_CONFIG" "${dest_dir}/aap-demo/config" 2>/dev/null || true
  crc status >"${dest_dir}/aap-demo/crc-status.txt" 2>&1 || true
  crc version >"${dest_dir}/aap-demo/crc-version.txt" 2>&1 || true
  kubectl get sc -o yaml >"${dest_dir}/aap-demo/storageclasses.yaml" 2>/dev/null || true
  kubectl get pvc -n "$NAMESPACE" -o yaml >"${dest_dir}/aap-demo/pvcs.yaml" 2>/dev/null || true
  kubectl get pods -n "$NAMESPACE" -o wide >"${dest_dir}/aap-demo/pods.txt" 2>/dev/null || true
  kubectl get events -n "$NAMESPACE" --sort-by='.lastTimestamp' >"${dest_dir}/aap-demo/events.txt" 2>/dev/null || true
  kubectl get aap -n "$NAMESPACE" -o yaml >"${dest_dir}/aap-demo/aap-cr.yaml" 2>/dev/null || true
  {
    echo "=== ClusterRoleBindings (SCC grants) for $NAMESPACE ==="
    kubectl get clusterrolebinding -o wide 2>/dev/null | grep -E "scc:.*(${NAMESPACE}|system:serviceaccounts:${NAMESPACE})" || echo "(none found)"
    echo ""
    echo "=== RoleBindings in $NAMESPACE ==="
    kubectl get rolebinding -n "$NAMESPACE" -o wide 2>/dev/null || echo "(none)"
  } >"${dest_dir}/aap-demo/scc-bindings.txt" 2>/dev/null || true
  kubectl get pods -n nfs-storage -o wide >"${dest_dir}/aap-demo/nfs-pods.txt" 2>/dev/null || true
  kubectl get configmap -n openshift-dns dns-default -o yaml >"${dest_dir}/aap-demo/coredns-config.yaml" 2>/dev/null || true
  echo "  ✓ aap-demo diagnostics collected"
  echo ""

  # Run AAP must-gather
  echo "Running AAP must-gather..."
  echo "  This will launch a pod to collect AAP-specific diagnostics."
  echo "  It may take several minutes to complete."
  echo ""

  oc adm must-gather \
    --image="${aap_image}" \
    --dest-dir="${dest_dir}" 2>&1 | while IFS= read -r line; do
    echo "  $line"
  done

  local exit_code=${PIPESTATUS[0]}

  echo ""
  if [ "$exit_code" -eq 0 ]; then
    echo "✓ Must-gather complete: ${dest_dir}"
  else
    echo "⚠ AAP must-gather failed (exit code: ${exit_code})"
    echo "  aap-demo diagnostics were still collected successfully."
  fi

  echo ""
  echo "Contents:"
  ls -1 "${dest_dir}" 2>/dev/null | sed 's/^/  /'
  echo ""
  echo "To share: tar czf must-gather.tar.gz ${dest_dir}"
}

cmd_capabilities() {
  # Read-only counterpart to the dashboard Capability catalog. Directory names
  # are the stable CLI identity because variants may reuse a contract name.
  python3 - "$SCRIPT_DIR" "${OUTPUT_JSON:-false}" <<'PY'
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
as_json = sys.argv[2] == "true"
try:
    catalog = json.loads((root / "config/addons-dashboard.json").read_text(encoding="utf-8"))
    configured = {item["id"]: item for item in catalog.get("addons", []) if isinstance(item, dict)}
    registry = json.loads((root / "src/aap_demo/addons/capability-registry.json").read_text(encoding="utf-8"))
    modes = registry["modes"]
    if registry.get("schema_version") != 1 or not isinstance(modes, dict):
        raise ValueError("unsupported capability registry schema")
    capability_modes = {
        identifier: mode
        for mode, identifiers in modes.items()
        if mode in {"v2-native", "v2-legacy", "legacy-only"} and isinstance(identifiers, list)
        for identifier in identifiers
        if isinstance(identifier, str)
    }
except (OSError, ValueError, TypeError) as error:
    raise SystemExit(f"ERROR: Cannot read the dashboard capability catalog: {error}")

items = []
for path in sorted((root / "addons").glob("*/scenario.json")):
    try:
        contract = json.loads(path.read_text(encoding="utf-8"))
        identifier, summary = path.parent.name, contract["summary"]
        safety = contract["safety"]
        maturity, notice = safety["maturity"], safety["notice"]
    except (OSError, ValueError, KeyError, TypeError):
        continue
    if not all(isinstance(value, str) and value for value in (identifier, summary, maturity, notice)):
        continue
    entry = configured.get(identifier, {})
    items.append({
        "id": identifier,
        "name": entry.get("name", identifier.replace("-", " ").title()),
        "category": entry.get("category", "Additional capability"),
        "command_surface": capability_modes.get(identifier, "unavailable"),
        "maturity": maturity,
        "dashboard_action": identifier in configured,
        "summary": summary,
    })
if as_json:
    print(json.dumps({"schema_version": 1, "capabilities": items}, indent=2))
else:
    print("Project capabilities (read-only; dashboard controls are separately allow-listed):")
    for item in items:
        mode = "dashboard ready" if item["dashboard_action"] else "read-only"
        print(f"  {item['id']:<28} {mode:<16} {item['command_surface']:<13} {item['maturity']:<12} {item['summary']}")
PY
}

cmd_preflight() {
  echo ""
  printf "\033[1maap-demo preflight\033[0m - Validating prerequisites and capacity...\n"
  echo ""

  local issues=0 warnings=0 tool cluster_state disk_pct catalog_status architecture
  local infra_name default_storage_class
  _preflight_pass() { printf "  \033[32m✓\033[0m %s\n" "$1"; }
  _preflight_warn() {
    printf "  \033[33m⚠\033[0m %s\n" "$1"
    warnings=$((warnings + 1))
  }
  _preflight_fail() {
    printf "  \033[31m✗\033[0m %s\n" "$1"
    issues=$((issues + 1))
  }

  echo "Tools:"
  for tool in kubectl jq python3; do
    if command -v "$tool" >/dev/null 2>&1; then
      _preflight_pass "$tool available"
    else
      _preflight_fail "$tool is required but not installed"
    fi
  done
  case "$INFRA_TYPE" in
    crc) tool=crc ;;
    minc) tool=podman ;;
    *) tool="" ;;
  esac
  if [ -n "$tool" ]; then
    if command -v "$tool" >/dev/null 2>&1; then
      _preflight_pass "$tool available for $INFRA_TYPE infrastructure"
    else
      _preflight_fail "$tool is required for $INFRA_TYPE infrastructure"
    fi
  fi
  echo ""

  echo "Host security:"
  if ! aap_demo_host_security_preflight; then
    _preflight_warn "Host security posture needs attention; component rules will not disable SELinux or firewalld."
  fi
  echo ""

  echo "Cluster:"
  infra_name=$(infra_get_name 2>/dev/null || echo "$INFRA_TYPE")
  cluster_state=$(infra_get_state 2>/dev/null || echo "unknown")
  if [ "$cluster_state" = "running" ]; then
    _preflight_pass "$infra_name running"
  else
    _preflight_fail "$infra_name is ${cluster_state}; run: aap-demo start"
  fi
  if kubectl cluster-info --request-timeout=10s >/dev/null 2>&1; then
    _preflight_pass "Kubernetes API reachable"
  else
    _preflight_fail "Kubernetes API is not reachable"
  fi

  architecture=$(kubectl get nodes -o jsonpath='{.items[0].status.nodeInfo.architecture}' \
    2>/dev/null || true)
  if [ -n "$architecture" ]; then
    _preflight_pass "Cluster architecture: $architecture"
  else
    _preflight_warn "Cluster architecture could not be detected"
  fi
  echo ""

  if [ "$issues" -eq 0 ]; then
    echo "Capacity:"
    if ! aap_demo_resource_preflight "general installation" \
      "${AAP_PREFLIGHT_MIN_CPU_M:-2000}" "${AAP_PREFLIGHT_MIN_MEMORY_MI:-4096}"; then
      _preflight_fail "Recommended resource headroom is unavailable in strict mode"
    elif [ "${AAP_RESOURCE_PREFLIGHT_SKIPPED:-false}" = true ]; then
      _preflight_warn "Resource headroom check explicitly skipped"
    elif [ "${AAP_RESOURCE_PREFLIGHT_UNAVAILABLE:-false}" = true ]; then
      _preflight_warn "Resource headroom could not be calculated"
    elif [ "${AAP_RESOURCE_PREFLIGHT_INSUFFICIENT:-false}" = true ]; then
      _preflight_warn "Resource headroom is below the recommended threshold"
    else
      _preflight_pass "Recommended resource headroom is available"
    fi
    echo ""

    echo "Storage:"
    default_storage_class=$(kubectl get sc \
      -o jsonpath='{range .items[?(@.metadata.annotations.storageclass\.kubernetes\.io/is-default-class=="true")]}{.metadata.name}{"\n"}{end}' \
      2>/dev/null | head -1)
    if [ -n "$default_storage_class" ]; then
      _preflight_pass "Default StorageClass available: $default_storage_class"
    else
      _preflight_fail "No default writable StorageClass found"
    fi
    if kubectl get sc nfs-local-rwx >/dev/null 2>&1; then
      _preflight_pass "RWX StorageClass available"
    else
      _preflight_warn "nfs-local-rwx is unavailable; Automation Hub file storage may remain pending"
    fi

    disk_pct=$(aap_demo_vm_disk_usage_pct 2>/dev/null || true)
    if [ -z "$disk_pct" ]; then
      _preflight_warn "VM disk usage could not be determined"
    elif [ "$disk_pct" -ge 95 ]; then
      _preflight_fail "VM disk is ${disk_pct}% full"
    elif [ "$disk_pct" -ge 80 ]; then
      _preflight_warn "VM disk is ${disk_pct}% full; prune images before a large deployment"
    else
      _preflight_pass "VM disk usage: ${disk_pct}%"
    fi
    echo ""

    echo "Operator catalog:"
    if kubectl get catalogsource redhat-operators -n "$NAMESPACE" >/dev/null 2>&1; then
      catalog_status=$(kubectl get catalogsource redhat-operators -n "$NAMESPACE" \
        -o jsonpath='{.status.connectionState.lastObservedState}' 2>/dev/null || true)
      if [ "$catalog_status" = "READY" ]; then
        _preflight_pass "AAP CatalogSource ready"
      else
        _preflight_warn "AAP CatalogSource state: ${catalog_status:-unknown}"
      fi
    else
      _preflight_warn "AAP CatalogSource not installed yet"
    fi
    echo ""
  fi

  if [ "$issues" -gt 0 ]; then
    printf "\033[31mPreflight failed: %d issue(s), %d warning(s)\033[0m\n" \
      "$issues" "$warnings"
    return 1
  fi
  if [ "$warnings" -gt 0 ]; then
    printf "\033[33mPreflight passed with %d warning(s)\033[0m\n" "$warnings"
  else
    printf "\033[32mPreflight passed\033[0m\n"
  fi
}

# cmd_diagnose moved to includes/cmd-status.sh

cmd_ssh() {
  # Ensure infra backend is loaded to set CRC_SSH_KEY
  _infra_ensure_backend 2>/dev/null || true
  if [ -z "$CRC_SSH_KEY" ]; then
    _err "No CRC SSH key found. Is OpenShift Local running?"
    return 1
  fi
  exec ssh -p 2222 -i "$CRC_SSH_KEY" -o StrictHostKeyChecking=accept-new core@127.0.0.1
}

cmd_kubeconfig() {
  echo ""
  printf "\033[1maap-demo kubeconfig\033[0m - Syncing local aap-demo kubeconfig...\n"
  echo ""

  # Temp file tracking for cleanup
  TEMP_FILES=()
  cleanup_temp_files() {
    for f in "${TEMP_FILES[@]}"; do
      rm -f "$f" 2>/dev/null
    done
  }
  trap cleanup_temp_files EXIT

  # Check cluster is reachable
  local cluster_name
  cluster_name=$(infra_get_name 2>/dev/null || echo "")
  if [ -z "$cluster_name" ]; then
    echo "  ERROR: Cluster not running"
    echo "         Run 'aap-demo create' first"
    exit 1
  fi

  # Extract kubeconfig with validation
  echo "  Extracting kubeconfig from ${cluster_name}..."
  mkdir -p "$AAP_DEMO_DIR"
  TEMP_KUBECONFIG=$(mktemp)
  TEMP_FILES+=("$TEMP_KUBECONFIG")
  chmod 600 "$TEMP_KUBECONFIG"

  if ! infra_get_kubeconfig "$TEMP_KUBECONFIG" 2>/dev/null; then
    echo "  ERROR: Failed to extract kubeconfig"
    echo "         OpenShift Local may still be initializing. Wait and retry."
    exit 1
  fi

  # Validate extracted kubeconfig
  if ! KUBECONFIG="$TEMP_KUBECONFIG" kubectl config view >/dev/null 2>&1; then
    echo "  ERROR: Extracted kubeconfig is invalid"
    echo "         OpenShift Local may still be initializing. Wait and retry."
    exit 1
  fi

  # Rename context/cluster/user to unique names before saving
  # OpenShift Local defaults to generic names (microshift, user) that collide
  local ctx_name="aap-demo"
  KUBECONFIG="$TEMP_KUBECONFIG" kubectl config rename-context microshift "$ctx_name" >/dev/null 2>&1 || true
  KUBECONFIG="$TEMP_KUBECONFIG" kubectl config set-context "$ctx_name" --cluster="$ctx_name" --user="$ctx_name" >/dev/null 2>&1 || true
  # Rename cluster entry
  local server
  server=$(KUBECONFIG="$TEMP_KUBECONFIG" kubectl config view -o jsonpath='{.clusters[0].cluster.server}' 2>/dev/null)
  KUBECONFIG="$TEMP_KUBECONFIG" kubectl config set-cluster "$ctx_name" --server="$server" --insecure-skip-tls-verify=true >/dev/null 2>&1
  KUBECONFIG="$TEMP_KUBECONFIG" kubectl config unset clusters.microshift >/dev/null 2>&1 || true
  # Copy user credentials to new name
  local client_cert client_key
  client_cert=$(KUBECONFIG="$TEMP_KUBECONFIG" kubectl config view --raw -o jsonpath='{.users[?(@.name=="user")].user.client-certificate-data}' 2>/dev/null)
  client_key=$(KUBECONFIG="$TEMP_KUBECONFIG" kubectl config view --raw -o jsonpath='{.users[?(@.name=="user")].user.client-key-data}' 2>/dev/null)
  if [ -n "$client_cert" ]; then
    local cert_tmp key_tmp
    cert_tmp=$(mktemp) || {
      echo "  ERROR: Failed to create temporary file for client certificate" >&2
      exit 1
    }
    key_tmp=$(mktemp) || {
      rm -f "$cert_tmp"
      echo "  ERROR: Failed to create temporary file for client key" >&2
      exit 1
    }
    TEMP_FILES+=("$cert_tmp" "$key_tmp")
    if ! printf '%s' "$client_cert" | base64 -d >"$cert_tmp" \
      || ! printf '%s' "$client_key" | base64 -d >"$key_tmp"; then
      echo "  ERROR: Failed to decode kubeconfig client credentials"
      exit 1
    fi
    KUBECONFIG="$TEMP_KUBECONFIG" kubectl config set-credentials "$ctx_name" \
      --client-certificate="$cert_tmp" \
      --client-key="$key_tmp" \
      --embed-certs=true >/dev/null 2>&1
    rm -f "$cert_tmp" "$key_tmp"
    TEMP_FILES=("$TEMP_KUBECONFIG")
    KUBECONFIG="$TEMP_KUBECONFIG" kubectl config unset users.user >/dev/null 2>&1 || true
  fi
  KUBECONFIG="$TEMP_KUBECONFIG" kubectl config use-context "$ctx_name" >/dev/null 2>&1

  mv "$TEMP_KUBECONFIG" "$AAP_DEMO_KUBECONFIG"
  TEMP_FILES=() # Clear since file was moved successfully
  chmod 600 "$AAP_DEMO_KUBECONFIG"
  echo "  ✓ Saved to $AAP_DEMO_KUBECONFIG"
  export KUBECONFIG="$AAP_DEMO_KUBECONFIG"

  trap - EXIT
  echo ""
  echo "  kubectl now connects to OpenShift Local cluster."
  echo "  Context: $ctx_name"
  echo "  export KUBECONFIG=$AAP_DEMO_KUBECONFIG"
}

# _show_fleet_status moved to includes/cmd-status.sh

# cmd_status moved to includes/cmd-status.sh

cmd_status_json() {
  local cluster_state inventory operation
  cluster_state=$(infra_get_state 2>/dev/null || echo "not_created")
  if [ "$cluster_state" = running ]; then
    if ! setup_kubeconfig >/dev/null; then
      echo "ERROR: Could not configure Kubernetes access for JSON status" >&2
      return 1
    fi
  fi
  inventory=$(aap_demo_collect_system_inventory omit) || return 1
  operation=$(aap_demo_operation_state_json) || return 1
  jq --argjson operation "$operation" '. + {operation: $operation}' <<<"$inventory"
}

# A deliberately conservative summary of local status. It never launches jobs,
# validates external credentials, or changes demo configuration.
cmd_readiness() {
  local cluster_state addons addons_json generated_at report

  cluster_state=$(infra_get_state 2>/dev/null || echo "not_created")
  addons=$(_addons_list 2>/dev/null || true)
  addons_json=$(jq -Rsc '[scan("\\S+")]' <<<"$addons") || return 1
  generated_at=$(date -u '+%Y-%m-%dT%H:%M:%SZ') || return 1
  report=$(jq -nc '
    def check($id; $title; $state; $detail; $next):
      {id: $id, title: $title, state: $state, detail: $detail, next: $next};
    ([
      check("cluster"; "Local cluster";
        (if $cluster_state == "running" then "ready" else "blocked" end);
        (if $cluster_state == "running"
         then "Running; local status observation is available."
         else "The local cluster is not running."
         end);
        (if $cluster_state == "not_created" then "aap-demo create" else "aap-demo start" end))
    ] + [ $addons[] |
      check(("addon-" + .); .; "configured";
        "Listed as enabled; runtime qualification may still be required.";
        "aap-demo check-integrations")
    ]) as $checks |
    {
      schema_version: 1,
      generated_at: $generated_at,
      observation: {
        collector: "aap-demo readiness",
        cache: "none",
        checked: ["local cluster state", "saved add-on configuration"],
        not_checked: [
          "Kubernetes or AAP resource health",
          "external credentials or services",
          "integration checks or scenario jobs"
        ]
      },
      checks: $checks,
      summary: {
        ready: ($checks | map(select(.state == "ready")) | length),
        configured: ($checks | map(select(.state == "configured")) | length),
        blocked: ($checks | map(select(.state == "blocked")) | length)
      }
    }
  ' --arg cluster_state "$cluster_state" --arg generated_at "$generated_at" --argjson addons "$addons_json") || return 1

  if [ "$OUTPUT_JSON" = true ]; then
    jq . <<<"$report"
  else
    printf '%s\n' 'Demo readiness (non-destructive observation)'
    jq -r '"Observed: \(.generated_at) (local state; no cache)"' <<<"$report"
    jq -r '.checks[] | "  [\(.state | ascii_upcase)] \(.title): \(.detail)\n    Next: \(.next)"' <<<"$report"
    printf '%s\n' '  Note: configured status does not prove external credentials, jobs, or end-to-end scenario execution.'
  fi
}

cmd_system_info() {
  local cluster_state secret_mode="redact" format="markdown" output
  cluster_state=$(infra_get_state 2>/dev/null || echo "not_created")
  if [ "$cluster_state" = running ]; then
    if ! setup_kubeconfig >/dev/null; then
      echo "ERROR: Could not configure Kubernetes access for system information" >&2
      return 1
    fi
  fi

  [ "$REDACT" = true ] && secret_mode="redact"
  [ "$OUTPUT_JSON" = true ] && format="json"

  if [ -n "$SYSTEM_INFO_OUTPUT" ]; then
    output="$SYSTEM_INFO_OUTPUT"
  elif [ "$OUTPUT_JSON" = true ] || [ "$REDACT" = true ]; then
    output="-"
  else
    output="${AAP_DEMO_SYSTEM_INFO_FILE:-${SCRIPT_DIR}/docs/aap-demo-system-info.md}"
  fi
  aap_demo_generate_system_info "$secret_mode" "$format" "$output"
}

cmd_redeploy() {
  # Ensure cluster is accessible (auto-create if needed)
  _verify_cluster || exit 1

  _clean_operator

  # Small pause
  sleep 2

  # Deploy fresh
  echo ""
  echo "Redeploying AAP..."
  echo ""

  deploy_latest || return 1
  aap_demo_generate_system_info redact
}

cmd_redeploy-all() {
  local saved_addons
  saved_addons=$(_addons_list)
  aap_demo_validate_redeploy_addon_capacity "$saved_addons" || return 1

  # Destroy existing cluster (warning shown by cmd_destroy)
  cmd_destroy || return 1
  # cmd_destroy removes addon state as resources are deleted. Restore the
  # original selection immediately so partial failures remain retryable.
  aap_demo_preserve_addon_selection "$saved_addons"

  # Small pause
  sleep 2

  # Run full deploy flow (creates cluster, setup, deploy)
  cmd_deploy || return 1

  # Addon names survive cluster deletion in ~/.aap-demo/config, but their
  # Kubernetes resources do not. Reinstall them and restore integrations.
  aap_demo_restore_addons "$saved_addons" || return 1
  aap_demo_generate_system_info redact
}

_remove_temp_swap() {
  [ "$(uname -s)" = "Linux" ] || return 0

  if [ ! -f "${SCRIPT_DIR}/includes/temp-swap.sh" ]; then
    return 0
  fi

  # shellcheck source=includes/temp-swap.sh
  source "${SCRIPT_DIR}/includes/temp-swap.sh"
  echo ""
  echo "Removing temp swap..."
  if aap_demo_temp_swap_disable; then
    return 0
  fi
  echo "  ⚠ Temp swap removal failed (sudo may be required)"
  echo "    Run: ${SCRIPT_DIR}/scripts/enable-temp-swap.sh disable"
  return 1
}
_maybe_save_local_cache_before_destroy() {
  if [ "${_DESTROY_SKIP_CACHE:-false}" = "true" ]; then
    echo "Skipping local image cache save and validation (--skip-cache)"
    return 0
  fi

  # Cache saving is intentionally opt-in: a full AAP image cache can use tens
  # of gigabytes and may take a while to create.
  if [ "${QUIET:-false}" = "true" ] || [ ! -t 0 ]; then
    return 0
  fi

  printf "Cache container images locally before destroying the cluster? [y/N]: "
  local _cache_choice=""
  read -r _cache_choice </dev/tty || _cache_choice=""
  case "${_cache_choice:-n}" in
    [yY]*)
      echo ""
      echo "The next deploy can reuse these cached containers instead of downloading them again."
      echo "Saving container images for the next deployment..."
      if ! bash "${SCRIPT_DIR}/addons/local-cache/deploy.sh" save; then
        echo "⚠ Could not save the local image cache — continuing with cluster deletion"
      elif ! bash "${SCRIPT_DIR}/addons/local-cache/deploy.sh" validate; then
        echo "⚠ Local image cache validation failed — continuing with cluster deletion"
      fi
      ;;
    *)
      echo ""
      ;;
  esac
}

_crc_wait_for_stopped() {
  local timeout="${1:-30}"
  local elapsed=0
  local interval=2
  local status_line state

  while [ "$elapsed" -lt "$timeout" ]; do
    status_line=$(crc status 2>/dev/null | awk -F: '/^[[:space:]]*CRC VM:/ {print $2; exit}' || true)
    state=$(printf '%s' "$status_line" | xargs 2>/dev/null || true)
    case "$state" in
      Stopped) return 0 ;;
      "") sleep "$interval" ;;
      *) sleep "$interval" ;;
    esac
    elapsed=$((elapsed + interval))
  done
  return 1
}

_crc_vm_state() {
  local status_line
  status_line=$(crc status 2>/dev/null | awk -F: '/^[[:space:]]*CRC VM:/ {print $2; exit}' || true)
  printf '%s' "$status_line" | xargs 2>/dev/null || true
}

_crc_stop_if_needed() {
  local state
  state="$(_crc_vm_state)"
  case "$state" in
    Running | Starting | Stopping)
      echo "Stopping CRC cluster before delete..."
      crc stop >/dev/null 2>&1 || true
      _crc_wait_for_stopped 60 || sleep 5
      ;;
  esac
}

_crc_delete_cluster() {
  local output
  _crc_stop_if_needed

  if output=$(crc delete -f 2>&1); then
    return 0
  fi

  if echo "$output" | grep -qi 'invalid state for action'; then
    echo "CRC delete reported an invalid VM state - stopping CRC and retrying..."
    crc stop >/dev/null 2>&1 || true
    _crc_wait_for_stopped 60 || sleep 5
    if output=$(crc delete -f 2>&1); then
      return 0
    fi
  fi

  if output=$(crc delete 2>&1); then
    return 0
  fi

  if echo "$output" | grep -qi 'invalid state for action'; then
    echo "CRC delete still reports an invalid VM state - running crc cleanup..."
    if output=$(crc cleanup 2>&1); then
      return 0
    fi
  fi

  [ -z "$output" ] || echo "$output"
  echo "Manual recovery: run 'crc cleanup' from an elevated PowerShell, then retry 'aap-demo create'."
  return 1
}

cmd_destroy() {
  _maybe_save_local_cache_before_destroy
  local _cache_status=$?
  [ "$_cache_status" -eq 0 ] || return "$_cache_status"
  echo ""
  printf "\033[1maap-demo destroy\033[0m - Deleting CRC cluster...\n"
  echo ""
  echo "✗  WARNING: This will DELETE the entire CRC cluster!"
  echo ""
  echo "  • All cluster data will be PERMANENTLY DESTROYED"
  echo "  • All PVC storage will be LOST"
  echo "  • All deployed applications will be removed"
  if [ "$(uname -s)" = "Linux" ]; then
    echo "  • Temp swap file (if any) will be removed"
  fi
  echo "  • You will need to redeploy AAP from scratch"
  echo ""
  if [ "${QUIET:-false}" != "true" ]; then
    echo "Press Ctrl+C to cancel, or press Enter to continue..."
    echo "Auto-continuing in 10 seconds..."
    read -t 10 -r || true
    echo ""
  fi
  if ! persistent_crio_store_detach; then
    echo "✗ Persistent CRI-O image storage could not be detached — refusing to delete the cluster"
    return 1
  fi

  # Clean up fleet nodes before destroying cluster (addon)
  if [ -d "${AAP_DEMO_DIR:-$HOME/.aap-demo}/fleet" ] && [ -f "${SCRIPT_DIR}/addons/fleet/fleet.sh" ]; then
    source "${SCRIPT_DIR}/addons/fleet/fleet.sh"
    fleet_destroy_all
  fi
  if _crc_delete_cluster; then
    podman system connection remove aap-demo 2>/dev/null || true
    _addons_save ""
    echo "✓ CRC cluster deleted"
    if [ "${_DESTROY_RESET:-false}" = "true" ]; then
      rm -f "$AAP_DEMO_CONFIG"
      echo "✓ Config reset — next 'aap-demo create' will start fresh"
    fi
  else
    echo "✗ CRC delete failed — config preserved"
  fi
  _remove_temp_swap || true
}

cmd_stop() {
  echo ""
  printf "\033[1maap-demo stop\033[0m - Stopping CRC cluster...\n"

  # Stop Fleet VMs while preserving their overlay disks for restart.
  if [ -d "${AAP_DEMO_DIR:-$HOME/.aap-demo}/fleet" ] && [ -f "${SCRIPT_DIR}/addons/fleet/fleet.sh" ]; then
    source "${SCRIPT_DIR}/addons/fleet/fleet.sh"
    fleet_stop_all
    echo "  (Restart preserved Fleet nodes with: aap-demo fleet start)"
  fi

  if ! crc stop; then
    _err "Failed to stop the CRC cluster"
    return 1
  fi
  echo "✓ CRC cluster stopped"
  echo "To restart: aap-demo start"
}

cmd_start() {
  local crc_create_script="${AAP_DEMO_CRC_CREATE_SCRIPT:-${SCRIPT_DIR}/includes/crc-create.sh}"
  local addons tool
  local AAP_START_TIMEOUT="${AAP_START_TIMEOUT:-600}"
  if ! [[ "$AAP_START_TIMEOUT" =~ ^[1-9][0-9]*$ ]]; then
    _err "AAP_START_TIMEOUT must be a positive number of seconds"
    return 1
  fi
  for tool in kubectl jq curl; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      _err "Required tool not found: $tool"
      return 1
    fi
  done
  addons=$(_addons_list) || return 1
  echo ""
  printf "\033[1maap-demo start\033[0m - Resuming the configured demo...\n"
  _start_crc_cluster || return 1
  setup_kubeconfig
  aap_demo_start_storage || return 1
  aap_demo_start_wait "Kubernetes API" aap_demo_start_api_ready || return 1
  kubectl wait --for=condition=Ready nodes --all --timeout="${AAP_START_TIMEOUT}s" || return 1

  # Re-apply CoreDNS config (fixes DNS after restarts)
  if [ -f "$crc_create_script" ]; then
    if ! AAP_DEMO_CONFIGURE_COREDNS_ONLY=1 bash -c '
      source "$1"
      configure_coredns
    ' bash "$crc_create_script"; then
      _err "Failed to restore CoreDNS after cluster start"
      return 1
    fi
  else
    _err "CoreDNS recovery script not found: $crc_create_script"
    return 1
  fi

  _recover_aap_catalog_after_start || return 1
  aap_demo_resume_demo "$addons" || return 1

  echo "✓ Demo ready"
  echo ""
  cmd_status
  echo ""
  printf 'For kubectl in this terminal: export KUBECONFIG="%s"\n' "$KUBECONFIG"
}

_recover_aap_catalog_after_start() {
  local catalog_namespace="${NAMESPACE:-aap-operator}"
  local catalog_name="redhat-operators"
  local catalog_status catalog_operator_namespace candidate

  if ! kubectl get catalogsource "$catalog_name" -n "$catalog_namespace" &>/dev/null; then
    return 0
  fi

  catalog_status=$(kubectl get catalogsource "$catalog_name" -n "$catalog_namespace" \
    -o jsonpath='{.status.connectionState.lastObservedState}' 2>/dev/null || echo "")
  if [ "$catalog_status" = "READY" ]; then
    echo "✓ AAP operator catalog ready"
    return 0
  fi

  echo "Waiting for AAP operator catalog to recover after restart..."
  # shellcheck source=includes/olm-catalog-signature.sh
  source "${SCRIPT_DIR}/includes/olm-catalog-signature.sh"

  # A ready catalog pod with a non-ready CatalogSource indicates stale OLM
  # connection state after a forced VM stop. MicroShift's OLM controller is in
  # "olm", while full OpenShift keeps it in
  # "openshift-operator-lifecycle-manager". Detect the deployed controller so
  # boot recovery works with either CRC preset.
  if catalog_pod_is_ready "$catalog_namespace" "$catalog_name"; then
    for candidate in olm openshift-operator-lifecycle-manager; do
      if kubectl get deployment catalog-operator -n "$candidate" &>/dev/null; then
        catalog_operator_namespace="$candidate"
        break
      fi
    done
    if [ -z "$catalog_operator_namespace" ]; then
      echo "ERROR: Could not find the OLM catalog operator deployment." >&2
      return 1
    fi
    echo "  Restarting OLM catalog operator to refresh the catalog connection..."
    kubectl rollout restart deployment/catalog-operator -n "$catalog_operator_namespace" >/dev/null \
      || {
        echo "ERROR: Failed to restart the OLM catalog operator." >&2
        return 1
      }
    aap_demo_wait_deployment "$catalog_operator_namespace" catalog-operator 5m >/dev/null || return 1
  fi

  if ! AAP_CATALOG_TIMEOUT="${AAP_START_CATALOG_TIMEOUT:-600}" \
    wait_for_catalog_ready "$catalog_namespace" "$catalog_name"; then
    echo "ERROR: AAP operator catalog did not recover after cluster start." >&2
    echo "  Check: kubectl get catalogsource $catalog_name -n $catalog_namespace" >&2
    return 1
  fi
  echo "✓ AAP operator catalog ready"
}

# Wait for the CRC VM SSH forward (port 2222) to accept connections. crc start
# returns once MicroShift is up, but the daemon's vsock forward can lag; boot
# recovery must not treat the transient gap as a down cluster.
_aap_demo_wait_crc_ssh() {
  local attempt
  for attempt in $(seq 1 20); do
    if infra_exec_cmd true 2>/dev/null; then
      return 0
    fi
    sleep 3
  done
  return 1
}

_aap_demo_crc_start_from_config() {
  local cpus memory configured
  local -a args=()

  # CRC does not reliably reapply stored resource configuration to an existing
  # libvirt domain on every version. Pass valid stored values explicitly at
  # startup so an approved resize is observable in the actual VM hardware.
  configured=$(crc config get cpus 2>/dev/null || true)
  cpus=$(awk -F ':' '$1 ~ /^[[:space:]]*cpus[[:space:]]*$/ {gsub(/[[:space:]]/, "", $2); print $2; exit}' <<<"$configured")
  configured=$(crc config get memory 2>/dev/null || true)
  memory=$(awk -F ':' '$1 ~ /^[[:space:]]*memory[[:space:]]*$/ {gsub(/[[:space:]]/, "", $2); print $2; exit}' <<<"$configured")
  [[ "$cpus" =~ ^[1-9][0-9]*$ ]] && args+=(--cpus "$cpus")
  [[ "$memory" =~ ^[1-9][0-9]*$ ]] && args+=(--memory "$memory")

  crc start "${args[@]}"
}

_start_crc_cluster() {
  local crc_start_rc=0
  # crc start on an already-running VM restarts the CRC daemon, which can drop
  # the vsock SSH forward (port 2222) and leave the VM unreachable. When the VM
  # is already running and SSH answers, reuse it instead of restarting.
  if [ "$(crc status 2>/dev/null | awk -F': *' '/^CRC VM:/ {print $2}')" = "Running" ] \
    && _aap_demo_wait_crc_ssh; then
    echo "✓ CRC VM is already running and reachable; skipping crc start"
  elif [ "${AAP_DEMO_SERVICE_INTERNAL:-}" = 1 ]; then
    # CRC prints administrator credentials as part of a successful startup
    # banner. The boot-recovery runner writes stdout/stderr to the persistent
    # system journal, so do not copy that banner (or an error that might include
    # it) into a privileged log. The normal interactive path remains verbose.
    _aap_demo_crc_start_from_config >/dev/null 2>&1 || crc_start_rc=$?
    if [ "$crc_start_rc" -ne 0 ]; then
      _err "CRC start failed during managed boot recovery; run 'aap-demo status' after login, then retry 'aap-demo service install'."
      return "$crc_start_rc"
    fi
    echo "✓ CRC start requested by managed boot recovery"
  elif ! _aap_demo_crc_start_from_config; then
    _err "Failed to start the CRC cluster"
    return 1
  fi
  persistent_crio_store_prepare_or_fallback || return 1
  if [ -f /etc/resolver/testing ]; then
    sudo rm -f /etc/resolver/testing
  fi
}

_aap_demo_enable_grafana_observability() {
  # Grafana is the retained, local observability foundation for every create
  # profile. A rerun reconciles the existing VM rather than replacing it.
  local attempt
  for attempt in 1 2; do
    if cmd_enable grafana; then
      return 0
    fi
    if [ "$attempt" -lt 2 ]; then
      echo "  Grafana did not start (attempt ${attempt}/2); retrying in 5s..." >&2
      sleep 5
    fi
  done
  _reports_capture_notification "Grafana observability needs attention" \
    "The required retained local Grafana service could not start after automatic retries. The requested workflow continued so completed components remain available. Review local KVM/libvirt, storage, and the retained Grafana output, then retry: aap-demo enable grafana. No external telemetry source, credentials, or data routing was added automatically." \
    >/dev/null || echo "WARNING: Could not route the Grafana observability notice to the Local Capture Mailbox" >&2
  return 75
}

_aap_demo_require_grafana_observability() {
  if _aap_demo_enable_grafana_observability; then
    return 0
  fi
  echo "⚠ Grafana observability was deferred after automatic retries; see Project notifications and retry: aap-demo enable grafana" >&2
  return 0
}

cmd_create() {
  # Show notice (skip if already shown or quiet mode)
  if [ "$QUIET" != "true" ] && [ "${AAP_DEMO_NOTICE_SHOWN:-}" != "1" ]; then
    bash "${SCRIPT_DIR}/includes/aap-demo-notice.sh" || true
    AAP_DEMO_NOTICE_SHOWN=1
  fi

  if ! bash "${SCRIPT_DIR}/includes/crc-create.sh"; then
    _err "OpenShift Local cluster creation failed"
    exit 1
  fi

  persistent_crio_store_prepare_or_fallback

  install_ingress_ca_trust
  setup_kubeconfig
  if [ "${AAP_DEMO_GRAFANA_WORKFLOW_MANAGED:-false}" != true ]; then
    _aap_demo_require_grafana_observability
  fi
}

# Every create profile records the invoking user's exact scope before the first
# state-changing phase. The consent is durable, non-secret metadata in the
# encrypted Vault; it is not a global bypass. CRC-backed profiles also verify
# that their existing Vault-backed pull secret is ready before CRC starts.
_aap_demo_create_scenario_intake() {
  local feature notice pull_secret
  if [ "${ESD_CREATE:-false}" = true ]; then
    feature=esd-local-create
    notice="Creates the local ESD foundation (AAP, local Gitea, Satellite, and supporting demo services). Known approvals and Vault-backed prerequisites are collected before workflow phases. No remote RHIS target or target credential is used."
  elif [ "${SATELLITE_ONLY:-false}" = true ]; then
    feature=satellite-local-create
    notice="Creates or reuses the managed local Satellite lab. Its required manifest consent and prerequisites are collected before the builder starts."
  elif [ "${FULL_DEMO:-false}" = true ]; then
    feature=full-demo-local-create
    notice="Creates the selected local AAP demo profile. Known approvals and Vault-backed prerequisites are collected before workflow phases."
  else
    feature=local-create
    notice="Creates the local OpenShift foundation. The required pull secret must already be available from the encrypted Vault or an explicit local import path."
  fi
  aap_demo_feature_gate "$feature" guarded "$notice" || return 1
  if [ "${ESD_CREATE:-false}" = true ]; then
    # Establish the RHIS dashboard identity before the first create phase, then
    # collect (or reuse) the exact short-lived local-only approval it renders.
    # This is safe metadata only; it does not authorize a container pull,
    # remote target, credential use, or any other external action.
    _fleet_delegate_v2 scenario record --scenario rhis --yes || return 1
    if ! _fleet_delegate_v2 scenario approval-status --roadmap-id RM-AUTO-01 \
      --scenario rhis --boundary local >/dev/null 2>&1; then
      echo ""
      echo "RHIS dashboard approval is required before the local Install catalog is shown."
      _fleet_delegate_v2 scenario approve --roadmap-id RM-AUTO-01 || return 1
    fi
  fi
  [ "${SATELLITE_ONLY:-false}" = true ] && return 0
  pull_secret=$(aap_demo_pull_secret_ensure) || return 1
  unset pull_secret
}

_full_demo_prepare_satellite_manifest() {
  local manifest_path="${MANIFEST:-${MANIFEST_DIR:-${AAP_DEMO_DIR:-$HOME/.aap-demo}/satellite}/manifest.zip}"
  if [ -n "${MANIFEST:-}" ]; then
    [ -s "$manifest_path" ] || {
      _err "Provided Satellite manifest is missing or empty: $manifest_path"
      return 1
    }
    printf '%s' "$manifest_path"
    return 0
  fi

  echo "▸ Preparing Satellite subscription manifest automatically..." >&2
  # The manifest addon owns the existing Vault-backed offline-token flow. Its
  # output is sent to stderr so this helper can return only the safe file path
  # to the parent workflow without mixing it with progress output.
  bash "${SCRIPT_DIR}/aap-demo.sh" enable satellite-manifest >&2 || return 1
  [ -s "$manifest_path" ] || {
    _err "Satellite manifest was not produced at $manifest_path"
    return 1
  }
  printf '%s' "$manifest_path"
}

_satellite_build_syntax_preflight() {
  if ! command bash -n "${SCRIPT_DIR}/satellite-lab/build-and-configure.sh"; then
    _reports_capture_notification "Satellite build script needs triage" \
      "Satellite reconciliation did not start because the local Satellite build script has a shell syntax error. No Satellite change was attempted.\n\nRecommended next command (read-only):\naap-demo steward scan\n\nReview the local repository revision and workflow journal before retrying. No LLM, MCP tool, vendor API, or automatic remediation was used." \
      >/dev/null || echo "WARNING: Could not route the Satellite syntax-error notice to the Local Capture Mailbox" >&2
    _AAP_DEMO_WORKFLOW_FATAL_NOTIFIED=true
    _err "Satellite build script failed shell syntax validation; no Satellite change was attempted."
    return 1
  fi
}

_full_demo_satellite_build() {
  local manifest_path="${1:-}"
  _satellite_build_syntax_preflight || return 1
  if [ -n "$manifest_path" ]; then
    AAP_DEMO_WORKFLOW_PARENT=full-demo MANIFEST="$manifest_path" bash "${SCRIPT_DIR}/satellite-lab/build-and-configure.sh"
  else
    AAP_DEMO_WORKFLOW_PARENT=full-demo bash "${SCRIPT_DIR}/satellite-lab/build-and-configure.sh"
  fi
}

# Satellite has no dependency on CRC, AAP, Fleet, Product Demos, or the local
# dashboard. Keep its focused create profile separate from the AAP full-demo,
# while collecting the exact manifest consent before its child automation turns
# quiet. The Satellite builder owns its workflow journal and safely maintains an
# existing managed VM on rerun.
cmd_satellite_only() {
  local manifest_contract="${SCRIPT_DIR}/addons/satellite-manifest/scenario.json"

  echo ""
  printf "\033[1maap-demo create --satellite\033[0m - Building and configuring the local Red Hat Satellite lab...\n"
  echo "  This profile does not create or change CRC, AAP, Fleet, Product Demos, or Lightwell."
  echo "  It also reconciles the retained local Grafana observability service."
  echo ""

  aap_demo_feature_consent_restore || return 1

  if ! _aap_demo_feature_consent_has satellite-manifest; then
    aap_demo_addon_safety_gate "$manifest_contract" || return 1
  fi
  export AAP_DEMO_FEATURE_CONSENT

  _aap_demo_require_grafana_observability

  # The builder creates/downloads the manifest when needed, provisions the VM,
  # and configures Satellite. QUIET applies only to its nested manifest action;
  # consent was handled above before any state-changing work began.
  _satellite_build_syntax_preflight || return 1
  QUIET=true bash "${SCRIPT_DIR}/satellite-lab/build-and-configure.sh"
}

_full_demo_apd_capacity_preflight() {
  # Keep APD's scheduler-aware, per-node calculation in its owning addon.
  # It reports only requested CPU, never workload data or credentials.
  # shellcheck source=addons/product-demos-base/lib.sh
  source "${SCRIPT_DIR}/addons/product-demos-base/lib.sh"
  apd_execution_capacity_preflight
}

_full_demo_host_cpus() {
  case "$(uname -s)" in
    Darwin) sysctl -n hw.ncpu 2>/dev/null ;;
    Linux) getconf _NPROCESSORS_ONLN 2>/dev/null || nproc 2>/dev/null ;;
    *) return 1 ;;
  esac
}

_full_demo_crc_configured_cpus() {
  crc config view 2>/dev/null | awk '$1 == "-" && $2 == "cpus" {print $4; exit}'
}

_aap_demo_crc_vm_stopped() {
  command -v virsh >/dev/null 2>&1 || return 1
  case "$(virsh -c qemu:///system domstate crc 2>/dev/null | tr -d '[:space:]')" in
    shutoff | shutoff*) return 0 ;;
    *) return 1 ;;
  esac
}

# CRC can report a graceful-stop failure while its libvirt guest remains on.
# A CPU resize is not valid until that guest is down. Bound the graceful path,
# then use the CRC-supported non-interactive forced stop only for this
# already-approved recovery and verify the result before changing any CRC
# configuration.  `crc stop` can otherwise ask a late confirmation question
# after the full installer has entered quiet mode.
_aap_demo_stop_crc_for_resize() {
  local timeout_seconds="${AAP_DEMO_CRC_STOP_TIMEOUT:-180}" rc attempt
  if ! [[ "$timeout_seconds" =~ ^[1-9][0-9]*$ ]] \
    || [ "$timeout_seconds" -lt 30 ] || [ "$timeout_seconds" -gt 900 ]; then
    _err "AAP_DEMO_CRC_STOP_TIMEOUT must be a whole number from 30 to 900 seconds."
    return 2
  fi
  command -v timeout >/dev/null 2>&1 || {
    _err "Automatic CRC CPU recovery requires the local 'timeout' command."
    return 1
  }

  timeout "${timeout_seconds}s" crc stop --force
  rc=$?
  if _aap_demo_crc_vm_stopped; then
    return 0
  fi

  if ! command -v virsh >/dev/null 2>&1; then
    _err "CRC did not stop cleanly (exit ${rc}); libvirt is unavailable for the automatic recovery."
    return 1
  fi
  echo "WARNING: CRC did not stop cleanly (exit ${rc}); forcing its local libvirt VM off for the approved CPU resize." >&2
  virsh -c qemu:///system destroy crc >/dev/null 2>&1 || {
    _err "Could not force-stop the local CRC VM for the approved CPU resize."
    return 1
  }
  for attempt in $(seq 1 30); do
    _aap_demo_crc_vm_stopped && return 0
    sleep 1
  done
  _err "CRC remained running after the automatic force-stop; leaving its CPU configuration unchanged."
  return 1
}

_full_demo_auto_scale_apd_cpu() {
  local current_cpus host_cpus max_cpus shortfall extra_cpus target_cpus
  current_cpus=$(_full_demo_crc_configured_cpus) || true
  host_cpus=$(_full_demo_host_cpus) || true
  if ! [[ "$current_cpus" =~ ^[0-9]+$ && "$host_cpus" =~ ^[0-9]+$ ]] \
    || [ "$current_cpus" -lt 4 ] || [ "$host_cpus" -lt 4 ]; then
    _err "Cannot safely determine the current CRC or host CPU allocation; leaving the cluster unchanged."
    return 1
  fi
  if ! [[ "${APD_EXECUTION_CAPACITY_FREE_M:-}" =~ ^-?[0-9]+$ ]] \
    || ! [[ "${APD_EXECUTION_CAPACITY_REQUIRED_M:-}" =~ ^[1-9][0-9]*$ ]]; then
    _err "Product Demos capacity evidence is unavailable; leaving the cluster unchanged."
    return 1
  fi
  shortfall=$((APD_EXECUTION_CAPACITY_REQUIRED_M - APD_EXECUTION_CAPACITY_FREE_M))
  [ "$shortfall" -gt 0 ] || return 0
  extra_cpus=$(((shortfall + 999) / 1000))
  target_cpus=$((current_cpus + extra_cpus))
  # Always reserve two host CPUs for the desktop and local services. This is
  # intentionally fixed rather than an unbounded tuning knob.
  max_cpus=$((host_cpus - 2))
  if [ "$target_cpus" -gt "$max_cpus" ]; then
    _err "Product Demos needs ${shortfall}m more schedulable CPU, but raising CRC from ${current_cpus} to ${target_cpus} vCPUs would leave fewer than two host CPUs."
    return 1
  fi

  echo "▸ Opt-in CPU scaling: Product Demos needs ${shortfall}m more requested CPU on ${APD_EXECUTION_CAPACITY_NODE}."
  echo "  Restarting CRC with ${target_cpus} vCPUs (was ${current_cpus}; host has ${host_cpus})."
  if ! _aap_demo_stop_crc_for_resize; then
    _err "Could not stop CRC for the approved CPU resize."
    return 1
  fi
  if ! crc config set cpus "$target_cpus"; then
    _err "Could not set CRC to ${target_cpus} vCPUs; restarting with the existing allocation."
    crc start || true
    return 1
  fi
  if ! crc start --cpus "$target_cpus"; then
    _err "CRC did not restart after the CPU resize; restoring the previous ${current_cpus}-vCPU setting."
    crc config set cpus "$current_cpus" || true
    crc start || true
    return 1
  fi
  setup_kubeconfig || return 1
  kubectl wait --for=condition=Ready nodes --all --timeout="${AAP_START_TIMEOUT:-600}s" || return 1
  echo "✓ CRC restarted with ${target_cpus} vCPUs; rechecking Product Demos capacity."
}

_aap_deploy_pending_cpu_m() {
  kubectl get pods -n "${NAMESPACE:-aap-operator}" -o json 2>/dev/null | jq -r '
    def cpu_m:
      if . == null then 0
      elif test("n$") then sub("n$"; "") | tonumber / 1000000
      elif test("u$") then sub("u$"; "") | tonumber / 1000
      elif test("m$") then sub("m$"; "") | tonumber
      else tonumber * 1000
      end;
    def pod_cpu:
      ([.spec.containers[]?.resources.requests.cpu // "0" | cpu_m] | add // 0)
      as $containers |
      ([.spec.initContainers[]?.resources.requests.cpu // "0" | cpu_m] | max // 0)
      | [$containers, .] | max;
    [.items[]
      | select(.status.phase == "Pending")
      | select(any(.status.conditions[]?;
          .type == "PodScheduled" and .status == "False" and .reason == "Unschedulable"
          and (.message // "" | test("Insufficient cpu"))))
      | pod_cpu] | add // 0 | floor
  ' || return 1
}

# One bounded recovery attempt for core AAP rollout capacity. This is separate
# from the later APD execution-job preflight: it only responds when the
# scheduler itself reports that AAP pods cannot be placed. It preserves two
# host CPUs, does not delete workloads, and returns control to the existing
# deployment watcher after CRC is ready again.
_aap_demo_auto_scale_deploy_cpu() {
  local pending_cpu_m="$1" snapshot alloc_cpu_m alloc_memory_mi requested_cpu_m requested_memory_mi
  local free_cpu_m shortfall_m extra_cpus current_cpus host_cpus max_cpus target_cpus
  [[ "$pending_cpu_m" =~ ^[1-9][0-9]*$ ]] || return 1
  snapshot=$(aap_demo_cluster_resource_snapshot) || return 1
  IFS=$'\t' read -r alloc_cpu_m alloc_memory_mi requested_cpu_m requested_memory_mi <<<"$snapshot"
  [[ "$alloc_cpu_m" =~ ^[0-9]+$ && "$requested_cpu_m" =~ ^[0-9]+$ ]] || return 1
  free_cpu_m=$((alloc_cpu_m - requested_cpu_m))
  shortfall_m=$((pending_cpu_m - free_cpu_m))
  [ "$shortfall_m" -gt 0 ] || return 0
  current_cpus=$(_full_demo_crc_configured_cpus) || true
  host_cpus=$(_full_demo_host_cpus) || true
  if ! [[ "$current_cpus" =~ ^[0-9]+$ && "$host_cpus" =~ ^[0-9]+$ ]] \
    || [ "$current_cpus" -lt 4 ] || [ "$host_cpus" -lt 4 ]; then
    return 1
  fi
  extra_cpus=$(((shortfall_m + 999) / 1000))
  target_cpus=$((current_cpus + extra_cpus))
  max_cpus=$((host_cpus - 2))
  if [ "$target_cpus" -gt "$max_cpus" ]; then
    echo "WARNING: AAP rollout needs ${shortfall_m}m more schedulable CPU, but increasing CRC to ${target_cpus} vCPUs would leave fewer than two host CPUs." >&2
    return 1
  fi
  echo "▸ Automatic deployment CPU recovery: ${pending_cpu_m}m is pending; scaling CRC from ${current_cpus} to ${target_cpus} vCPUs." >&2
  _aap_demo_stop_crc_for_resize || return 1
  if ! crc config set cpus "$target_cpus"; then
    crc start || true
    return 1
  fi
  if ! crc start --cpus "$target_cpus"; then
    crc config set cpus "$current_cpus" || true
    crc start || true
    return 1
  fi
  setup_kubeconfig || return 1
  kubectl wait --for=condition=Ready nodes --all --timeout="${AAP_START_TIMEOUT:-600}s" || return 1
  echo "✓ CRC restarted with ${target_cpus} vCPUs; resuming AAP deployment monitoring." >&2
}

_full_demo_defer_product_demos_for_capacity() {
  local free="${APD_EXECUTION_CAPACITY_FREE_M:-unknown}" required="${APD_EXECUTION_CAPACITY_REQUIRED_M:-250}"
  local node="${APD_EXECUTION_CAPACITY_NODE:-the schedulable node}"
  local message="Product Demos deferred: ${free}m schedulable CPU on ${node}; the AAP execution job requires ${required}m."
  workflow_phase_deferred product-demos "$message" || return 1
  _reports_capture_notification "Product Demos deferred for CPU capacity" \
    "${message}

The remaining aap-demo workflow continued, including Satellite when requested. Product Demos was not installed. Free capacity or keep AAP_DEMO_AUTO_SCALE_APD_CPU=true, then rerun aap-demo enable product-demos." >/dev/null \
    || echo "WARNING: Could not capture the Product Demos capacity notice locally." >&2
}

_full_demo_install_satellite_demo() {
  local attempts="${AAP_DEMO_SATELLITE_DEMO_RETRY_ATTEMPTS:-3}"
  local delay="${AAP_DEMO_SATELLITE_DEMO_RETRY_SECONDS:-10}"
  local attempt rc
  case "$attempts" in '' | *[!0-9]* | 0 | [1-9][0-9][0-9]*)
    _err "AAP_DEMO_SATELLITE_DEMO_RETRY_ATTEMPTS must be a whole number from 1 to 99."
    return 1
    ;;
  esac
  case "$delay" in '' | *[!0-9]*)
    _err "AAP_DEMO_SATELLITE_DEMO_RETRY_SECONDS must be a whole number of seconds."
    return 1
    ;;
  esac

  FULL_DEMO_SATELLITE_DEMO_DEFERRED=false
  for attempt in $(seq 1 "$attempts"); do
    if cmd_enable product-demo-satellite; then
      return 0
    else
      rc=$?
    fi
    # 75 is reserved by the Satellite demo add-on for a controller/SCM staging
    # handoff that is safe to retry. Other errors remain required failures.
    [ "$rc" -eq 75 ] || return "$rc"
    if [ "$attempt" -lt "$attempts" ]; then
      echo "  Waiting for AAP Satellite Demo staging (${attempt}/${attempts}); retrying in ${delay}s..." >&2
      sleep "$delay"
    fi
  done
  FULL_DEMO_SATELLITE_DEMO_DEFERRED=true
  return 75
}

_full_demo_lightwell_preflight() {
  local configuration="${AAP_DEMO_LIGHTWELL_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/aap-demo/lightwell}/config.json"

  # A retained configuration can be checked before mutating the lab.  A fresh
  # --lightwell profile creates that configuration later, after its managed
  # Gitea service has started, so it must not be rejected simply for being new.
  if [ -f "$configuration" ]; then
    bash "${SCRIPT_DIR}/addons/lightwell/deploy.sh" --preflight
  else
    echo "✓ Lightwell prerequisites will be prepared after AAP and Fleet are ready"
  fi
}

_aap_demo_lightwell_ensure_application_node() {
  local configuration="${AAP_DEMO_LIGHTWELL_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/aap-demo/lightwell}/config.json"
  local marker='Managed by aap-demo lightwell' index node image memory managed_profile="${1:-false}"
  index=""
  image="${LIGHTWELL_FLEET_IMAGE:-${FLEET_IMAGE:-rhel9}}"
  memory="${LIGHTWELL_FLEET_NODE_MEM:-4096}"

  if [ "$managed_profile" != true ] && [ -n "${LIGHTWELL_APP_NODE:-}" ]; then
    [[ "$LIGHTWELL_APP_NODE" =~ ^[1-9][0-9]*$ ]] || {
      _err "LIGHTWELL_APP_NODE must be a positive Fleet node index"
      return 2
    }
    # An explicitly selected node remains supported for a reviewed external
    # choice. prepare.py validates its metadata, memory, ownership and AAP
    # registration before changing any AAP record.
    return 0
  fi

  [ "${FLEET_BACKEND:-qemu}" = qemu ] || {
    _err "Automatic Lightwell host preparation requires the local QEMU Fleet backend"
    echo "  The managed Lightwell host needs native local Fleet metadata and strict SSH trust."
    return 1
  }
  [[ "$memory" =~ ^[1-9][0-9]*$ ]] && [ "$memory" -ge 4096 ] || {
    _err "LIGHTWELL_FLEET_NODE_MEM must be at least 4096 MiB"
    return 2
  }

  if [ -f "$configuration" ]; then
    [ "$(jq -er '.owner' "$configuration")" = "$marker" ] || {
      _err "Refusing to use unowned Lightwell reconstruction state"
      return 1
    }
    index=$(jq -er '.app_index | select(type == "number" and . > 0 and . == floor)' "$configuration" 2>/dev/null || true)
  fi

  if [ -n "$index" ]; then
    node="${AAP_DEMO_DIR:-$HOME/.aap-demo}/fleet/node-$index"
    if [ -e "$node" ]; then
      [ -f "$node/lightwell-owner" ] && [ "$(cat "$node/lightwell-owner")" = "$marker" ] || {
        _err "Recorded Lightwell application node is unowned; refusing to reuse it"
        return 1
      }
      cmd_fleet node "$index" start || return 1
    else
      # The public configuration is retained, but Fleet state is intentionally
      # disposable. Reconstruct exactly one marked application host.
      index=""
    fi
  fi

  if [ -z "$index" ]; then
    echo "Preparing one dedicated ${memory}-MiB Lightwell Fleet application node..."
    FLEET_NODE_MEM="$memory" cmd_fleet add 1 --image "$image" || return 1
    [ "${#FLEET_CREATED_INDICES[@]}" -eq 1 ] || {
      _err "Expected exactly one newly created Lightwell application node"
      return 1
    }
    index="${FLEET_CREATED_INDICES[0]}"
    node="${AAP_DEMO_DIR:-$HOME/.aap-demo}/fleet/node-$index"
    printf '%s\n' "$marker" >"$node/lightwell-owner"
    # On a fresh profile prepare-services creates the retained configuration.
    # It receives this index through LIGHTWELL_APP_NODE and persists it only
    # after ownership of the Gitea/OpenFlake service has been established.
    if [ -f "$configuration" ]; then
      (
        umask 077
        jq --argjson index "$index" '.app_index = $index' "$configuration" >"$configuration.tmp" \
          && mv "$configuration.tmp" "$configuration"
      ) || return 1
    fi
  fi
  LIGHTWELL_APP_NODE="$index"
  export LIGHTWELL_APP_NODE
}

_full_demo_lightwell_enable() {
  local attempts="${AAP_DEMO_LIGHTWELL_RETRY_ATTEMPTS:-2}"
  local delay="${AAP_DEMO_LIGHTWELL_RETRY_SECONDS:-15}"
  local attempt rc
  case "$attempts" in '' | *[!0-9]* | 0 | [1-9][0-9][0-9]*)
    _err "AAP_DEMO_LIGHTWELL_RETRY_ATTEMPTS must be a whole number from 1 to 99."
    return 1
    ;;
  esac
  case "$delay" in '' | *[!0-9]*)
    _err "AAP_DEMO_LIGHTWELL_RETRY_SECONDS must be a whole number of seconds."
    return 1
    ;;
  esac

  FULL_DEMO_LIGHTWELL_DEFERRED=false
  for attempt in $(seq 1 "$attempts"); do
    if _aap_demo_lightwell_ensure_application_node true \
      && cmd_enable lightwell --prepare; then
      return 0
    else
      rc=$?
    fi
    if [ "$attempt" -lt "$attempts" ]; then
      echo "  Waiting for Lightwell provisioning (${attempt}/${attempts}); retrying in ${delay}s..." >&2
      sleep "$delay"
    fi
  done
  # Lightwell is optional content within the complete local demo. The command
  # output has already identified its failing boundary; keep core recovery and
  # the dashboard available while recording a visible deferred result.
  FULL_DEMO_LIGHTWELL_DEFERRED=true
  return 75
}

_full_demo_gitea_preflight() {
  bash "${SCRIPT_DIR}/addons/gitea/deploy.sh" --preflight
}

_full_demo_boot_recovery_install() {
  # Boot recovery is a post-install resilience feature. The environment is
  # already usable when its local systemd validation needs operator follow-up,
  # so record that boundary as deferred instead of invalidating every completed
  # full-demo phase.
  FULL_DEMO_BOOT_RECOVERY_DEFERRED=false
  if cmd_service install; then
    return 0
  fi
  FULL_DEMO_BOOT_RECOVERY_DEFERRED=true
  return 75
}

# Validate the exact registry scope Satellite uses before its quiet workflow
# begins. Credentials stay in a mode-0600 temporary netrc file rather than
# the process command line, and no response body or secret is printed.
# Returns: 0 authorized, 1 rejected, 2 unavailable/transient network failure.
_full_demo_flatpak_registry_credentials_valid() {
  local username="$1" token="$2" netrc http_code curl_rc
  command -v curl >/dev/null 2>&1 || return 2
  case "$username:$token" in
    *[[:space:]]*) return 1 ;;
  esac
  netrc=$(mktemp) || return 2
  chmod 600 "$netrc" || {
    rm -f -- "$netrc"
    return 2
  }
  printf 'machine registry.redhat.io login %s password %s\n' "$username" "$token" >"$netrc"
  http_code=$(curl --silent --show-error --output /dev/null --write-out '%{http_code}' \
    --netrc-file "$netrc" --connect-timeout 10 --max-time 30 \
    'https://registry.redhat.io/auth/realms/rhcc/protocol/redhat-docker-v2/auth?service=docker-registry&scope=repository:rhel10/firefox-flatpak:pull')
  curl_rc=$?
  rm -f -- "$netrc"
  [ "$curl_rc" -eq 0 ] || return 2
  [ "$http_code" = 200 ]
}

_full_demo_verify_existing_pah_storage() {
  local nfs_backing hub_storage

  # A new cluster is checked while crc-create renders the NFS manifest. For a
  # retained cluster, inspect the existing requests before deploy or PAH sync
  # can reuse a too-small volume left by older releases.
  setup_kubeconfig || return 1
  nfs_backing=$(kubectl get pvc nfs-backing-storage -n nfs-storage \
    -o jsonpath='{.spec.resources.requests.storage}' 2>/dev/null || true)
  hub_storage=$(kubectl get pvc aap-hub-file-storage -n "${NAMESPACE:-aap-operator}" \
    -o jsonpath='{.spec.resources.requests.storage}' 2>/dev/null || true)

  # No prior AAP/NFS resources means this is a running but fresh cluster; the
  # create phase will provision the current safe defaults.
  [ -n "$nfs_backing$hub_storage" ] || return 0

  if ! [[ "$nfs_backing" =~ ^([1-9][0-9]*)Gi$ ]] \
    || ! [[ "$hub_storage" =~ ^([1-9][0-9]*)Gi$ ]]; then
    echo "ERROR: Cannot verify retained Automation Hub storage requests safely." >&2
    echo "  Found NFS backing '${nfs_backing:-missing}' and Hub storage '${hub_storage:-missing}'." >&2
    echo "  Recreate the local cluster before running the full demo." >&2
    return 1
  fi

  [[ "$nfs_backing" =~ ^([1-9][0-9]*)Gi$ ]]
  local nfs_gib="${BASH_REMATCH[1]}"
  [[ "$hub_storage" =~ ^([1-9][0-9]*)Gi$ ]]
  local hub_gib="${BASH_REMATCH[1]}"
  if [ "$nfs_gib" -lt 50 ] || [ "$hub_gib" -lt 30 ]; then
    echo "ERROR: Retained Automation Hub storage is too small for full-demo content sync." >&2
    echo "  Found NFS backing ${nfs_backing} and Hub storage ${hub_storage}; need at least 50Gi and 30Gi." >&2
    echo "  Run 'aap-demo maintenance uninstall --apply --zero', then 'bash install.sh' and recreate the demo." >&2
    return 1
  fi
}

_full_demo_collect_feature_consents() {
  local -a contracts=()

  # Do this before any workflow phase or credential child command can switch to
  # quiet mode. The gate restores only prior exact approvals from the Vault and
  # asks once for any newly selected preview/guarded features.
  aap_demo_feature_consent_restore || return 1
  if [ "${FULL_DEMO_LIGHTSPEED:-false}" = true ] \
    && ! _aap_demo_feature_consent_has lightspeed; then
    contracts+=("${SCRIPT_DIR}/addons/lightspeed/scenario.json")
  fi
  if [ "${FULL_DEMO_SATELLITE:-false}" = true ] \
    && ! _aap_demo_feature_consent_has satellite-manifest; then
    contracts+=("${SCRIPT_DIR}/addons/satellite-manifest/scenario.json")
  fi
  [ "${#contracts[@]}" -eq 0 ] || aap_demo_addon_safety_gate_batch "${contracts[@]}" || return 1
  export AAP_DEMO_FEATURE_CONSENT
}

_full_demo_collect_install_preferences() {
  local cluster_state="$1" saved_cpus saved_memory default_cpus default_memory_mb
  local input_cpus input_memory_gb saved_ollama input_ollama preference_rc

  # A retained or running cluster cannot be resized safely by this workflow.
  # For a new cluster, collect every remaining resource decision before any
  # deployment phase switches the workflow to QUIET=true.
  if [ "$cluster_state" != running ]; then
    if saved_cpus="$(aap_demo_install_setting_get crc_cpus 2>/dev/null)"; then
      :
    else
      preference_rc=$?
      [ "$preference_rc" -eq 1 ] || return "$preference_rc"
      saved_cpus="$(aap_demo_config_value CRC_CPUS)"
    fi
    if saved_memory="$(aap_demo_install_setting_get crc_memory_mb 2>/dev/null)"; then
      :
    else
      preference_rc=$?
      [ "$preference_rc" -eq 1 ] || return "$preference_rc"
      saved_memory="$(aap_demo_config_value CRC_MEMORY)"
    fi
    [[ "$saved_cpus" =~ ^[1-9][0-9]*$ ]] || saved_cpus=""
    [[ "$saved_memory" =~ ^[1-9][0-9]*$ ]] || saved_memory=""
    if [ -z "${CRC_CPUS:-}" ] && [ -n "$saved_cpus" ]; then
      CRC_CPUS="$saved_cpus"
    fi
    if [ -z "${CRC_MEMORY:-}" ] && [ -n "$saved_memory" ]; then
      CRC_MEMORY="$saved_memory"
    fi
    default_cpus="${CRC_CPUS:-${saved_cpus:-8}}"
    default_memory_mb="${CRC_MEMORY:-${saved_memory:-32768}}"
    aap_demo_resolve_crc_storage || return 1

    if ! { [[ "${CRC_CPUS:-}" =~ ^[1-9][0-9]*$ ]] \
      && [[ "${CRC_MEMORY:-}" =~ ^[1-9][0-9]*$ ]] \
      && [[ "${CRC_DISK:-}" =~ ^[1-9][0-9]*$ ]] \
      && [[ "${CRC_PV_SIZE:-}" =~ ^[1-9][0-9]*$ ]]; }; then
      if [ "${QUIET:-false}" = true ] || ! aap_demo_resource_prompt_enabled; then
        echo "ERROR: New full-demo installation needs resource choices. Run once in a terminal or set CRC_CPUS, CRC_MEMORY, CRC_DISK, and CRC_PV_SIZE." >&2
        return 1
      fi
      echo ""
      echo "One-time install preferences (saved in the encrypted Ansible Vault):"
      printf '  CPUs [%s]: ' "$default_cpus"
      IFS= read -r input_cpus <"${AAP_DEMO_SECRET_PROMPT_DEVICE:-/dev/tty}" || return 1
      input_cpus="${input_cpus:-$default_cpus}"
      printf '  Memory in GB [%s]: ' "$((default_memory_mb / 1024))"
      IFS= read -r input_memory_gb <"${AAP_DEMO_SECRET_PROMPT_DEVICE:-/dev/tty}" || return 1
      input_memory_gb="${input_memory_gb:-$((default_memory_mb / 1024))}"
      if ! [[ "$input_cpus" =~ ^[1-9][0-9]*$ ]] || ! [[ "$input_memory_gb" =~ ^[1-9][0-9]*$ ]]; then
        echo "ERROR: CPUs and memory must be positive whole numbers." >&2
        return 1
      fi
      CRC_CPUS="$input_cpus"
      CRC_MEMORY=$((input_memory_gb * 1024))
      aap_demo_prompt_crc_storage || return 1
    fi
    aap_demo_validate_crc_storage "$CRC_DISK" "$CRC_PV_SIZE" || return 1
    aap_demo_save_crc_resources || return 1

    if [ "$(uname -s)" = Linux ]; then
      # shellcheck source=includes/temp-swap.sh
      source "${SCRIPT_DIR}/includes/temp-swap.sh"
      aap_demo_prompt_temp_swap || return 1
    fi
  fi

  # Ollama normally runs later in the quiet workflow. Choose its PVC size now
  # and let the add-on validate the Kubernetes quantity again before applying.
  if saved_ollama="$(aap_demo_install_setting_get ollama_storage_size 2>/dev/null)"; then
    :
  else
    preference_rc=$?
    [ "$preference_rc" -eq 1 ] || return "$preference_rc"
    saved_ollama=""
  fi
  if [ -z "${OLLAMA_STORAGE_SIZE:-}" ] && [ -z "$saved_ollama" ]; then
    if [ "${QUIET:-false}" = true ] || ! aap_demo_resource_prompt_enabled; then
      echo "ERROR: Full-demo needs OLLAMA_STORAGE_SIZE for the local model PVC. Run once in a terminal or set OLLAMA_STORAGE_SIZE." >&2
      return 1
    fi
    printf '  Ollama PVC size [10Gi]: '
    IFS= read -r input_ollama <"${AAP_DEMO_SECRET_PROMPT_DEVICE:-/dev/tty}" || return 1
    OLLAMA_STORAGE_SIZE="${input_ollama:-10Gi}"
    aap_demo_install_setting_set ollama_storage_size "$OLLAMA_STORAGE_SIZE" || return 1
  elif [ -z "${OLLAMA_STORAGE_SIZE:-}" ]; then
    OLLAMA_STORAGE_SIZE="$saved_ollama"
  fi
  export CRC_CPUS CRC_MEMORY CRC_DISK CRC_PV_SIZE OLLAMA_STORAGE_SIZE
}

cmd_full_demo() {
  local caller_quiet="${QUIET:-false}" profile='aap-demo create --ansible'
  local ADDONS="mcp-server,setup-pah,product-demos,ollama,eda,ao,fleet"
  local cluster_state
  local resume_from_satellite=false resume_journal="" resume_manifest=""
  if [ "${FULL_DEMO_GITEA:-false}" = true ]; then
    _full_demo_gitea_preflight || return 1
    ADDONS+=",gitea"
  fi
  if [ "${FULL_DEMO_LIGHTWELL:-false}" = true ]; then
    _full_demo_lightwell_preflight || return 1
    profile='aap-demo create --lightwell'
  elif [ "${FULL_DEMO_SATELLITE:-false}" = true ]; then
    profile='aap-demo create --satellite'
  elif [ "${FULL_DEMO_LIGHTSPEED:-false}" = true ]; then
    profile='aap-demo create --lightspeed'
  fi
  if [ "${ESD_CREATE:-false}" = true ]; then
    profile='aap-demo create --esd'
  fi

  # The full demo (AAP + AO + Ollama + Fleet + product demos) does not fit in
  # the 16GB default: AO's UI pod was OOM-starved at 99% memory requests.
  # Default to 32GB unless the caller pinned CRC_MEMORY/VM_MEMORY.
  if [ -z "${CRC_MEMORY:-}" ] && [ -z "${VM_MEMORY:-}" ]; then
    CRC_MEMORY=32768
    export CRC_MEMORY
  fi

  cluster_state=$(infra_get_state 2>/dev/null || echo "not_created")
  if [ "$cluster_state" = running ] && ! _full_demo_verify_existing_pah_storage; then
    return 1
  fi

  echo ""
  printf "\033[1m%s\033[0m - Building complete local demo...\n" "$profile"
  echo ""
  echo "Workflow:"
  echo "  1. Configure Red Hat Portal, CDN, Automation Hub, and registry credentials"
  echo "  1a. Reconcile the retained local Grafana observability service"
  if [ "$FULL_DEMO_GITEA" = true ]; then
    echo "  1b. Start the retained local Gitea service"
  fi
  echo "  2. Create OpenShift Local cluster"
  echo "  3. Deploy AAP 2.7"
  echo "  4. Configure Automation Hub and enable offline-token keepalive"
  echo "  5. Enable Product Demos while execution capacity is available"
  echo "  6. Enable Ollama and Automation Orchestrator"
  if [ "$FULL_DEMO_LIGHTSPEED" = true ]; then
    echo "  6a. Enable Ansible Lightspeed with the local Ollama model"
  fi
  echo "  7. Enable Fleet, attach the AAP subscription, and register three RHEL 9 nodes"
  if [ "$FULL_DEMO_SATELLITE" = true ]; then
    echo "  7a. Reuse/install Satellite, maintain it, import subscriptions, then Satellite Demo"
  fi
  if [ "$FULL_DEMO_LIGHTWELL" = true ]; then
    echo "  7b. Prepare owned Lightwell Gitea/OpenFlake, application host, AAP and AO requirements"
  fi
  echo "  8. Reapply all integrations"
  echo "  9. Install boot recovery (restores CRC settings/state on reboot) and launch dashboard"
  echo ""

  _full_demo_collect_feature_consents || return 1
  _full_demo_collect_install_preferences "$cluster_state" || return 1

  if ! cmd_fleet auth status; then
    echo ""
    echo "Red Hat Fleet credentials need to be configured before provisioning."
    if [ "$caller_quiet" = true ]; then
      echo "ERROR: Full demo cannot prompt for credentials with QUIET=true." >&2
      echo "  Run interactively, or configure them first: aap-demo fleet auth" >&2
      return 1
    fi
    if ! (: <"$AAP_DEMO_SECRET_PROMPT_DEVICE") 2>/dev/null; then
      echo "ERROR: Full demo needs an interactive terminal to configure credentials." >&2
      echo "  Run in a terminal, or configure them first: aap-demo fleet auth" >&2
      return 1
    fi
    echo "Starting secure Red Hat credential setup..."
    QUIET=false cmd_fleet auth configure || {
      echo "ERROR: Red Hat Fleet credential setup did not complete." >&2
      return 1
    }
    cmd_fleet auth status || {
      echo "ERROR: Red Hat Fleet credentials are still invalid after setup." >&2
      return 1
    }
  fi

  if [ "${FULL_DEMO_SATELLITE:-false}" = true ]; then
    local registry_username registry_token cdn_username cdn_password
    local registry_credentials_valid=false registry_validation_rc=0 registry_credential_source=""
    # Reuse the Customer Portal/CDN pair already in the Vault before asking
    # for any separate registry secret. A Registry Service Account is only the
    # fallback for organizations that reject the Customer Portal scope.
    cdn_username=$(aap_demo_vault_get 'aap_demo.redhat.cdn_username' 2>/dev/null || true)
    cdn_password=$(aap_demo_vault_get 'aap_demo.redhat.cdn_password' 2>/dev/null || true)
    if [ -n "$cdn_username" ] && [ -n "$cdn_password" ]; then
      if _full_demo_flatpak_registry_credentials_valid "$cdn_username" "$cdn_password"; then
        registry_username="$cdn_username"
        registry_token="$cdn_password"
        registry_credentials_valid=true
        registry_credential_source=cdn
      else
        registry_validation_rc=$?
        if [ "$registry_validation_rc" -eq 2 ]; then
          # Do not discard a known Vault secret on a transient host-side
          # network failure; Satellite will perform the authoritative check.
          echo "⚠ Unable to pre-validate CDN credentials for registry.redhat.io; Satellite will validate them during sync." >&2
          registry_username="$cdn_username"
          registry_token="$cdn_password"
          registry_credentials_valid=true
          registry_credential_source=cdn
        fi
      fi
    fi
    if [ "$registry_credentials_valid" != true ]; then
      registry_username=$(aap_demo_vault_get 'aap_demo.redhat.registry_username' 2>/dev/null || true)
      registry_token=$(aap_demo_vault_get 'aap_demo.redhat.registry_token' 2>/dev/null || true)
      if [ -n "$registry_username" ] && [ -n "$registry_token" ]; then
        if _full_demo_flatpak_registry_credentials_valid "$registry_username" "$registry_token"; then
          registry_credentials_valid=true
          registry_credential_source=service-account
        else
          registry_validation_rc=$?
          if [ "$registry_validation_rc" -eq 2 ]; then
            echo "⚠ Unable to pre-validate registry.redhat.io credentials; Satellite will validate them during sync." >&2
            registry_credentials_valid=true
            registry_credential_source=service-account
          fi
        fi
      fi
    fi
    if [ "$registry_credentials_valid" != true ]; then
      local secret_prompt_device secret_prompt_output
      secret_prompt_device="${AAP_DEMO_SECRET_PROMPT_DEVICE:-}"
      secret_prompt_output="${AAP_DEMO_SECRET_PROMPT_OUTPUT:-/dev/tty}"
      if [ "$caller_quiet" = true ] || [ -z "$secret_prompt_device" ] || [ ! -r "$secret_prompt_device" ]; then
        echo "ERROR: Satellite Flatpak mirroring requires registry.redhat.io credentials." >&2
        echo "  Run this command interactively once to store them in the encrypted Vault." >&2
        return 1
      fi
      echo ""
      echo "Satellite Flatpak mirroring could not authorize the saved CDN credentials."
      if [ -n "$cdn_username" ] || [ -n "$cdn_password" ] || [ -n "$registry_username" ] || [ -n "$registry_token" ]; then
        echo "The saved registry credentials are not authorized for the RHEL Flatpak registry and will be replaced."
      fi
      echo "Create or select a Registry Service Account, then use its username and token/password:"
      echo "  https://access.redhat.com/RegistryAuthentication#creating-registry-service-accounts-6"
      exec 9<"$secret_prompt_device"
      printf 'registry.redhat.io service-account username: ' >"$secret_prompt_output"
      IFS= read -r registry_username <&9
      printf 'registry.redhat.io service-account token/password: ' >"$secret_prompt_output"
      IFS= read -r -s registry_token <&9
      exec 9<&-
      printf '\n' >"$secret_prompt_output"
      if [ -z "$registry_username" ] || [ -z "$registry_token" ]; then
        echo "ERROR: registry.redhat.io username and token must not be empty." >&2
        return 1
      fi
      aap_demo_vault_set 'aap_demo.redhat.registry_username' "$registry_username" || return 1
      aap_demo_vault_set 'aap_demo.redhat.registry_token' "$registry_token" || return 1
      registry_credential_source=service-account
      if ! _full_demo_flatpak_registry_credentials_valid "$registry_username" "$registry_token"; then
        registry_validation_rc=$?
        if [ "$registry_validation_rc" -ne 2 ]; then
          echo "ERROR: The registry.redhat.io service account is not authorized for the RHEL Flatpak registry." >&2
          echo "  Create or select a service account with registry access, then rerun this command to replace the saved pair." >&2
          return 1
        fi
        echo "⚠ Unable to pre-validate the new registry credentials; Satellite will validate them during sync." >&2
      fi
    fi
    AAP_DEMO_FLATPAK_CREDENTIAL_SOURCE="$registry_credential_source"
    export AAP_DEMO_FLATPAK_CREDENTIAL_SOURCE
    unset registry_username registry_token cdn_username cdn_password
  fi

  # Validate all credentials before the workflow enables quiet mode. This keeps
  # setup-pah from stopping behind a progress spinner to request a secret.
  if ! ensure_galaxy_credentials; then
    echo "ERROR: Automation Hub credential setup did not complete." >&2
    echo "  Run interactively: aap-demo enable setup-pah" >&2
    return 1
  fi
  echo "✓ Automation Hub authentication: valid"

  # Determine non-mutating branches before recording the workflow plan.  The
  # plan is intentionally phase names only: it gives the dashboard an honest
  # denominator without retaining command arguments or secrets.
  local fleet_nodes missing_nodes
  fleet_nodes=$(fleet_count 2>/dev/null || echo 0)
  local -a workflow_plan=(grafana deploy setup-pah credential-keepalive product-demos ollama eda orchestrator)
  if [ "${FULL_DEMO_GITEA:-false}" = true ]; then
    workflow_plan=(grafana gitea "${workflow_plan[@]:1}")
  fi
  case "$cluster_state" in
    running) ;;
    *)
      if aap_demo_service_managed; then
        workflow_plan=(grafana cluster-start "${workflow_plan[@]:1}")
      else
        workflow_plan=(grafana cluster-create "${workflow_plan[@]:1}")
      fi
      ;;
  esac
  if [ "${FULL_DEMO_LIGHTSPEED:-false}" = true ]; then
    workflow_plan+=(lightspeed)
  fi
  if [ "$fleet_nodes" -lt 3 ]; then
    workflow_plan+=(fleet-enable fleet-add)
  fi
  workflow_plan+=(fleet-start fleet-register)
  if [ "$FULL_DEMO_SATELLITE" = true ]; then
    workflow_plan+=(satellite-manifest satellite)
  fi
  workflow_plan+=(wiring)
  if [ "${FULL_DEMO_LIGHTWELL:-false}" = true ]; then
    workflow_plan+=(lightwell)
  fi
  if [ "$FULL_DEMO_SATELLITE" = true ]; then
    workflow_plan+=(satellite-demo)
  fi
  workflow_plan+=(system-info boot-recovery dashboard)

  # Resume only a narrow, proven terminal Satellite failure.  A matching
  # journal is necessary but not sufficient: the local cluster must still be
  # running and the prepared manifest must still exist.  This avoids replaying
  # a long completed AAP deployment while refusing to guess at missing state.
  if [ "$FULL_DEMO_SATELLITE" = true ] && [ "$cluster_state" = running ]; then
    local -a satellite_resume_prerequisites=(deploy setup-pah credential-keepalive product-demos ollama eda orchestrator fleet-start fleet-register satellite-manifest)
    [ "${FULL_DEMO_GITEA:-false}" = true ] && satellite_resume_prerequisites=(gitea "${satellite_resume_prerequisites[@]}")
    [ "${FULL_DEMO_LIGHTSPEED:-false}" = true ] && satellite_resume_prerequisites+=(lightspeed)
    resume_manifest="${MANIFEST:-${MANIFEST_DIR:-${AAP_DEMO_DIR:-$HOME/.aap-demo}/satellite}/manifest.zip}"
    resume_journal=$(workflow_find_resumable_failure full-demo satellite \
      "${profile}; cluster=${CRC_PRESET:-auto}" "${satellite_resume_prerequisites[@]}") || return 1
    if [ -n "$resume_journal" ] && [ -s "$resume_manifest" ]; then
      resume_from_satellite=true
      # The prior journal proves Fleet was created and registered, but it does
      # not prove its retained QEMU nodes are still running after a failed
      # Satellite phase or host restart.  Reconcile their runtime state before
      # the later Satellite-aware wiring step attempts registration.
      workflow_plan=(grafana satellite fleet-start fleet-register wiring)
      [ "${FULL_DEMO_LIGHTWELL:-false}" = true ] && workflow_plan+=(lightwell)
      workflow_plan+=(satellite-demo system-info boot-recovery dashboard)
      echo "✓ Verified completed full-demo phases in ${resume_journal##*/}; cluster is running and the prepared Satellite manifest is present."
      echo "  Resuming at Satellite without recreating completed AAP, demo, or Fleet resources."
    fi
  fi

  AAP_DEMO_WORKFLOW_ENVIRONMENT="${profile}; cluster=${CRC_PRESET:-auto}" \
    workflow_begin full-demo || return 1
  workflow_set_plan "${workflow_plan[@]}" || {
    echo "ERROR: Cannot record the full-demo workflow plan." >&2
    return 1
  }
  local QUIET=true
  export QUIET ADDONS

  workflow_phase_defer_on_rc grafana 75 grafana-deferred \
    "Grafana observability was deferred after automatic local VM retries. The remaining workflow continued; review Project notifications and local KVM/libvirt or storage, then retry aap-demo enable grafana." \
    _aap_demo_enable_grafana_observability || return 1

  if [ "$resume_from_satellite" = false ]; then
    if [ "${FULL_DEMO_GITEA:-false}" = true ]; then
      workflow_phase gitea cmd_enable gitea || return 1
    fi
    if [ "$cluster_state" = running ]; then
      echo "✓ OpenShift Local cluster is already running; reusing it"
    elif aap_demo_service_managed; then
      echo "Resuming the existing managed demo without recreating CRC..."
      workflow_phase cluster-start cmd_start || return 1
    else
      AAP_DEMO_GRAFANA_WORKFLOW_MANAGED=true workflow_phase cluster-create cmd_create || return 1
    fi
    AAP_DEMO_SKIP_STANDARD_AO=true workflow_phase deploy cmd_deploy || return 1
    workflow_phase setup-pah cmd_enable setup-pah || return 1
    workflow_phase credential-keepalive cmd_credentials keepalive enable || return 1

    # The base APD install is an AAP execution job. On a single-node lab, the
    # optional AI services can consume enough requested CPU that its 250m job
    # pod remains Pending. It only needs AAP and Private Automation Hub, so
    # install it before those optional workloads.
    case "$AAP_DEMO_AUTO_SCALE_APD_CPU" in true | false) ;; *)
      _err "AAP_DEMO_AUTO_SCALE_APD_CPU must be true or false; set it in ${AAP_DEMO_CONFIG} or as a one-run environment override."
      return 1
      ;;
    esac
    if _full_demo_apd_capacity_preflight; then
      PRODUCT_DEMOS_DOMAINS="${PRODUCT_DEMOS_DOMAINS:-linux windows network cloud}" \
        workflow_phase product-demos cmd_enable product-demos || return 1
    elif [ "${APD_EXECUTION_CAPACITY_INSUFFICIENT:-false}" = true ] \
      && [ "$AAP_DEMO_AUTO_SCALE_APD_CPU" = true ] \
      && _full_demo_auto_scale_apd_cpu \
      && _full_demo_apd_capacity_preflight; then
      PRODUCT_DEMOS_DOMAINS="${PRODUCT_DEMOS_DOMAINS:-linux windows network cloud}" \
        workflow_phase product-demos cmd_enable product-demos || return 1
    elif [ "${APD_EXECUTION_CAPACITY_INSUFFICIENT:-false}" = true ]; then
      _full_demo_defer_product_demos_for_capacity || return 1
    else
      _err "Product Demos capacity preflight could not complete safely."
      return 1
    fi

    workflow_phase ollama cmd_enable ollama || return 1
    workflow_phase eda cmd_enable eda || return 1
    AO_LLM_PROVIDER=ollama workflow_phase orchestrator cmd_enable ao || return 1
    if [ "${FULL_DEMO_LIGHTSPEED:-false}" = true ]; then
      workflow_phase lightspeed cmd_enable lightspeed || return 1
    fi

    # enable fleet creates the managed nodes itself (upstream). Point it at the
    # downloadable rhel9 image and the target count so quiet mode does not
    # prompt. When the fleet already has the nodes, it is already enabled too —
    # re-enabling would create duplicate nodes, so skip straight to start.
    if [ "$fleet_nodes" -lt 3 ]; then
      FLEET_IMAGE=rhel9 FLEET_NODE_COUNT=3 workflow_phase fleet-enable cmd_enable fleet || return 1
      fleet_nodes=$(fleet_count 2>/dev/null || echo 0)
      if [ "$fleet_nodes" -lt 3 ]; then
        missing_nodes=$((3 - fleet_nodes))
        workflow_phase fleet-add cmd_fleet add "$missing_nodes" --image rhel9 || return 1
      else
        workflow_remove_planned_phase fleet-add || return 1
      fi
    else
      echo "✓ Fleet already has ${fleet_nodes} node(s); reusing them"
    fi
    workflow_phase fleet-start cmd_fleet start || return 1
    workflow_phase fleet-register cmd_fleet register || return 1

    # The builder distinguishes installed Satellite from a VM awaiting installation.
    if [ "$FULL_DEMO_SATELLITE" = true ]; then
      local satellite_manifest=""
      echo ""
      echo "▸ Creating or refreshing the required Satellite subscription manifest..."
      satellite_manifest=$(workflow_phase satellite-manifest _full_demo_prepare_satellite_manifest) || {
        echo "ERROR: Satellite manifest preparation failed; the Satellite VM was not changed." >&2
        return 1
      }
      echo ""
      echo "▸ Reconciling Satellite installation and importing the prepared subscription manifest..."
      workflow_phase satellite _full_demo_satellite_build "$satellite_manifest" || {
        echo "ERROR: Satellite Build and Configure failed" >&2
        return 1
      }
    fi
  else
    echo ""
    echo "▸ Resuming Satellite from verified prior workflow evidence..."
    workflow_phase satellite _full_demo_satellite_build "$resume_manifest" || {
      echo "ERROR: Satellite Build and Configure failed" >&2
      return 1
    }
    # A resumed Satellite reconciliation can follow a host restart or a
    # previous failure that left retained QEMU nodes stopped.  Satellite
    # registration accepts running nodes only, so restore the existing Fleet
    # runtime and AAP inventory before the common wiring phase reaches it.
    workflow_phase fleet-start cmd_fleet start || return 1
    workflow_phase fleet-register cmd_fleet register || return 1
  fi

  workflow_phase wiring cmd_wire || return 1
  if [ "${FULL_DEMO_LIGHTWELL:-false}" = true ]; then
    FULL_DEMO_LIGHTWELL_DEFERRED=false
    workflow_phase_defer_on_rc lightwell 75 lightwell-deferred \
      "Lightwell was deferred after automatic provisioning retries. Core AAP, AO, Fleet, and Satellite remain available; review the Lightwell command output and Project notifications, then retry aap-demo enable lightwell --prepare." \
      _full_demo_lightwell_enable || return 1
    if [ "$FULL_DEMO_LIGHTWELL_DEFERRED" = true ]; then
      _reports_capture_notification "Lightwell deferred after provisioning retries" \
        "Lightwell did not complete after automatic retries. Core AAP, AO, Fleet, and Satellite remain available. Review the Lightwell command output, then retry aap-demo enable lightwell --prepare." >/dev/null \
        || echo "WARNING: Could not capture the Lightwell provisioning notice locally." >&2
    fi
  fi
  if [ "$FULL_DEMO_SATELLITE" = true ]; then
    # The controller project and task pod have completed the base wiring by
    # now.  Staging the Satellite Demo here avoids racing that reconciliation,
    # including when --lightwell selects Satellite automatically.
    echo ""
    echo "▸ Installing Satellite Demo content..."
    FULL_DEMO_SATELLITE_DEMO_DEFERRED=false
    workflow_phase_defer_on_rc satellite-demo 75 satellite-demo-deferred \
      "Satellite Demo content was deferred because its managed AAP project could not be staged after automatic retries. Core Satellite setup and the remaining full-demo phases continued; retry aap-demo enable product-demo-satellite when AAP is ready." \
      _full_demo_install_satellite_demo || return 1
    if [ "$FULL_DEMO_SATELLITE_DEMO_DEFERRED" = true ]; then
      _reports_capture_notification "Satellite Demo deferred while AAP stages its project" \
        "Satellite Demo content could not stage its managed AAP project after automatic retries. Core Satellite setup and the remaining full-demo phases continued. Retry aap-demo enable product-demo-satellite when AAP is ready." >/dev/null \
        || echo "WARNING: Could not capture the Satellite Demo staging notice locally." >&2
    fi
  fi
  workflow_phase system-info aap_demo_generate_system_info redact || return 1

  echo ""
  _aap_demo_release_operation_lock
  echo "  Installing boot recovery (requires sudo)..."
  FULL_DEMO_BOOT_RECOVERY_DEFERRED=false
  workflow_phase_defer_on_rc boot-recovery 75 boot-recovery-deferred \
    "Boot recovery was deferred because its systemd validation did not complete. The complete demo remains available; review the recovery service output and Project notifications, then retry aap-demo service install." \
    _full_demo_boot_recovery_install || return 1
  if [ "$FULL_DEMO_BOOT_RECOVERY_DEFERRED" = true ]; then
    _reports_capture_notification "Boot recovery deferred" \
      "Boot recovery could not validate its systemd service. The full demo is available now. Review the service output, then retry aap-demo service install." >/dev/null \
      || echo "WARNING: Could not capture the boot recovery notice locally." >&2
  fi
  echo ""
  echo "  Launching the aap-demo dashboard..."
  workflow_phase dashboard cmd_dashboard || return 1
  _aap_demo_auto_console
  workflow_finish || return 1
  echo ""
  echo "✓ Full demo environment is ready"
  echo "  AAP, Product Demos, Automation Orchestrator, Ollama, and three Fleet nodes are configured."
}

cmd_credentials() {
  case "${1:-}" in
    keepalive) bash "${SCRIPT_DIR}/scripts/aap-demo-token-keepalive.sh" "${2:-status}" ;;
    github) cmd_github_credentials "${2:-status}" ;;
    *)
      _err "Usage: aap-demo credentials keepalive [setup|enable|status|disable|run]"
      _err "       aap-demo credentials github [configure|status]"
      return 2
      ;;
  esac
}

# shellcheck source=includes/galaxy-auth.sh
source "${SCRIPT_DIR}/includes/galaxy-auth.sh"

cmd_setup() {
  echo "CRC setup is handled during 'aap-demo create'"
}

_enable_standard_ao() {
  if [ "${AAP_DEMO_SKIP_STANDARD_AO:-false}" = "true" ]; then
    return 0
  fi
  if echo "$(_addons_list)" | grep -qw ao; then
    echo "✓ Automation Orchestrator is already enabled"
    return 0
  fi

  echo ""
  echo "Enabling Automation Orchestrator as part of the standard deployment..."
  cmd_enable ao
}

_ensure_aap_rwx_nfs_storage() {
  local backing_size="${NFS_BACKING_STORAGE_SIZE:-50Gi}"
  local default_sc nfs_ip server_manifest provisioner_manifest events

  [[ "$backing_size" =~ ^([1-9][0-9]*)Gi$ ]] || {
    echo "ERROR: NFS_BACKING_STORAGE_SIZE must be a whole-GiB value (for example, 50Gi)." >&2
    return 1
  }
  kubectl get sc nfs-local-rwx &>/dev/null && return 0

  server_manifest="${SCRIPT_DIR}/config/manifests/nfs-server.yaml"
  provisioner_manifest="${SCRIPT_DIR}/config/manifests/nfs-provisioner.yaml"
  [ -f "$server_manifest" ] && [ -f "$provisioner_manifest" ] || {
    echo "ERROR: Required local NFS storage manifests are missing." >&2
    return 1
  }

  echo "▸ Reconciling missing local NFS RWX storage for Automation Hub..."
  oc adm policy add-scc-to-group privileged system:serviceaccounts:nfs-storage 2>/dev/null || true
  default_sc=$(kubectl get sc -o jsonpath='{.items[?(@.metadata.annotations.storageclass\.kubernetes\.io/is-default-class=="true")].metadata.name}' 2>/dev/null | awk '{print $1}')
  if [ -z "$default_sc" ]; then
    case "${CURRENT_PRESET:-${CRC_PRESET:-microshift}}" in
      openshift) default_sc=crc-csi-hostpath-provisioner ;;
      *) default_sc=topolvm-provisioner ;;
    esac
  fi

  sed -e "s/__DEFAULT_SC__/${default_sc}/g" \
    -e "s/__NFS_BACKING_STORAGE_SIZE__/${backing_size}/g" \
    "$server_manifest" | kubectl apply -f - || return 1
  if ! kubectl wait --for=condition=Available deployment/nfs-server -n nfs-storage --timeout=120s; then
    events=$(kubectl get events -n nfs-storage --field-selector involvedObject.name=nfs-backing-storage \
      --sort-by=.metadata.creationTimestamp -o jsonpath='{range .items[*]}{.reason}{" "}{.message}{"\n"}{end}' 2>/dev/null || true)
    echo "ERROR: Local NFS server did not become ready for RWX storage." >&2
    [ -z "$events" ] || printf '%s\n' "$events" | tail -n 5 | sed 's/^/  /' >&2
    return 1
  fi

  nfs_ip=$(kubectl get svc nfs-server -n nfs-storage -o jsonpath='{.spec.clusterIP}' 2>/dev/null || true)
  [ -n "$nfs_ip" ] || {
    echo "ERROR: Local NFS server has no ClusterIP; cannot create the RWX provisioner." >&2
    return 1
  }
  sed "s/__NFS_SERVER_IP__/${nfs_ip}/g" "$provisioner_manifest" | kubectl apply -f - || return 1
  kubectl wait --for=condition=Available deployment/nfs-provisioner -n nfs-storage --timeout=120s || return 1
  kubectl get sc nfs-local-rwx &>/dev/null || {
    echo "ERROR: NFS provisioner became available but did not create nfs-local-rwx." >&2
    return 1
  }
  echo "✓ nfs-local-rwx StorageClass is ready for Automation Hub file storage"
}

_verify_aap_storage_prerequisites() {
  local cr_name="${CR:-minimal}"
  local cr_file="${SCRIPT_DIR}/config/crs/aap-${cr_name}.yaml"

  # Let create_aap_instance report a missing CR file with its existing error.
  [ -f "$cr_file" ] || return 0

  # Only the CRs that explicitly request RWX NFS storage need this check.
  if ! grep -Eq '^[[:space:]]*file_storage_storage_class:[[:space:]]*nfs-local-rwx[[:space:]]*$' "$cr_file"; then
    return 0
  fi

  if kubectl get sc nfs-local-rwx &>/dev/null; then
    return 0
  fi

  echo "AAP CR '${cr_name}' requires nfs-local-rwx; reconciling the local storage layer before deploy."
  _ensure_aap_rwx_nfs_storage || return 1
}

cmd_deploy() {
  aap_demo_configure_aap_version "$AAP_VERSION" || exit 1

  # Show notice/disclaimer
  if [ "$QUIET" != "true" ] && [ "${AAP_DEMO_NOTICE_SHOWN:-}" != "1" ]; then
    bash "${SCRIPT_DIR}/includes/aap-demo-notice.sh" || true
    AAP_DEMO_NOTICE_SHOWN=1
  fi

  # Ensure OpenShift Local is running
  local crc_state
  crc_state=$(infra_get_state 2>/dev/null || echo "not_created")
  if [ "$crc_state" = "not_created" ]; then
    echo "No cluster found. Creating one first..."
    cmd_create
  elif [ "$crc_state" = "stopped" ]; then
    echo "Cluster is stopped. Starting..."
    _start_crc_cluster
  fi

  install_ingress_ca_trust

  # anyuid and privileged SCCs granted in setup_namespace() for all SAs in the namespace
  echo ""
  printf "\033[1maap-demo deploy\033[0m - Deploying AAP to OpenShift Local...\n"
  echo ""
  echo "Infrastructure: OpenShift Local"
  if ! kubectl cluster-info &>/dev/null; then
    echo "ERROR: Cannot connect to cluster"
    echo "  Current context: $(kubectl config current-context 2>/dev/null || echo 'none')"
    echo "  Check your KUBECONFIG or use --context flag"
    exit 1
  fi
  echo "Connected to: $(kubectl config current-context 2>/dev/null)"
  echo ""

  # Verify CRC version matches required version
  _verify_crc_version || exit 1

  # The API can be available while OVN is still crash-looping. Do not create
  # OLM/AAP workloads until the cluster CNI can create pod sandboxes.
  _wait_for_ovn_ready || exit 1

  # Check if AAP already exists — skip OLM and the full deploy if so
  if [ "$FORCE" != "true" ]; then
    AAP_EXISTS=$(kubectl get aap -n "$NAMESPACE" 2>/dev/null | grep -v NAME | head -1 | awk '{print $1}' || true)
    if [ -n "$AAP_EXISTS" ]; then
      echo ""
      echo "✓ AAP instance '$AAP_EXISTS' already exists in namespace $NAMESPACE"
      echo "  Skipping installation, validating existing deployment..."
      echo "  (Use FORCE=true to reinstall)"
      echo ""
      _patch_gateway_capability
      watch_aap || return 1
      _enable_standard_ao || return 1
      aap_demo_generate_system_info redact || return 1
      return 0
    fi
  fi

  _verify_aap_storage_prerequisites || exit 1

  # Restore any cache left by a previous destroy before OLM and AAP begin
  # pulling images. The cluster and CNI must be ready first so the cache loader
  # can safely import images into the MicroShift runtime.
  # This is independent of the local-cache addon setting so a destroy/create
  # cycle does not require re-enabling the addon first.
  _load_local_cache

  # Install OLM if not present (OpenShift Local doesn't include it)
  if ! KUBECONFIG="${KUBECONFIG:-$(aap_demo_resolve_kubeconfig)}" bash "${SCRIPT_DIR}/addons/olm/deploy.sh"; then
    printf "\n\033[1;31mERROR: OLM installation failed\033[0m\n"
    printf "OLM is required for AAP deployments. Please fix OLM before continuing.\n"
    printf "Try: \033[1maap-demo enable olm\033[0m\n\n"
    exit 1
  fi

  # Refresh kubeconfig before deploy (certs may have changed during OLM install)
  _verify_cluster || exit 1

  # Deploy selected AAP version.
  deploy_latest || return 1
  _enable_standard_ao || return 1
  aap_demo_generate_system_info redact
}

# -----------------------------------------------------------------------------
# Helper functions
# -----------------------------------------------------------------------------

patch_operator_serviceaccounts() {
  if [ -n "$PULL_SECRET" ]; then
    echo ""
    echo "Patching operator ServiceAccounts with pull secret..."
    sleep 5
    for sa in $(kubectl get serviceaccount -n "$NAMESPACE" -o name 2>/dev/null | grep -E 'operator|controller' | sed 's|serviceaccount/||'); do
      kubectl patch serviceaccount "$sa" -n "$NAMESPACE" \
        -p '{"imagePullSecrets": [{"name": "redhat-operators-pull-secret"}]}' 2>/dev/null || true
    done
    echo "  ✓ Operator ServiceAccounts patched"
  fi
}

deploy_latest() {
  aap_demo_configure_aap_version "$AAP_VERSION" || exit 1

  # Check disk space before deploying (latest catalog images are large)
  _check_disk_space || exit 1
  aap_demo_resource_preflight "AAP deployment" \
    "${AAP_DEPLOY_MIN_CPU_M:-2000}" "${AAP_DEPLOY_MIN_MEMORY_MI:-6144}" || exit 1

  echo ""
  echo "Deploying AAP from latest catalog..."
  echo "  Version: $AAP_VERSION"
  echo "  Namespace: $NAMESPACE"
  echo ""

  # Auto-detect OCP version from CRC status (e.g. 4.22.0 → 4.22)
  if [ -z "${AAP_OCP_VERSION:-}" ]; then
    _crc_status_json=$(crc status -o json 2>/dev/null || echo '{}')
    _crc_ocp_version=$(aap_demo_json_value openshiftVersion "$_crc_status_json" 2>/dev/null || true)
    if [[ "$_crc_ocp_version" =~ ^([0-9]+\.[0-9]+) ]]; then
      AAP_OCP_VERSION="${BASH_REMATCH[1]}"
    else
      AAP_OCP_VERSION="4.20"
    fi
  fi

  # Validate OCP version format
  if ! [[ "$AAP_OCP_VERSION" =~ ^[0-9]+\.[0-9]+$ ]]; then
    echo "ERROR: Invalid AAP_OCP_VERSION: '$AAP_OCP_VERSION' (expected format: X.Y, e.g. 4.22)"
    exit 1
  fi

  # Setup namespace (creates aap-operator namespace + pull secret)
  setup_namespace
  verify_coredns

  # Relax container signature policy for operator index images (MicroShift 4.22+
  # enforces GPG signatures but the index images may fail verification).
  # Demo-only: disables signature verification for registry.redhat.io on the VM.
  # shellcheck source=includes/infra-crc.sh
  source "${SCRIPT_DIR}/includes/infra-crc.sh" 2>/dev/null || true
  # shellcheck source=includes/olm-catalog-signature.sh
  source "${SCRIPT_DIR}/includes/olm-catalog-signature.sh"
  _deploy_preset="$(aap_demo_detect_crc_preset)"
  if [ "$_deploy_preset" = "microshift" ] && needs_signature_policy_relaxation; then
    echo ""
    echo "Relaxing container signature policy for registry.redhat.io (MicroShift 4.22+)..."
    refresh_crc_ssh_config 2>/dev/null || true
    if ! maybe_relax_redhat_registry_signature_policy; then
      echo "  WARNING: Could not relax signature policy — catalog pull may fail"
      echo "  Try: crc start && aap-demo ssh   # verify VM SSH works, then re-run deploy"
    fi
  fi

  # Create CatalogSource in aap-operator namespace
  # (not openshift-marketplace — upstream OLM doesn't create pods there on OpenShift Local)
  echo ""
  _catalog_image="registry.redhat.io/redhat/redhat-operator-index:v${AAP_OCP_VERSION}"
  _cached_catalog_image="$(_cached_operator_catalog_ref "$AAP_OCP_VERSION" "$AAP_VERSION")"
  _existing_catalog_address=$(kubectl get catalogsource redhat-operators -n "$NAMESPACE" \
    -o jsonpath='{.spec.address}' 2>/dev/null || true)
  _managed_catalog_address="redhat-operators-registry.${NAMESPACE}.svc:50051"
  if [ "$_existing_catalog_address" = "$_managed_catalog_address" ] \
    || { [ -z "$_existing_catalog_address" ] \
      && [ "$_deploy_preset" = "microshift" ] \
      && needs_signature_policy_relaxation; }; then
    # The 4.22 index can need over two minutes to initialize; OLM's generated
    # catalog pod has a fixed, shorter startup probe and restarts indefinitely.
    echo "Creating catalog registry with extended startup probe (OCP $AAP_OCP_VERSION)..."
    sed -e "s|image: registry.redhat.io/redhat/redhat-operator-index:v[0-9.]*|image: ${_cached_catalog_image:-$_catalog_image}|" \
      -e "s|namespace: aap-operator|namespace: $NAMESPACE|g" \
      "${SCRIPT_DIR}/config/olm/catalog-registry.yaml" | kubectl apply -f - || exit 1
    sed -e "s|namespace: aap-operator|namespace: $NAMESPACE|" \
      -e "s|address: redhat-operators-registry.aap-operator.svc:50051|address: ${_managed_catalog_address}|" \
      "${SCRIPT_DIR}/config/olm/catalogsource-address.yaml" | kubectl apply -f - || exit 1
  elif [ -n "$_existing_catalog_address" ]; then
    echo "Using existing external CatalogSource: $_existing_catalog_address"
  else
    if [ -n "$_cached_catalog_image" ]; then
      _catalog_image="$_cached_catalog_image"
      echo "Creating CatalogSource from cached digest (OCP $AAP_OCP_VERSION)..."
    else
      echo "Creating CatalogSource (OCP $AAP_OCP_VERSION)..."
    fi
    sed -e "s|image: registry.redhat.io/redhat/redhat-operator-index:v[0-9.]*|image: ${_catalog_image}|" \
      -e "s|namespace: aap-operator|namespace: $NAMESPACE|" \
      "${SCRIPT_DIR}/config/olm/catalogsource.yaml" | kubectl apply -f -
  fi

  # Wait for CatalogSource — skip if already READY
  _catsrc_status=$(kubectl get catalogsource redhat-operators -n "$NAMESPACE" \
    -o jsonpath='{.status.connectionState.lastObservedState}' 2>/dev/null || echo "")
  if [ "$_catsrc_status" = "READY" ]; then
    echo "  ✓ CatalogSource already ready"
    CATSRC_READY=true
  else
    echo ""
    echo "Waiting for CatalogSource to be ready..."
    echo "  (The operator index is multi-GB; this can take 10+ minutes on first pull)"
    if wait_for_catalog_ready "$NAMESPACE"; then
      echo "  ✓ CatalogSource is ready"
      CATSRC_READY=true
    else
      echo "✗ CatalogSource not ready after $(catalog_wait_timeout_seconds)s"
      echo "  Check: kubectl describe pods -n $NAMESPACE"
      exit 1
    fi
  fi

  # Create OperatorGroup
  echo ""
  echo "Creating OperatorGroup..."
  sed -e "s|namespace: aap|namespace: $NAMESPACE|g" \
    -e "s|name: aap-og|name: ${NAMESPACE}-og|" \
    -e "s|- aap|- $NAMESPACE|" \
    "${SCRIPT_DIR}/config/olm/operatorgroup.yaml" | kubectl apply -f -

  # Create Subscription
  echo ""
  echo "Creating Subscription..."
  sed -E -e "s|namespace: aap|namespace: $NAMESPACE|" \
    -e "s|channel: stable-2\.[0-9]+|channel: $AAP_CHANNEL|" \
    "${SCRIPT_DIR}/config/olm/subscription.yaml" | kubectl apply -f -

  # OLM creates the operator deployment asynchronously after the Subscription
  # is applied. Rewrite immediately, then repeat during the CSV wait so a
  # cached digest is applied as soon as the generated workload appears.
  _rewrite_local_cache_refs

  # Wait for CSV
  echo ""
  echo "Waiting for CSV to be created..."
  CSV_NAME=""
  for i in $(seq 1 60); do
    _rewrite_local_cache_refs
    CSV_NAME=""
    while IFS= read -r _csv_name; do
      if aap_demo_csv_matches_aap_version "$_csv_name"; then
        CSV_NAME="$_csv_name"
        break
      fi
    done < <(kubectl get csv -n "$NAMESPACE" -o name 2>/dev/null \
      | sed 's|^clusterserviceversion.operators.coreos.com/||')
    if [ -n "$CSV_NAME" ]; then
      echo "Found CSV: $CSV_NAME"
      break
    fi
    echo "  Waiting for CSV... ($i/60)"
    sleep 10
  done

  if [ -z "$CSV_NAME" ]; then
    echo "✗ CSV not found after 10 minutes"
    echo "Check: kubectl get subscription -n $NAMESPACE"
    exit 1
  fi

  # Wait for CSV to succeed
  echo ""
  echo "Waiting for CSV to reach Succeeded phase..."
  kubectl wait --for=jsonpath='{.status.phase}'=Succeeded csv/"$CSV_NAME" -n "$NAMESPACE" --timeout=600s || true

  create_aap_instance

  # Watch deployment
  watch_aap
}

verify_coredns() {
  local corefile
  corefile=$(kubectl get configmap dns-default -n openshift-dns -o jsonpath='{.data.Corefile}' 2>/dev/null || echo "")
  if [ -z "$corefile" ]; then
    return 0
  fi

  local _needs_fix=false
  if [[ "$corefile" == *"rewrite"*"router-internal-default"* ]]; then
    if [[ "$corefile" == *"baseDomain:"* ]]; then
      printf "  \033[1;33mCoreDNS rewrite rule is malformed — fixing...\033[0m\n"
      _needs_fix=true
    fi
  else
    printf "  CoreDNS missing rewrite rule — configuring...\n"
    _needs_fix=true
  fi

  if [ "$_needs_fix" = true ] && [ -f "${SCRIPT_DIR}/includes/crc-create.sh" ]; then
    bash -c "
      AAP_DEMO_CONFIGURE_COREDNS_ONLY=1
      source '${SCRIPT_DIR}/includes/crc-create.sh'
      configure_coredns
    " || {
      printf "  \033[1;33mWARNING: CoreDNS auto-fix failed\033[0m\n"
      echo "  Run 'aap-demo create' to configure CoreDNS manually."
    }
  fi
}

_grant_sccs() {
  local ns="$1"
  local _rc=0
  if command -v oc &>/dev/null; then
    local _scc_output
    _scc_output=$(oc adm policy add-scc-to-group anyuid "system:serviceaccounts:${ns}" 2>&1) || {
      _err "Failed to grant anyuid SCC to namespace ${ns}"
      echo "  oc output: $_scc_output"
      echo "  Fix manually: oc adm policy add-scc-to-group anyuid system:serviceaccounts:${ns}"
      _rc=1
    }
    _scc_output=$(oc adm policy add-scc-to-group privileged "system:serviceaccounts:${ns}" 2>&1) || {
      _err "Failed to grant privileged SCC to namespace ${ns}"
      echo "  oc output: $_scc_output"
      echo "  Fix manually: oc adm policy add-scc-to-group privileged system:serviceaccounts:${ns}"
      _rc=1
    }
  else
    # Fallback: apply SCCs via kubectl (OpenShift Local where oc may not be available)
    echo "  'oc' not found — granting SCCs via kubectl..."
    for scc_name in anyuid privileged; do
      local crb_name="system:openshift:scc:${scc_name}:${ns}"
      if ! kubectl get clusterrolebinding "$crb_name" &>/dev/null; then
        kubectl create clusterrolebinding "$crb_name" \
          --clusterrole="system:openshift:scc:${scc_name}" \
          --group="system:serviceaccounts:${ns}" 2>&1 || {
          _err "Failed to create ClusterRoleBinding for ${scc_name} SCC"
          _rc=1
        }
      fi
    done
  fi
  return $_rc
}

setup_namespace() {
  echo "Setting up namespace..."
  # If namespace is terminating, wait for it to finish (max 30s) then force-clear
  local _ns_status
  _ns_status=$(kubectl get namespace "$NAMESPACE" -o jsonpath='{.status.phase}' 2>/dev/null || echo "")
  if [ "$_ns_status" = "Terminating" ]; then
    echo "  Namespace $NAMESPACE is terminating, waiting..."
    for i in $(seq 1 15); do
      sleep 2
      _ns_status=$(kubectl get namespace "$NAMESPACE" -o jsonpath='{.status.phase}' 2>/dev/null || echo "")
      [ "$_ns_status" != "Terminating" ] && break
    done
    # Force-clear if still stuck
    if [ "$_ns_status" = "Terminating" ]; then
      echo "  Force-clearing stuck namespace..."
      kubectl get namespace "$NAMESPACE" -o json 2>/dev/null \
        | aap_demo_json_clear_namespace_finalizers \
        | kubectl replace --raw "/api/v1/namespaces/$NAMESPACE/finalize" -f - 2>/dev/null || true
      sleep 2
    fi
  fi
  kubectl create namespace "$NAMESPACE" --dry-run=client -o yaml | kubectl apply -f - >/dev/null

  # Grant SCCs — required for pods to bind privileged ports
  if ! command -v oc &>/dev/null && command -v crc &>/dev/null; then
    local _crc_oc_path
    _crc_oc_path=$(crc oc-env 2>/dev/null | grep 'PATH=' | sed 's/.*PATH="\([^:]*\):.*/\1/' | head -1)
    [ -n "$_crc_oc_path" ] && [ -d "$_crc_oc_path" ] && export PATH="$_crc_oc_path:$PATH"
  fi
  _grant_sccs "$NAMESPACE"
  kubectl label namespace "$NAMESPACE" \
    pod-security.kubernetes.io/enforce=privileged \
    pod-security.kubernetes.io/audit=privileged \
    pod-security.kubernetes.io/warn=privileged --overwrite

  # Create pull secret
  PULL_SECRET=$(aap_demo_pull_secret_get 2>/dev/null || true)

  if [ -n "$PULL_SECRET" ]; then
    echo "Using pull secret from encrypted Vault"
    kubectl create secret generic redhat-operators-pull-secret \
      --from-file=.dockerconfigjson=/dev/fd/3 \
      --type=kubernetes.io/dockerconfigjson \
      -n "$NAMESPACE" \
      --dry-run=client -o yaml 3< <(printf '%s' "$PULL_SECRET") \
      | kubectl apply -f - >/dev/null

    # Add pull secret to default ServiceAccount (merge, don't replace)
    # This ensures pods using the default SA (e.g., postgres, redis) can pull images
    echo "Adding imagePullSecrets to default ServiceAccount..."
    EXISTING_SECRETS=$(kubectl get serviceaccount default -n "$NAMESPACE" -o jsonpath='{.imagePullSecrets[*].name}' 2>/dev/null || echo "")
    if echo "$EXISTING_SECRETS" | grep -q "redhat-operators-pull-secret"; then
      echo "  ✓ Pull secret already attached to default SA"
    else
      # Build merged imagePullSecrets array
      SECRETS_JSON='[{"name": "redhat-operators-pull-secret"}'
      for secret in $EXISTING_SECRETS; do
        SECRETS_JSON="${SECRETS_JSON}, {\"name\": \"${secret}\"}"
      done
      SECRETS_JSON="${SECRETS_JSON}]"
      kubectl patch serviceaccount default -n "$NAMESPACE" \
        -p "{\"imagePullSecrets\": ${SECRETS_JSON}}" 2>/dev/null || true
      echo "  ✓ Pull secret added to default SA"
    fi
  else
    echo "WARNING: No pull secret found"
  fi
}

deploy_operator_sdk() {
  local bundle_img="$1"

  echo ""
  echo "Running operator-sdk bundle..."

  # Check for operator-sdk
  if ! command -v operator-sdk >/dev/null 2>&1; then
    echo "ERROR: operator-sdk not found"
    echo "Install with: brew install operator-sdk"
    exit 1
  fi

  operator-sdk run bundle "$bundle_img" \
    --namespace "$NAMESPACE" \
    --security-context-config restricted \
    --timeout 10m \
    --pull-secret-name redhat-operators-pull-secret
}

_load_local_cache() {
  if [ "${AAP_DEMO_SKIP_CACHE:-false}" = "true" ]; then
    echo "Skipping local image cache (AAP_DEMO_SKIP_CACHE=true)"
    return 0
  fi
  # Loading is safe and quiet when no cache exists. Always check so a
  # destroy/create cycle can reuse a cache even though destroy clears addons.
  AAP_DEMO_LOCAL_CACHE_QUIET=1 bash "${SCRIPT_DIR}/addons/local-cache/deploy.sh" load
}

_cached_operator_catalog_ref() {
  [ "${AAP_DEMO_SKIP_CACHE:-false}" = "true" ] && return 0
  AAP_DEMO_LOCAL_CACHE_QUIET=1 bash "${SCRIPT_DIR}/addons/local-cache/deploy.sh" \
    catalog-ref "$1" "${2:-$AAP_VERSION}" 2>/dev/null || true
}

_rewrite_local_cache_refs() {
  [ "${AAP_DEMO_SKIP_CACHE:-false}" = "true" ] && return 0
  # Operators publish image references in generated workload templates. Keep
  # those templates aligned with the platform digests imported from cache.
  AAP_DEMO_LOCAL_CACHE_QUIET=1 bash "${SCRIPT_DIR}/addons/local-cache/deploy.sh" rewrite || true
}

_ensure_aap_storage_pvcs() {
  local cr_file="$1"
  local aap_name ns manifest

  aap_name=$(grep '^  name:' "$cr_file" 2>/dev/null | head -1 | awk '{print $2}')
  [ -n "$aap_name" ] || aap_name="aap"
  ns="${NAMESPACE:-aap-operator}"

  if ! kubectl get sc nfs-local-rwx &>/dev/null; then
    return 0
  fi

  manifest="${SCRIPT_DIR}/config/manifests/aap-storage-pvcs.yaml"
  if [ ! -f "$manifest" ]; then
    echo "  ⚠ Storage PVC manifest not found — postgres may use cluster default StorageClass"
    return 0
  fi

  echo "  Ensuring postgres and hub-redis PVCs use nfs-local-rwx..."
  sed -e "s/__NAMESPACE__/${ns}/g" -e "s/__AAP_NAME__/${aap_name}/g" "$manifest" | kubectl apply -f -
}

create_aap_instance() {
  echo ""
  echo "Creating AAP instance..."

  # Determine CR file (default: minimal, can override with CR=name)
  local cr_name="${CR:-minimal}"
  local cr_file="${SCRIPT_DIR}/config/crs/aap-${cr_name}.yaml"

  if [ ! -f "$cr_file" ]; then
    echo "ERROR: CR file not found: $cr_file"
    echo "Available CRs:"
    ls -1 "${SCRIPT_DIR}/config/crs/" | sed 's/aap-//; s/.yaml//'
    exit 1
  fi

  _ensure_aap_storage_pvcs "$cr_file"

  # For noingress CRs, substitute PUBLIC_URL placeholder
  if [[ "$cr_name" == *"noingress"* ]]; then
    # Auto-construct URL from POD_NAME, POD_NAMESPACE, BASE_DOMAIN if PUBLIC_URL not provided
    if [ -z "$PUBLIC_URL" ]; then
      if [ -n "$POD_NAME" ] && [ -n "$POD_NAMESPACE" ] && [ -n "$BASE_DOMAIN" ]; then
        PUBLIC_URL="https://aap-${POD_NAME}-${POD_NAMESPACE}.${BASE_DOMAIN}"
        echo "Auto-constructed PUBLIC_URL: $PUBLIC_URL"
      else
        echo "ERROR: PUBLIC_URL required for noingress CR"
        echo ""
        echo "Option 1 - Full URL:"
        echo "  aap-demo deploy CR=minimal-noingress PUBLIC_URL=https://aap.apps.example.com"
        echo ""
        echo "Option 2 - Auto-construct from components:"
        echo "  aap-demo deploy CR=minimal-noingress POD_NAME=engkube-runner POD_NAMESPACE=engkube BASE_DOMAIN=apps.ocp.rdu.eng.ansible.com"
        echo "  -> https://aap-engkube-runner-engkube.apps.ocp.rdu.eng.ansible.com"
        exit 1
      fi
    fi
    echo "Using CR: $cr_name with PUBLIC_URL=$PUBLIC_URL"
    sed "s|__PUBLIC_BASE_URL__|${PUBLIC_URL}|g" "$cr_file" | kubectl apply -f - -n "$NAMESPACE"
  else
    echo "Using CR: $cr_name"
    if [ "$(aap_demo_detect_crc_preset)" = "openshift" ]; then
      kubectl apply -f "$cr_file" -n "$NAMESPACE"
    else
      # Inject route_host for nip.io domain resolution
      awk -v host="aap-hub-${NAMESPACE}.$(aap_demo_route_domain)" \
        '/storage_type: file/{print; print "    route_host: " host; next} {print}' \
        "$cr_file" | kubectl apply -f - -n "$NAMESPACE"
    fi
  fi

  # Patch gateway deployment for OpenShift Local compatibility
  # The gateway pod needs NET_BIND_SERVICE capability but the operator
  # doesn't add it. On full OpenShift the privileged SCC grants all
  # capabilities automatically, but on OpenShift Local the SCC admission
  # controller picks restricted-v2 which doesn't include it.
  _patch_gateway_capability
}

_patch_gateway_capability() {
  local aap_name
  aap_name=$(kubectl get aap -n "$NAMESPACE" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || echo "")
  [ -z "$aap_name" ] && return 0

  local deploy_name="${aap_name}-gateway"
  echo ""
  echo "Waiting for gateway deployment..."

  # Wait for gateway deployment to appear (operator creates it during reconciliation)
  local attempts=0
  while ! kubectl get deployment "$deploy_name" -n "$NAMESPACE" &>/dev/null; do
    attempts=$((attempts + 1))
    if [ "$attempts" -gt 60 ]; then
      echo "  ⚠ Gateway deployment not found after 5 minutes — skipping capability patch"
      return 0
    fi
    sleep 5
  done

  # Scale to 1 immediately — before capability patch — to prevent concurrent
  # migration race when 2+ replicas spin up simultaneously on fast systems.
  local current_replicas
  current_replicas=$(kubectl get deployment "$deploy_name" -n "$NAMESPACE" -o jsonpath='{.spec.replicas}' 2>/dev/null || echo "")
  if [ "$current_replicas" != "1" ]; then
    echo "  Setting gateway replicas to 1 (prevents concurrent migration race condition)..."
    if kubectl patch deployment "$deploy_name" -n "$NAMESPACE" --type=merge -p '{"spec":{"replicas":1}}' &>/dev/null; then
      echo "  ✓ Gateway replicas set to 1"
    else
      echo "  ⚠ Gateway replica patch failed — migration race may occur"
    fi
  fi

  # Reconcile both OpenShift Local security-context requirements together so
  # an existing capability does not prevent supplemental groups from being set.
  # OpenShift Local's restricted SCC also needs supplemental group 0 for the
  # gateway's supervisord socket.
  local existing_caps existing_supplemental_groups
  existing_caps=$(kubectl get deployment "$deploy_name" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.containers[?(@.name=="api")].securityContext.capabilities.add}' 2>/dev/null || echo "")
  existing_supplemental_groups=$(kubectl get deployment "$deploy_name" -n "$NAMESPACE" -o jsonpath='{.spec.template.spec.securityContext.supplementalGroups}' 2>/dev/null || echo "")

  local needs_capability=true needs_supplemental_group=true
  if [[ "$existing_caps" == *"NET_BIND_SERVICE"* ]]; then
    needs_capability=false
  fi
  if [[ "$existing_supplemental_groups" == *"0"* ]]; then
    needs_supplemental_group=false
  fi

  if [ "$needs_capability" = false ] && [ "$needs_supplemental_group" = false ]; then
    echo "  ✓ Gateway security context already configured"
    return 0
  fi

  echo "  Patching gateway security context (NET_BIND_SERVICE + supplementalGroups [0])..."
  if kubectl patch deployment "$deploy_name" -n "$NAMESPACE" --type=strategic \
    -p '{"spec":{"strategy":{"type":"Recreate","rollingUpdate":null},"template":{"spec":{"securityContext":{"supplementalGroups":[0]},"containers":[{"name":"api","securityContext":{"capabilities":{"add":["NET_BIND_SERVICE"]}}}]}}}}' &>/dev/null; then
    echo "  ✓ Gateway patched — pod will restart with the required security context"
  else
    echo "  ⚠ Gateway security-context patch failed — gateway may crash with EACCES"
    return 1
  fi
  aap_demo_wait_deployment "$NAMESPACE" "$deploy_name" 10m
}

watch_aap() {
  NAMESPACE="${NAMESPACE:-aap-operator}"
  export KUBECONFIG="${KUBECONFIG:-$(aap_demo_resolve_kubeconfig)}"

  TIMEOUT=3600 # 60 minutes
  INTERVAL=10  # seconds between refreshes
  WATCH_START=$(date +%s)
  AAP_DEMO_AUTO_SCALE_AAP_CPU="${AAP_DEMO_AUTO_SCALE_AAP_CPU:-true}"
  case "$AAP_DEMO_AUTO_SCALE_AAP_CPU" in true | false) ;; *)
    echo "ERROR: AAP_DEMO_AUTO_SCALE_AAP_CPU must be true or false; set it in ${AAP_DEMO_CONFIG}." >&2
    return 1
    ;;
  esac
  local deploy_cpu_recovery_attempted=false pending_cpu_m

  while true; do
    _rewrite_local_cache_refs
    # clear requires TERM to be set (fails in nohup/cron)
    if [ -n "${TERM:-}" ] && [ "$TERM" != "dumb" ]; then
      clear
    fi

    # Calculate elapsed time
    NOW=$(date +%s)
    ELAPSED=$((NOW - WATCH_START))

    # Get cluster info
    CLUSTER=$(kubectl config current-context 2>/dev/null || echo "unknown")

    echo "=== AAP Deployment Status (${ELAPSED}s elapsed) ==="
    echo "Cluster: $CLUSTER | Namespace: $NAMESPACE"
    echo "Press Ctrl+C to exit"
    echo ""

    # AAP CR status
    echo "AAP CR:"
    kubectl get aap -n "$NAMESPACE" 2>/dev/null || echo "  No AAP CR found"
    echo ""

    # AAP conditions
    echo "Conditions:"
    kubectl get aap -n "$NAMESPACE" -o jsonpath='{.items[*].status.conditions}' 2>/dev/null \
      | jq -r '.[] | "  \(.type): \(.status) - \(.reason // .message // "n/a")"' 2>/dev/null || echo "  No status yet"
    echo ""

    # Pods
    echo "Pods:"
    kubectl get pods -n "$NAMESPACE" 2>/dev/null || echo "  No pods found"
    echo ""

    # Routes
    echo "Routes:"
    kubectl get route -n "$NAMESPACE" 2>/dev/null || echo "  No routes found"
    echo ""

    # Check if deployment is complete. AAP 2.7 reports a terminal
    # Successful=False/reason=Successful alongside Running=True.
    SUCCESSFUL=$(kubectl get aap -n "$NAMESPACE" -o jsonpath='{.items[0].status.conditions[?(@.type=="Successful")].status}' 2>/dev/null || echo "")
    RUNNING=$(kubectl get aap -n "$NAMESPACE" -o jsonpath='{.items[0].status.conditions[?(@.type=="Running")].status}' 2>/dev/null || echo "")
    SUCCESSFUL_REASON=$(kubectl get aap -n "$NAMESPACE" -o jsonpath='{.items[0].status.conditions[?(@.type=="Successful")].reason}' 2>/dev/null || echo "")
    FAILURE=$(kubectl get aap -n "$NAMESPACE" -o jsonpath='{.items[0].status.conditions[?(@.type=="Failure")].status}' 2>/dev/null || echo "")
    if aap_condition_is_complete "$SUCCESSFUL" "$RUNNING" "$SUCCESSFUL_REASON" "$FAILURE"; then
      echo "✓ AAP deployment successful!"
      echo ""
      # Show CSV and namespace
      CSV_NAME=$(kubectl get csv -n "$NAMESPACE" -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)
      if [ -n "$CSV_NAME" ]; then
        echo "CSV: $CSV_NAME"
      fi
      echo "Namespace: $NAMESPACE"
      echo ""
      AAP_URL=$(kubectl get route -n "$NAMESPACE" -o jsonpath='{.items[0].spec.host}' 2>/dev/null || echo "(route not found)")
      echo "AAP UI: https://$AAP_URL"
      echo ""
      echo "Username: admin"
      echo "Password: hidden (run 'aap-demo status --show-secrets' in a terminal)"
      echo ""

      _aap_demo_run_addon_wire || true
      return 0
    fi

    pending_cpu_m=$(_aap_deploy_pending_cpu_m 2>/dev/null || echo 0)
    if [ "$pending_cpu_m" -gt 0 ] && [ "$deploy_cpu_recovery_attempted" = false ]; then
      deploy_cpu_recovery_attempted=true
      if [ "$AAP_DEMO_AUTO_SCALE_AAP_CPU" = true ] \
        && _aap_demo_auto_scale_deploy_cpu "$pending_cpu_m"; then
        continue
      fi
      echo "ERROR: AAP deployment has ${pending_cpu_m}m of unschedulable CPU requests and automatic recovery could not safely add capacity." >&2
      echo "  The workflow is stopping instead of waiting until timeout. Free capacity or increase CRC CPUs, then rerun the approved profile." >&2
      return 1
    fi

    # The operator retains Failure=True from a previous reconciliation while a
    # replacement reconciliation reports Running=True. Do not turn that stale
    # status into a new workflow failure while the operator is actively making
    # progress after an automatic recovery.
    if [ "$FAILURE" = True ] && [ "$RUNNING" != True ]; then
      echo "ERROR: AAP reported a failed reconciliation; see the conditions and pod events above." >&2
      return 1
    fi

    # Check timeout
    if [ "$ELAPSED" -ge "$TIMEOUT" ]; then
      echo "WARNING: Deployment not complete after 60 minutes"
      echo "Check: kubectl get aap -n $NAMESPACE -o yaml"
      return 1
    fi

    sleep "$INTERVAL"
  done
}

# ---------------------------------------------------------------------------
# Fleet nodes: managed RHEL VMs for AAP demos (addon)
# ---------------------------------------------------------------------------

# cmd_fleet and its QEMU backend moved to includes/cmd-fleet.sh

# A pip/pipx entry point: an .exe launcher on Windows, a python shebang, or
# pip's /bin/sh wrapper that execs python, written when the interpreter path
# has a space or is too long for a shebang (pipx on macOS).
_fleet_is_python_entry_point() {
  local first="" second=""
  case "$1" in
    *.exe) return 0 ;;
  esac
  [ -f "$1" ] || return 1
  { IFS= read -r first && IFS= read -r second; } <"$1" 2>/dev/null || true
  case "$first" in
    '#!'*python*) return 0 ;;
  esac
  case "$first" in
    '#!/bin/sh'*) case "$second" in "'''exec' "*python*) return 0 ;; esac ;;
  esac
  return 1
}

_fleet_delegate_v2() {
  local python_bin=""
  local candidate
  local forwarded=("$@")

  if [ -n "${KUBECTL_CONTEXT:-}" ]; then
    forwarded=(--context "$KUBECTL_CONTEXT" "${forwarded[@]}")
  fi
  if [ -n "${KUBECTL_KUBECONFIG:-}" ]; then
    forwarded=(--kubeconfig "$KUBECTL_KUBECONFIG" "${forwarded[@]}")
  fi

  if [ -n "${AAP_DEMO_PYTHON:-}" ] && command -v "$AAP_DEMO_PYTHON" >/dev/null 2>&1; then
    if "$AAP_DEMO_PYTHON" -c 'import yaml' >/dev/null 2>&1; then
      python_bin="$AAP_DEMO_PYTHON"
    fi
  fi

  # A retained pipx/pip planning CLI is installed as aap-demo-v2 when this
  # complete installer takes the public aap-demo name. Fall back to a Python
  # aap-demo only for older installations where this Bash command is not on
  # PATH. Only a Python entry point counts; shell wrappers are skipped.
  if [ -z "$python_bin" ]; then
    for candidate_name in aap-demo-v2 aap-demo; do
      candidate=$(command -v "$candidate_name" 2>/dev/null || true)
      if [ -n "$candidate" ] && _fleet_is_python_entry_point "$candidate"; then
        "$candidate" "${forwarded[@]}"
        return
      fi
    done
  fi

  for candidate in "${SCRIPT_DIR}/.venv/bin/python" "${SCRIPT_DIR}/.venv/bin/python3"; do
    if [ -z "$python_bin" ] && [ -x "$candidate" ] && "$candidate" -c 'import yaml' >/dev/null 2>&1; then
      python_bin="$candidate"
    fi
  done

  if [ -z "$python_bin" ] && command -v python3 >/dev/null 2>&1 \
    && python3 -c 'import yaml' >/dev/null 2>&1; then
    python_bin="$(command -v python3)"
  fi

  if [ -z "$python_bin" ]; then
    _err "Python is required for the v2 CLI"
    echo "  Install the project dependencies or set AAP_DEMO_PYTHON=/path/to/python3"
    return 1
  fi
  if [ ! -d "${SCRIPT_DIR}/src/aap_demo" ]; then
    _err "Python v2 CLI is not available from this checkout"
    echo "  Install the Python aap-demo package or run the v2 checkout"
    return 1
  fi

  PYTHONPATH="${SCRIPT_DIR}/src${PYTHONPATH:+:${PYTHONPATH}}" \
    "$python_bin" -m aap_demo "${forwarded[@]}"
}

_fleet_delegate_kube_native() {
  _fleet_delegate_v2 fleet --backend kube-native "$@"
}

cmd_fleet() {
  local backend="${FLEET_BACKEND:-qemu}"
  case "$backend" in
    qemu)
      cmd_fleet_qemu "$@"
      ;;
    kube-native)
      _fleet_delegate_kube_native "$@"
      ;;
    all)
      if [ "${1:-}" != "list" ]; then
        _err "Fleet backend 'all' is read-only"
        echo "  Use --backend qemu or --backend kube-native for mutations"
        return 2
      fi
      _fleet_delegate_kube_native "$@" || return
      cmd_fleet_qemu "$@"
      ;;
    *)
      _err "Unknown Fleet backend: $backend"
      echo "  Choose: qemu, kube-native, or all"
      return 2
      ;;
  esac
}

# ---------------------------------------------------------------------------
# Addon management: enable / disable
# ---------------------------------------------------------------------------
# product-demos installs all APD domains (runs product-demos-base automatically).
# product-demos-base and individual domain addons are hidden from status; enable directly if needed.
AVAILABLE_ADDONS="fleet gitea grafana fleet-reporting mcp-server portal portal-operator setup-pah ao ao-pr-testing apme-eap local-cache eda product-demos product-demo-satellite product-demo-infrastructure product-demo-eda rhel-leapp-upgrade pqc-readiness windows-operations-lab windows-winpe-recovery opa ollama keycloak satellite-manifest openshift-delivery openshift-security openshift-quay openshift-acm lightspeed lightwell servicenow-ai-remediation"

_ensure_addon_dependency() {
  local dep="$1"
  shift 2>/dev/null || true
  dep=$(_normalize_addon_name "$dep")
  if echo "$(_addons_list)" | grep -qw "$dep"; then
    return 0
  fi
  echo ""
  echo "Required addon: ${dep}"
  cmd_enable "$dep" "$@" || return 1
}

# Prompt user to enable product-demos before AO if no demo content is installed.
# Skipped in CI, QUIET mode, or when any product-demo addon is already enabled.
_ao_prompt_product_demos() {
  local _current _demo_addon
  _current=$(_addons_list)
  for _demo_addon in product-demos product-demos-base \
    product-demo-linux product-demo-windows product-demo-network \
    product-demo-cloud product-demo-openshift product-demo-satellite \
    product-demo-infrastructure product-demo-eda; do
    if echo "$_current" | grep -qw "$_demo_addon"; then
      return 0
    fi
  done

  if [ "${CI:-}" = "true" ] || [ "${QUIET:-false}" = "true" ] || [ ! -t 0 ]; then
    return 0
  fi

  echo ""
  echo "AO wires its workflows to AAP job templates at deploy time."
  echo "If you enable product-demos AFTER AO, those templates won't be wired correctly"
  echo "until you re-run 'aap-demo enable ao'."
  echo ""
  echo "No product-demos content detected. Enable product-demos before AO? [Y/n]"
  local _choice
  IFS= read -r _choice </dev/tty || _choice=""
  _choice="${_choice:-y}"
  case "$_choice" in
    [Yy]* | "")
      echo "Enabling product-demos first..."
      if ! cmd_enable product-demos; then
        echo ""
        echo "⚠ Some product-demos domains failed to install."
        echo "  AO will wire to the domains that succeeded."
        echo "  Retry failed domains with: aap-demo enable product-demos"
      fi
      ;;
    *)
      echo "Skipping product-demos. Re-run 'aap-demo enable ao' after enabling demos if needed."
      ;;
  esac
}

# Auto-wire enabled addons (APD credentials, AO integrations). Runs after enable,
# deploy, and watch; idempotent and safe to call multiple times.
_aap_demo_run_addon_wire() {
  local strict="${1:-false}"
  setup_kubeconfig
  # shellcheck source=includes/addon-wire.sh
  source "${SCRIPT_DIR}/includes/addon-wire.sh"
  if [ "$strict" = true ]; then
    aap_demo_wire
  else
    aap_demo_wire || true
  fi
}

_addon_resource_preflight() {
  case "$1" in
    ao) aap_demo_resource_preflight "Automation Orchestrator" 1500 3072 ;;
    ollama) aap_demo_resource_preflight "Ollama" 200 2048 ;;
    # The local API uses 200m CPU / 2Gi memory; the chatbot's RAG stack needs
    # 500m / 5Gi. Check both before a rollout can become unschedulable.
    lightspeed) aap_demo_resource_preflight "Ansible Lightspeed" 700 7168 ;;
    portal-operator) aap_demo_resource_preflight "Automation Portal Operator" 1600 2048 ;;
    openshift-delivery) aap_demo_resource_preflight "OpenShift delivery operators" 1800 4096 ;;
    openshift-security) aap_demo_resource_preflight "RHACS Operator prerequisite" 500 2048 ;;
    openshift-quay) aap_demo_resource_preflight "Red Hat Quay Operator prerequisite" 500 2048 ;;
    openshift-acm) aap_demo_resource_preflight "ACM Operator prerequisite" 700 3072 ;;
    portal) aap_demo_resource_preflight "Automation Portal" 500 1024 ;;
    apme-eap) aap_demo_resource_preflight "APME" 500 1024 ;;
    *) return 0 ;;
  esac
}

# These packs validate only checked-in assets.  They deliberately do not need
# a cluster connection or the global wiring path, which can reconcile retained
# Fleet state.  Keep that local-only contract true even when Fleet is enabled.
_aap_demo_local_asset_addon() {
  case "${1:-}" in
    fleet-reporting | pqc-readiness | rhel-leapp-upgrade) return 0 ;;
    *) return 1 ;;
  esac
}

cmd_enable() {
  local addon="${1:-}"
  shift 2>/dev/null || true
  addon=$(_normalize_addon_name "$addon")
  if [ -z "$addon" ]; then
    echo "Usage: aap-demo enable <addon> [--force] [--refresh-catalog]"
    echo "       FORCE=1 aap-demo enable <addon>   # same as --force"
    echo ""
    local saved
    saved=$(_addons_list)
    echo "Available addons:"
    for a in $AVAILABLE_ADDONS; do
      local status="available"
      if echo "$saved" | grep -qw "$a"; then
        status="enabled"
      elif [ ! -d "${SCRIPT_DIR}/addons/${a}" ]; then
        status="not found"
      fi
      [ "$a" = "portal-operator" ] && status="${status}; AMD64 only"
      printf "  %-15s %s\n" "$a" "($status)"
    done
    return 0
  fi

  if [ "$addon" = "fleet" ]; then
    case "${FLEET_BACKEND:-qemu}" in
      kube-native)
        aap_demo_validate_addon_contract "${SCRIPT_DIR}/addons/fleet" || return 1
        aap_demo_addon_safety_gate "${SCRIPT_DIR}/addons/fleet/scenario.json" || return 1
        _fleet_delegate_v2 enable fleet "$@"
        return
        ;;
      qemu)
        # --no-import only means something to the kube-native backend.
        local _fleet_qemu_args=() _fleet_arg
        for _fleet_arg in "$@"; do
          if [ "$_fleet_arg" = "--no-import" ]; then
            printf 'WARNING: %s\n' "--no-import is ignored for the qemu backend (it applies to --backend kube-native)" >&2
          else
            _fleet_qemu_args+=("$_fleet_arg")
          fi
        done
        set -- ${_fleet_qemu_args[@]+"${_fleet_qemu_args[@]}"}
        ;;
      all)
        _err "Fleet backend 'all' cannot be enabled"
        echo "  Choose: qemu or kube-native"
        return 2
        ;;
      *)
        _err "Unknown Fleet backend: ${FLEET_BACKEND}"
        echo "  Choose: qemu or kube-native"
        return 2
        ;;
    esac
  fi

  local addon_dir="${SCRIPT_DIR}/addons/${addon}"
  if [ ! -d "$addon_dir" ]; then
    echo "Unknown addon: $addon"
    echo "Available: $AVAILABLE_ADDONS"
    return 1
  fi

  if [ ! -f "$addon_dir/deploy.sh" ]; then
    echo "Addon '$addon' has no deploy.sh"
    return 1
  fi
  aap_demo_validate_addon_contract "$addon_dir" || return 1

  local subcmd="${1:-}"
  local _skip_addon_save=false
  local _skip_cluster_verify=false
  if [ "$addon" = gitea ] || [ "$addon" = grafana ] \
    || _aap_demo_local_asset_addon "$addon"; then
    _skip_cluster_verify=true
  fi
  aap_demo_dependency_require "addon:${addon}" || return 1
  if [ "$addon" = "local-cache" ]; then
    case "$subcmd" in
      load)
        _skip_addon_save=true
        echo "Loading cached container images..."
        ;;
      clear)
        _skip_addon_save=true
        _skip_cluster_verify=true
        echo "Clearing local image cache..."
        ;;
      *) echo "Enabling addon: $addon" ;;
    esac
  else
    echo "Enabling addon: $addon"
  fi
  aap_demo_reload_version
  printf '  Source: %s (%s)\n' "${addon_dir}/deploy.sh" "$(aap_demo_version_short)"
  aap_demo_addon_safety_gate "$addon_dir/scenario.json" || return 1
  if [ "$_skip_cluster_verify" != true ]; then
    _verify_cluster || return 1
    aap_demo_capacity_warn_enable "$addon" "$(_addons_list)"
    _addon_resource_preflight "$addon" || return 1
  fi
  if [ "$addon" = "ao" ] && [ "$_skip_addon_save" != true ]; then
    aap_demo_ao_llm_prepare || return 1
    _ao_prompt_product_demos || return 1
    _ensure_addon_dependency eda "$@" || return 1
    _ensure_addon_dependency mcp-server "$@" || return 1
    if [ "${AO_LLM_PROVIDER:-ollama}" = ollama ]; then
      _ensure_addon_dependency ollama "$@" || return 1
    fi
  fi
  if [ "$addon" = "lightwell" ] && [ "$_skip_addon_save" != true ]; then
    # --prepare is a Lightwell-only argument; do not pass it to AO.
    if [ "$subcmd" = "--prepare" ]; then
      # A normal enable can bind an operator-prepared external service. The
      # explicit managed-local prepare path owns node selection itself: it
      # reconciles the independent Gitea service, then reuses only a marked
      # host or creates exactly one dedicated 4-GiB host.
      _ensure_addon_dependency gitea || return 1
      _aap_demo_lightwell_ensure_application_node || return 1
    fi
    _ensure_addon_dependency ao || return 1
  fi
  if [ "$addon" = "servicenow-ai-remediation" ] && [ "$_skip_addon_save" != true ] \
    && [ "${SERVICENOW_AI_DEMO_PREPARE:-false}" = true ]; then
    _ensure_addon_dependency ao || return 1
    _ensure_addon_dependency eda || return 1
    _ensure_addon_dependency fleet || return 1
    _ensure_addon_dependency gitea || return 1
  fi
  local _addon_was_enabled=false
  if echo "$(_addons_list)" | grep -qw "$addon"; then
    _addon_was_enabled=true
  fi
  if [ "$_skip_addon_save" != true ]; then
    _addons_add "$addon"
  fi
  # AO imports its workflows immediately after wiring because the importer needs
  # the AAP credential created by addon-wire.sh. Keep deferred wiring for others.
  if [ "$addon" = "ao" ]; then
    export AAP_DEMO_WIRE_AFTER_DEPLOY=1
  else
    export AAP_DEMO_WIRE_AFTER_DEPLOY=0
  fi
  local _addon_deploy_rc=0
  if bash "$addon_dir/deploy.sh" "$@"; then
    :
  else
    _addon_deploy_rc=$?
    # Do not leave a first-time failed deployment marked as enabled. Otherwise
    # dependency checks skip it on the next run even though setup is incomplete.
    if [ "$_skip_addon_save" != true ] && [ "$_addon_was_enabled" = false ]; then
      _addons_remove "$addon"
    fi
    unset AAP_DEMO_WIRE_AFTER_DEPLOY
    return "$_addon_deploy_rc"
  fi
  unset AAP_DEMO_WIRE_AFTER_DEPLOY
  if [ "$_skip_addon_save" != true ]; then
    echo "  Saved to config: ADDONS=$(_addons_list | tr ' ' ',')"
  fi
  case "$addon" in
    product-demos)
      workflow_record_recovery full-demo product-demos \
        || echo "WARNING: Product Demos succeeded but its historical recovery marker could not be recorded." >&2
      ;;
    product-demo-satellite)
      workflow_record_recovery full-demo satellite-demo \
        || echo "WARNING: Satellite demo succeeded but its historical recovery marker could not be recorded." >&2
      ;;
    lightwell)
      workflow_record_recovery full-demo lightwell \
        || echo "WARNING: Lightwell succeeded but its historical recovery marker could not be recorded." >&2
      ;;
  esac
  if [ "$addon" = "ao" ] || [ "$addon" = "lightwell" ] \
    || [ "$addon" = gitea ] || [ "$addon" = grafana ] \
    || _aap_demo_local_asset_addon "$addon"; then
    # Gitea is independent of CRC. AO performs wiring before provisioning AAP templates and
    # importing workflows. A second login here can fail when AO's initial
    # password secret is stale after the instance has already been initialized.
    # `aap-demo wire` remains available for an explicit retry.
    :
  elif [ "$addon" != "keycloak" ]; then
    # The Satellite domain deploy has already registered its running Fleet
    # nodes and synchronized its Satellite inventory. Re-run the remaining
    # wiring, but do not spawn a duplicate nested `fleet register` while this
    # enable command is completing.
    if [ "$addon" = "product-demo-satellite" ]; then
      AAP_DEMO_FLEET_REGISTER_IN_PROGRESS=true _aap_demo_run_addon_wire false
    else
      _aap_demo_run_addon_wire false
    fi
  fi
}

cmd_wire() {
  echo "Re-running addon wiring (also runs automatically after enable and deploy)..."
  _verify_cluster || return 1
  _aap_demo_run_addon_wire true || return 1
  workflow_record_recovery full-demo wiring \
    || echo "WARNING: Addon wiring succeeded but its historical recovery marker could not be recorded." >&2
}

cmd_keycloak() {
  local subcommand="${1:-configure}"
  shift 1 2>/dev/null || true
  case "$subcommand" in
    configure) bash "${SCRIPT_DIR}/addons/keycloak/configure.sh" "$@" ;;
    help | -h | --help) bash "${SCRIPT_DIR}/addons/keycloak/configure.sh" --help ;;
    *)
      echo "Usage: aap-demo keycloak configure [--target aap|ao|all] [--map-groups] [--apply]" >&2
      return 1
      ;;
  esac
}

cmd_disable() {
  local addon="${1:-}"
  shift 2>/dev/null || true
  addon=$(_normalize_addon_name "$addon")
  if [ -z "$addon" ]; then
    echo "Usage: aap-demo disable <addon> [options]"
    echo ""
    echo "Available addons: $AVAILABLE_ADDONS"
    echo ""
    echo "Addon options:"
    echo "  ao:       --purge-data  Remove the AO database and saved admin credential"
    echo "  apme-eap: --purge-creds   Remove saved GitHub credentials and private key"
    return 0
  fi

  if [ "$addon" = "fleet" ]; then
    case "${FLEET_BACKEND:-qemu}" in
      kube-native)
        _fleet_delegate_v2 disable fleet "$@"
        return
        ;;
      qemu) ;;
      all)
        _err "Fleet backend 'all' cannot be disabled"
        echo "  Choose: qemu or kube-native"
        return 2
        ;;
      *)
        _err "Unknown Fleet backend: ${FLEET_BACKEND}"
        echo "  Choose: qemu or kube-native"
        return 2
        ;;
    esac
  fi

  local addon_dir="${SCRIPT_DIR}/addons/${addon}"
  if [ ! -d "$addon_dir" ]; then
    echo "Unknown addon: $addon"
    return 1
  fi

  if [ -f "$addon_dir/deploy.sh" ]; then
    echo "Disabling addon: $addon"
    if [ "$addon" != gitea ] && [ "$addon" != grafana ] && [ "$addon" != fleet-reporting ]; then
      setup_kubeconfig
    fi
    if ! bash "$addon_dir/deploy.sh" --delete "$@"; then
      if [ "$addon" = "keycloak" ]; then
        echo "ERROR: Keycloak removal failed; leaving addon enabled in config" >&2
        return 1
      fi
      _err "Failed to disable addon: $addon"
      return 1
    fi
    _addons_remove "$addon"
    echo "  Removed from config"
  else
    echo "Addon '$addon' has no deploy.sh"
    return 1
  fi
}

# ---------------------------------------------------------------------------
# Auto-update check (skip for help, update, and empty commands)
# ---------------------------------------------------------------------------
_check_for_updates() {
  local repo_root="$SCRIPT_DIR"
  local stamp_file="${AAP_DEMO_DIR}/.last_update_check"

  # Skip in CI and non-interactive sessions
  [ "${CI:-}" = "true" ] && return 0
  [ -t 0 ] || return 0

  # Throttle: check at most once per 4 hours
  if [ -f "$stamp_file" ]; then
    local last_check now
    last_check=$(cat "$stamp_file" 2>/dev/null || echo "0")
    now=$(date +%s)
    if [ $((now - last_check)) -lt 14400 ]; then
      return 0
    fi
  fi

  # Must be a git repo
  git -C "$repo_root" rev-parse --is-inside-work-tree &>/dev/null || return 0

  # Fetch latest (quick, no merge)
  git -C "$repo_root" fetch --quiet 2>/dev/null || return 0

  mkdir -p "$(dirname "$stamp_file")"
  date +%s >"$stamp_file"

  local local_head remote_head
  local_head=$(git -C "$repo_root" rev-parse HEAD 2>/dev/null)
  remote_head=$(git -C "$repo_root" rev-parse '@{u}' 2>/dev/null) || return 0

  if [ "$local_head" = "$remote_head" ]; then
    return 0
  fi

  local behind
  behind=$(git -C "$repo_root" rev-list --count HEAD..'@{u}' 2>/dev/null || echo "0")
  if [ "$behind" -eq 0 ]; then
    return 0
  fi

  echo ""
  printf "\033[0;33m▸ Update available:\033[0m %s commit(s) behind remote\n" "$behind"
  printf "  Pull latest now? [y/N] (auto-continuing in 10s): "
  read -t 10 -r _update_choice </dev/tty || _update_choice=""
  _update_choice="${_update_choice:-n}"

  case "$_update_choice" in
    [yY]*)
      echo "  Pulling latest..."
      if git -C "$repo_root" pull --quiet 2>/dev/null; then
        echo "  ✓ Updated to latest"
      else
        printf "  \033[0;33mWarning: git pull failed — continuing with current version\033[0m\n"
      fi
      ;;
    *)
      echo "  Skipped — run 'aap-demo update' later"
      ;;
  esac
  echo ""
}

case "$COMMAND" in
  status)
    [ "$OUTPUT_JSON" = true ] || _check_for_updates
    ;;
esac

# Delegate before taking the CLI lock: the recovery runner owns a lock across stop,
# disk backup/restore and start, and its child CLI processes share that lock.
case "$COMMAND" in
  start | restart | stop)
    if aap_demo_service_managed; then
      aap_demo_service_lifecycle "$COMMAND"
      exit $?
    fi
    ;;
esac

if aap_demo_service_managed; then
  case "$COMMAND" in
    create)
      if [ "$FULL_DEMO" != true ] || [ "$(uname -s)" != Linux ]; then
        _err "Disable automatic recovery before rebuilding the demo: aap-demo service disable"
        exit 1
      fi
      ;;
    destroy | redeploy-all)
      _err "Disable automatic recovery before rebuilding or deleting the demo: aap-demo service disable"
      exit 1
      ;;
  esac
fi

# Setup KUBECONFIG based on infrastructure type (skip for help/config commands)
# Detect enable --help before the operation lock: printing usage is read-only
# and must also work without a writable state directory.
_ENABLE_HELP=false
if [ "$COMMAND" = "enable" ]; then
  for _arg in "${EXTRA_ARGS[@]}"; do
    if [ "$_arg" = "--help" ] || [ "$_arg" = "-h" ]; then
      _ENABLE_HELP=true
      break
    fi
  done
fi

# Steward report/help use only private local state. A scan is the only steward
# action that reads the local cluster, and it still uses the remote-context guard.
_STEWARD_NEEDS_KUBECONFIG=false
if [ "$COMMAND" = steward ]; then
  case "${EXTRA_ARGS[0]:-scan}" in
    scan) _STEWARD_NEEDS_KUBECONFIG=true ;;
  esac
fi

_REPORTS_NEEDS_KUBECONFIG=false
if [ "$COMMAND" = reports ]; then
  if [ "$MAINTENANCE_RECONFIGURE" != true ]; then
    case "${EXTRA_ARGS[0]:-generate}" in
      generate | send) _REPORTS_NEEDS_KUBECONFIG=true ;;
    esac
  fi
fi

if { aap_demo_command_requires_lock "$COMMAND" \
  || { [ "$COMMAND" = patch-lab ] && [ "$PATCH_LAB_APPLY" = true ]; }; } \
  && [ "$_ENABLE_HELP" != true ] \
  && ! { [ "$COMMAND" = maintenance ] \
    && [ "${EXTRA_ARGS[0]:-}" = uninstall ] \
    && [ "$MAINTENANCE_APPLY" = true ]; }; then
  aap_demo_acquire_operation_lock "$COMMAND" || exit 1
fi

# Gather the exact create-profile approval and its known Vault-backed
# prerequisites before kubeconfig setup or any profile implementation work.
if [ "$COMMAND" = create ]; then
  _aap_demo_create_scenario_intake || exit $?
fi

case "$COMMAND" in
  help | --help | -h | config | update | version | scenario | rhis-sync | v2 | "" | destroy | status | readiness | storage | system-info | dashboard | console | service | credentials | cloud | environment | patch-lab | gpu | capabilities | dependencies)
    # These commands don't need cluster access
    ;;
  enable)
    if [ "$_ENABLE_HELP" != true ]; then
      setup_kubeconfig
      verify_cluster_type || exit 1
    fi
    ;;
  redeploy-all | deploy | deploy-all | redeploy | create | start | restart | preflight)
    # These handle their own cluster state (auto-start if stopped)
    if [[ "$COMMAND" != "create" ]]; then
      check_jq_windows || exit 1
      check_python_windows || exit 1
    fi
    setup_kubeconfig
    ;;
  maintenance)
    if [ "${EXTRA_ARGS[0]:-preview}" != "uninstall" ]; then
      setup_kubeconfig
      verify_cluster_type || exit 1
    fi
    ;;
  fleet)
    if [ "${EXTRA_ARGS[0]:-}" != "auth" ]; then
      setup_kubeconfig
      verify_cluster_type || exit 1
    fi
    ;;
  check-integrations)
    setup_kubeconfig_read_only
    ;;
  steward)
    if [ "$_STEWARD_NEEDS_KUBECONFIG" = true ]; then
      setup_kubeconfig_read_only
    fi
    ;;
  reports)
    if [ "$_REPORTS_NEEDS_KUBECONFIG" = true ]; then
      setup_kubeconfig_read_only
    fi
    ;;
  *)
    setup_kubeconfig
    verify_cluster_type || exit 1
    ;;
esac

case "$COMMAND" in
  help | --help | -h)
    show_help
    ;;
  repair)
    cmd_repair
    ;;
  trust-ca)
    cmd_trust_ca
    ;;
  clean)
    cmd_clean
    ;;
  maintenance)
    cmd_maintenance "${EXTRA_ARGS[0]:-preview}" "$MAINTENANCE_APPLY" "$MAINTENANCE_RECONFIGURE" "$MAINTENANCE_ZERO"
    ;;
  credentials)
    _credentials_rc=0
    cmd_credentials "${EXTRA_ARGS[@]}" || _credentials_rc=$?
    [ "$_credentials_rc" -eq 0 ] || exit "$_credentials_rc"
    ;;
  destroy)
    for _arg in "${EXTRA_ARGS[@]}"; do
      [ "$_arg" = "--reset" ] && _DESTROY_RESET=true
      [ "$_arg" = "--skip-cache" ] && _DESTROY_SKIP_CACHE=true
    done
    cmd_destroy
    ;;
  stop)
    cmd_stop
    ;;
  start)
    cmd_start
    _aap_demo_auto_dashboard
    ;;
  restart)
    cmd_stop
    cmd_start
    _aap_demo_auto_dashboard
    ;;
  service)
    cmd_service "${EXTRA_ARGS[@]}"
    ;;
  create)
    if [ "$FULL_DEMO" = true ]; then
      if ! cmd_full_demo; then
        exit 1
      fi
    elif [ "$SATELLITE_ONLY" = true ]; then
      cmd_satellite_only || exit $?
    else
      cmd_create
      _aap_demo_auto_dashboard
    fi
    ;;
  storage)
    cmd_storage "${EXTRA_ARGS[@]}"
    ;;
  setup)
    cmd_setup
    ;;
  setup-pah)
    echo "setup-pah is now an addon. Run: aap-demo enable setup-pah"
    ;;
  watch)
    watch_aap
    ;;
  status)
    if [ "$OUTPUT_JSON" = true ]; then
      cmd_status_json
    else
      cmd_status
    fi
    ;;
  readiness)
    cmd_readiness
    ;;
  system-info)
    cmd_system_info
    ;;
  dashboard)
    cmd_dashboard
    ;;
  console)
    cmd_console
    ;;
  update)
    cmd_update
    ;;
  version | --version | -V)
    cmd_version
    ;;
  v2)
    _fleet_delegate_v2 "${V2_ARGS[@]}"
    ;;
  scenario)
    # The retained Bash launcher remains the default checkout command while
    # the scenario design workflow is owned by the Python CLI. Delegate it
    # directly so users do not need the transitional ``v2`` prefix. Scenario
    # commands have their own private state/Vault contract, so they must not
    # migrate unrelated legacy launcher configuration as a side effect.
    AAP_DEMO_SKIP_MIGRATION=true AAP_DEMO_CONFIG='' AAP_DEMO_CONFIG_FILE='' \
      _fleet_delegate_v2 scenario "${EXTRA_ARGS[@]}" || exit $?
    if [ "$RHIS_SCENARIO" = true ]; then
      cmd_dashboard
      echo "Simulated ESD dashboard: http://127.0.0.1:${DASHBOARD_PORT}"
      echo "No RHIS connection, infrastructure, credential, or Git change was created."
    fi
    ;;
  rhis-sync)
    aap_demo_rhis_gitea_sync "${EXTRA_ARGS[@]}"
    ;;
  config)
    cmd_config "${EXTRA_ARGS[@]}"
    ;;
  redeploy)
    cmd_redeploy
    ;;
  redeploy-all)
    cmd_redeploy-all
    ;;
  redhat-status | rh-status)
    cmd_redhat_status
    ;;
  kubeconfig)
    cmd_kubeconfig
    ;;
  ssh)
    cmd_ssh
    ;;
  idle)
    cmd_idle "${EXTRA_ARGS[0]:-}"
    ;;
  preflight)
    cmd_preflight
    ;;
  capabilities)
    cmd_capabilities
    ;;
  dependencies)
    cmd_dependencies "${EXTRA_ARGS[@]}"
    ;;
  diagnose)
    # Check for --ai flag
    for _arg in "${EXTRA_ARGS[@]}"; do
      [ "$_arg" = "--ai" ] && _DIAGNOSE_AI=true
    done
    cmd_diagnose
    ;;
  check-integrations)
    cmd_check_integrations || exit $?
    ;;
  steward)
    cmd_steward "${EXTRA_ARGS[@]}" || exit $?
    ;;
  reports)
    cmd_reports "${EXTRA_ARGS[@]}" || exit $?
    ;;
  support-bundle)
    cmd_support_bundle "${EXTRA_ARGS[@]}" || exit $?
    ;;
  cloud)
    cmd_cloud "${EXTRA_ARGS[@]}" || exit $?
    ;;
  environment)
    cmd_environment "${EXTRA_ARGS[@]}" || exit $?
    ;;
  patch-lab)
    cmd_patch_lab "${EXTRA_ARGS[@]}" || exit $?
    ;;
  must-gather)
    cmd_must_gather "${EXTRA_ARGS[0]:-}"
    ;;
  fleet)
    reject_windows_deferred_addon fleet || exit 1
    cmd_fleet "${EXTRA_ARGS[@]}" || exit $?
    ;;
  enable)
    reject_windows_deferred_addon "${EXTRA_ARGS[0]:-}" || exit 1
    case "${EXTRA_ARGS[0]:-}" in
      ao | product-demos | product-demos-base | product-demo-*)
        check_jq_windows || exit 1
        check_python_windows || exit 1
        ;;
    esac
    cmd_enable "${EXTRA_ARGS[@]}" || exit $?
    # Cluster-backed add-ons change what the dashboard reports. Reuse/start it
    # after a successful install so users do not have to open it separately.
    # Gitea and local-cache can run without a cluster, so neither starts a
    # dashboard that would have no cluster state to display.
    case "$(_normalize_addon_name "${EXTRA_ARGS[0]:-}")" in
      gitea | local-cache) ;;
      *) _aap_demo_auto_dashboard ;;
    esac
    ;;
  wire)
    cmd_wire
    ;;
  disable)
    reject_windows_deferred_addon "${EXTRA_ARGS[0]:-}" || exit 1
    cmd_disable "${EXTRA_ARGS[@]}"
    ;;
  keycloak)
    cmd_keycloak "${EXTRA_ARGS[@]}"
    ;;
  gpu)
    cmd_gpu "${EXTRA_ARGS[0]:-status}" "$MAINTENANCE_APPLY"
    ;;
  deploy | deploy-all)
    cmd_deploy
    _aap_demo_auto_dashboard
    ;;
  *)
    # Default: show welcome if no command specified, or error for unknown commands
    if [ -z "$COMMAND" ] || [ "$COMMAND" = "" ]; then
      show_welcome
    else
      echo "Unknown command: $COMMAND"
      echo "Run 'aap-demo help' for usage"
      exit 1
    fi
    ;;
esac
