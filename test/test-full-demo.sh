#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
AAP_DEMO_SH="$REPO_ROOT/aap-demo.sh"
# cmd_full_demo resolves add-on contracts through the main CLI's SCRIPT_DIR.
# This unit test extracts that function, so mirror the production value after
# deriving the test directory above.
SCRIPT_DIR="$REPO_ROOT"
LOG_FILE=$(mktemp)
AAP_DEMO_DIR=$(mktemp -d)
trap 'rm -f "$LOG_FILE" "$LOG_FILE.output"; rm -rf "$AAP_DEMO_DIR"' EXIT
source "$REPO_ROOT/includes/workflow-journal.sh"
# The full-demo function is extracted instead of sourcing aap-demo.sh, so load
# the consent parser here and replace its interactive contract gate with a
# deterministic acceptance recorder. This lets the test prove consent is
# gathered before QUIET=true phases and forwarded only within the workflow.
source "$REPO_ROOT/includes/feature-gate.sh"

# Resume selection is exercised by workflow-journal tests; ordinary orchestration
# fixtures have no prior journal and must therefore follow the normal path.
workflow_find_resumable_failure() { return 0; }

full_demo_source=$(sed -n '/^_full_demo_auto_scale_apd_cpu() {$/,/^}$/p' "$AAP_DEMO_SH")
if ! grep -Fq '[ "$host_cpus" -lt 4 ]' <<<"$full_demo_source" \
  || grep -Fq '^[4-9][0-9]*$' <<<"$full_demo_source"; then
  echo "FAIL: automatic CPU recovery must accept multi-digit host CPU counts" >&2
  exit 1
fi

if ! rg -q '^_aap_demo_stop_crc_for_resize\(\)' "$AAP_DEMO_SH" \
  || ! rg -Fq 'virsh -c qemu:///system destroy crc' "$AAP_DEMO_SH" \
  || ! grep -Fq '_aap_demo_stop_crc_for_resize' <<<"$full_demo_source"; then
  echo "FAIL: automatic CPU recovery must verify CRC stops and recover a stuck local VM" >&2
  exit 1
fi

satellite_only_function=$(sed -n '/^cmd_satellite_only()/,/^}$/p' "$AAP_DEMO_SH")
if grep -Eq 'cmd_(create|deploy|full_demo|fleet|enable)[[:space:]]' <<<"$satellite_only_function" \
  || ! grep -Fq 'satellite-lab/build-and-configure.sh' <<<"$satellite_only_function"; then
  echo "FAIL: Satellite-only create must use only the Satellite builder" >&2
  exit 1
fi

(
  satellite_calls=$(mktemp)
  trap 'rm -f "$satellite_calls"' EXIT
  SCRIPT_DIR="$REPO_ROOT"
  AAP_DEMO_FEATURE_CONSENT=''
  aap_demo_vault_get() { return 1; }
  aap_demo_vault_set() { printf 'vault %s=%s\n' "$1" "$2" >>"$satellite_calls"; }
  _aap_demo_feature_consent_has() { [ "${AAP_DEMO_FEATURE_CONSENT:-}" = "$1" ]; }
  aap_demo_addon_safety_gate() {
    printf 'consent %s\n' "$1" >>"$satellite_calls"
    aap_demo_vault_set 'aap_demo.safety.feature_consents' satellite-manifest
    AAP_DEMO_FEATURE_CONSENT=satellite-manifest
  }
  _satellite_build_syntax_preflight() { :; }
  _aap_demo_require_grafana_observability() { printf 'grafana foundation\n' >>"$satellite_calls"; }
  bash() {
    [ "$1" = "$SCRIPT_DIR/satellite-lab/build-and-configure.sh" ] || return 1
    printf 'build quiet=%s consent=%s\n' "${QUIET:-false}" "${AAP_DEMO_FEATURE_CONSENT:-}" >>"$satellite_calls"
  }
  eval "$satellite_only_function"
  cmd_satellite_only >/dev/null
  grep -Fxq "consent $REPO_ROOT/addons/satellite-manifest/scenario.json" "$satellite_calls"
  grep -Fxq 'vault aap_demo.safety.feature_consents=satellite-manifest' "$satellite_calls"
  grep -Fxq 'build quiet=true consent=satellite-manifest' "$satellite_calls"
  grep -Fxq 'grafana foundation' "$satellite_calls"
)

aap_demo_addon_safety_gate_batch() {
  local contract feature
  local -a features=()
  printf 'safety batch %s quiet=%s\n' "$*" "${QUIET:-false}" >>"$LOG_FILE"
  for contract in "$@"; do
    feature=$(jq -er '.name' "$contract") || return 1
    features+=("$feature")
  done
  aap_demo_feature_consent_remember "${features[@]}" || return 1
  for feature in "${features[@]}"; do
    if ! _aap_demo_feature_consent_has "$feature"; then
      AAP_DEMO_FEATURE_CONSENT="${AAP_DEMO_FEATURE_CONSENT:+${AAP_DEMO_FEATURE_CONSENT},}${feature}"
    fi
  done
  export AAP_DEMO_FEATURE_CONSENT
}

cmd_create() {
  printf 'create quiet=%s addons=%s\n' "$QUIET" "$ADDONS" >>"$LOG_FILE"
}

cmd_start() {
  printf 'start-existing\n' >>"$LOG_FILE"
}

aap_demo_service_managed() {
  [ "${MANAGED_DEMO:-false}" = true ]
}

# shellcheck disable=SC2329
infra_get_state() {
  printf 'not_created'
}

cmd_deploy() {
  printf 'deploy skip_ao=%s\n' "${AAP_DEMO_SKIP_STANDARD_AO:-false}" >>"$LOG_FILE"
}

cmd_enable() {
  printf 'enable %s provider=%s\n' "$1" "${AO_LLM_PROVIDER:-unset}" >>"$LOG_FILE"
  if [ "$1" = lightspeed ]; then
    printf 'lightspeed consent=%s\n' "${AAP_DEMO_FEATURE_CONSENT:-}" >>"$LOG_FILE"
  fi
}

cmd_fleet() {
  printf 'fleet %s\n' "$*" >>"$LOG_FILE"
  if [ "${1:-}" = auth ] && [ "${2:-}" = status ] \
    && [ "${FLEET_AUTH_CONFIGURED:-true}" != true ]; then
    return 1
  fi
  if [ "${1:-}" = auth ] && [ "${2:-}" = configure ]; then
    FLEET_AUTH_CONFIGURED=true
  fi
}

cmd_credentials() {
  printf 'credentials %s\n' "$*" >>"$LOG_FILE"
}

ensure_galaxy_credentials() {
  printf 'galaxy credentials\n' >>"$LOG_FILE"
  [ "${GALAXY_AUTH_CONFIGURED:-true}" = true ]
}

# Satellite profiles require a scoped registry service-account credential for
# Flatpak mirroring. Keep it mocked here so orchestration tests stay offline
# and never exercise an interactive secret prompt.
aap_demo_vault_get() {
  case "${1:-}" in
    aap_demo.redhat.cdn_username) printf 'test-cdn-user' ;;
    aap_demo.redhat.cdn_password) printf 'test-cdn-password' ;;
    aap_demo.redhat.registry_username) printf 'test-registry-user' ;;
    aap_demo.redhat.registry_token) printf 'test-registry-token' ;;
    aap_demo.safety.feature_consents)
      [ -n "${VAULT_FEATURE_CONSENTS:-}" ] && printf '%s' "$VAULT_FEATURE_CONSENTS"
      ;;
    *) return 1 ;;
  esac
}

aap_demo_vault_set() {
  printf 'vault set %s=%s\n' "$1" "$2" >>"$LOG_FILE"
}

_full_demo_flatpak_registry_credentials_valid() {
  return 0
}

_full_demo_verify_existing_pah_storage() {
  return 0
}

# shellcheck disable=SC2329
fleet_count() {
  printf '0'
}

cmd_wire() {
  printf 'wire\n' >>"$LOG_FILE"
}

aap_demo_generate_system_info() {
  printf 'system-info\n' >>"$LOG_FILE"
}

_aap_demo_release_operation_lock() {
  printf 'release-lock\n' >>"$LOG_FILE"
}

cmd_service() {
  printf 'service %s\n' "$*" >>"$LOG_FILE"
  [ "${FAIL_SERVICE_INSTALL:-false}" != true ]
}

_full_demo_boot_recovery_install() {
  FULL_DEMO_BOOT_RECOVERY_DEFERRED=false
  cmd_service install || {
    FULL_DEMO_BOOT_RECOVERY_DEFERRED=true
    return 75
  }
}

_aap_demo_enable_grafana_observability() {
  if [ "${FAIL_GRAFANA:-false}" = true ]; then
    _reports_capture_notification "Grafana observability needs attention" "fixture"
    return 75
  fi
  cmd_enable grafana
}

cmd_dashboard() {
  printf 'dashboard\n' >>"$LOG_FILE"
  [ "${FAIL_DASHBOARD:-false}" != true ]
}

_aap_demo_auto_console() {
  printf 'console\n' >>"$LOG_FILE"
}

# Overridable satellite helpers (mirror the defaults in aap-demo.sh).
_full_demo_prepare_satellite_manifest() {
  printf 'satellite manifest prepare consent=%s\n' "${AAP_DEMO_FEATURE_CONSENT:-}" >>"$LOG_FILE"
  [ "${FAIL_SATELLITE_MANIFEST:-false}" != true ] || return 1
  printf '%s' "$AAP_DEMO_DIR/satellite/manifest.zip"
}

_full_demo_satellite_build() {
  [ -n "${1:-}" ] || {
    echo "FAIL: Satellite builder did not receive the prepared manifest" >&2
    return 1
  }
  printf 'satellite build-and-configure with prepared manifest\n' >>"$LOG_FILE"
  [ "${FAIL_SATELLITE_BUILD:-false}" != true ]
}

_full_demo_install_satellite_demo() {
  if [ "${FAIL_SATELLITE_DEMO_STAGING:-false}" = true ]; then
    FULL_DEMO_SATELLITE_DEMO_DEFERRED=true
    return 75
  fi
  cmd_enable product-demo-satellite
}

_full_demo_apd_capacity_preflight() {
  APD_EXECUTION_CAPACITY_INSUFFICIENT=false
  if [ "${APD_CAPACITY_READY:-true}" = true ]; then
    return 0
  fi
  printf 'product-demos capacity preflight\n' >>"$LOG_FILE"
  APD_EXECUTION_CAPACITY_INSUFFICIENT=true
  APD_EXECUTION_CAPACITY_FREE_M=59
  APD_EXECUTION_CAPACITY_REQUIRED_M=250
  APD_EXECUTION_CAPACITY_NODE=crc
  return 1
}

_full_demo_auto_scale_apd_cpu() {
  printf 'product-demos auto-scale CPU\n' >>"$LOG_FILE"
  APD_CAPACITY_READY=true
}

_full_demo_defer_product_demos_for_capacity() {
  printf 'product-demos deferred for CPU\n' >>"$LOG_FILE"
  _reports_capture_notification "Product Demos deferred for CPU capacity" "fixture"
}

_reports_capture_notification() {
  printf 'notification %s\n' "$1" >>"$LOG_FILE"
}

_full_demo_lightwell_preflight() {
  printf 'lightwell preflight\n' >>"$LOG_FILE"
  [ "${FAIL_LIGHTWELL_PREFLIGHT:-false}" != true ]
}

_full_demo_lightwell_enable() {
  if [ "${FAIL_LIGHTWELL_ENABLE:-false}" = true ]; then
    FULL_DEMO_LIGHTWELL_DEFERRED=true
    return 75
  fi
  cmd_enable lightwell
}

_full_demo_gitea_preflight() {
  printf 'gitea preflight\n' >>"$LOG_FILE"
  [ "${FAIL_GITEA_PREFLIGHT:-false}" != true ]
}

full_demo_consent_preflight=$(sed -n '/^_full_demo_collect_feature_consents() {$/,/^}$/p' "$AAP_DEMO_SH")
eval "$full_demo_consent_preflight"

# Resource choices have their own focused tests. Keep this orchestration test
# concerned with proving that the consent preflight runs before quiet phases.
_full_demo_collect_install_preferences() { :; }

full_demo_function=$(sed -n '/^cmd_full_demo()/,/^}$/p' "$AAP_DEMO_SH")
# cmd_full_demo references FULL_DEMO_SATELLITE (set by aap-demo.sh arg parsing);
# default it here so the extracted function runs under `set -u`.
FULL_DEMO_SATELLITE="${FULL_DEMO_SATELLITE:-false}"
FULL_DEMO_GITEA="${FULL_DEMO_GITEA:-false}"
FULL_DEMO_LIGHTSPEED="${FULL_DEMO_LIGHTSPEED:-false}"
FULL_DEMO_LIGHTWELL="${FULL_DEMO_LIGHTWELL:-false}"
AAP_DEMO_AUTO_SCALE_APD_CPU=true
AAP_DEMO_SECRET_PROMPT_DEVICE="${AAP_DEMO_SECRET_PROMPT_DEVICE:-}"
AAP_DEMO_SECRET_PROMPT_OUTPUT="${AAP_DEMO_SECRET_PROMPT_OUTPUT:-/dev/null}"
# Each test case represents a new CLI process.  Rename the extracted body and
# reset the one-process Vault restore cache before every simulated invocation.
full_demo_function="${full_demo_function/cmd_full_demo()/_test_cmd_full_demo()}"
eval "$full_demo_function"
cmd_full_demo() {
  local rc
  _AAP_DEMO_FEATURE_CONSENT_RESTORED=false
  _test_cmd_full_demo || rc=$?
  # Do not let an in-process fixture retain a consent that a fresh CLI process
  # would receive only from its environment or encrypted Vault.
  AAP_DEMO_FEATURE_CONSENT=''
  return "${rc:-0}"
}
managed_guard=$(sed -n '/^if aap_demo_service_managed; then$/,/^fi$/p' "$AAP_DEMO_SH")
_err() { printf 'ERROR: %s\n' "$*" >&2; }
(
  uname() { echo Linux; }
  MANAGED_DEMO=true COMMAND=create FULL_DEMO=true eval "$managed_guard"
)
for command in create destroy redeploy-all; do
  if (
    uname() { echo Linux; }
    MANAGED_DEMO=true COMMAND="$command" FULL_DEMO=false eval "$managed_guard"
  ) >"$LOG_FILE.output" 2>&1; then
    echo "FAIL: managed guard allowed destructive command: $command"
    exit 1
  fi
  grep -Fq 'Disable automatic recovery' "$LOG_FILE.output"
done
cmd_full_demo >/dev/null

cat >"$LOG_FILE.expected" <<'EOF'
fleet auth status
galaxy credentials
enable grafana provider=unset
create quiet=true addons=mcp-server,setup-pah,product-demos,ollama,eda,ao,fleet
deploy skip_ao=true
enable setup-pah provider=unset
credentials keepalive enable
enable product-demos provider=unset
enable ollama provider=unset
enable eda provider=unset
enable ao provider=ollama
enable fleet provider=unset
fleet add 3 --image rhel9
fleet start
fleet register
wire
system-info
release-lock
service install
dashboard
console
EOF

if ! cmp -s "$LOG_FILE" "$LOG_FILE.expected"; then
  echo "FAIL: full demo orchestration order is incorrect"
  diff -u "$LOG_FILE.expected" "$LOG_FILE" || true
  rm -f "$LOG_FILE.expected"
  exit 1
fi
rm -f "$LOG_FILE.expected"

# With --satellite and no existing Satellite VM, the build runs before the
# Satellite Demo content install.
: >"$LOG_FILE"
FULL_DEMO_SATELLITE=true SATELLITE_VM_EXISTS=false cmd_full_demo >/dev/null
cat >"$LOG_FILE.expected" <<'EOF'
safety batch /home/sgallego/GIT/aap-demo-satellite/addons/satellite-manifest/scenario.json quiet=false
vault set aap_demo.safety.feature_consents=satellite-manifest
fleet auth status
galaxy credentials
enable grafana provider=unset
create quiet=true addons=mcp-server,setup-pah,product-demos,ollama,eda,ao,fleet
deploy skip_ao=true
enable setup-pah provider=unset
credentials keepalive enable
enable product-demos provider=unset
enable ollama provider=unset
enable eda provider=unset
enable ao provider=ollama
enable fleet provider=unset
fleet add 3 --image rhel9
fleet start
fleet register
satellite manifest prepare consent=satellite-manifest
satellite build-and-configure with prepared manifest
wire
enable product-demo-satellite provider=unset
system-info
release-lock
service install
dashboard
console
EOF
if ! cmp -s "$LOG_FILE" "$LOG_FILE.expected"; then
  echo "FAIL: full demo --satellite order is incorrect"
  diff -u "$LOG_FILE.expected" "$LOG_FILE" || true
  rm -f "$LOG_FILE.expected"
  exit 1
fi
rm -f "$LOG_FILE.expected"

# Satellite-only resume reuses completed resources but must restore retained
# Fleet nodes before Satellite-aware wiring attempts their registration.
: >"$LOG_FILE"
mkdir -p "$AAP_DEMO_DIR/satellite"
printf 'manifest fixture' >"$AAP_DEMO_DIR/satellite/manifest.zip"
infra_get_state() { printf 'running'; }
fleet_count() { printf '3'; }
workflow_find_resumable_failure() { printf '%s\n' "$AAP_DEMO_DIR/workflow-journals/full-demo.fixture"; }
FULL_DEMO_SATELLITE=true cmd_full_demo >"$LOG_FILE.output"
awk '
  /^satellite build-and-configure/ { satellite = NR }
  /^fleet start$/ { start = NR }
  /^fleet register$/ { register = NR }
  /^wire$/ { wire = NR }
  END { exit !(satellite && start && register && wire && satellite < start && start < register && register < wire) }
' "$LOG_FILE" || {
  echo "FAIL: resumed Satellite workflow did not restore Fleet before wiring" >&2
  exit 1
}
infra_get_state() { printf 'not_created'; }
fleet_count() { printf '0'; }
workflow_find_resumable_failure() { return 0; }
FULL_DEMO_SATELLITE=false

# Satellite profiles create/download their manifest before builder work. The
# builder receives that exact private file, while a caller-provided manifest is
# treated as an intentional override and is not regenerated.
satellite_manifest_functions=$(sed -n '/^_full_demo_prepare_satellite_manifest()/,/^_full_demo_lightwell_preflight() {/p' "$AAP_DEMO_SH" | sed '$d')
(
  manifest_test_dir=$(mktemp -d)
  trap 'rm -rf "$manifest_test_dir"' EXIT
  SCRIPT_DIR="$REPO_ROOT"
  AAP_DEMO_DIR="$manifest_test_dir/state"
  unset MANIFEST MANIFEST_DIR
  manifest_calls="$manifest_test_dir/calls"
  bash() {
    if [ "$1" = "$SCRIPT_DIR/aap-demo.sh" ]; then
      [ "$2" = enable ] && [ "$3" = satellite-manifest ] || return 1
      mkdir -p "$AAP_DEMO_DIR/satellite"
      printf 'signed manifest fixture' >"$AAP_DEMO_DIR/satellite/manifest.zip"
      printf 'generate\n' >>"$manifest_calls"
    elif [ "$1" = "$SCRIPT_DIR/satellite-lab/build-and-configure.sh" ]; then
      [ "${MANIFEST:-}" = "$AAP_DEMO_DIR/satellite/manifest.zip" ] || return 1
      printf 'build\n' >>"$manifest_calls"
    else
      return 1
    fi
  }
  _err() { printf 'ERROR: %s\n' "$*" >&2; }
  eval "$satellite_manifest_functions"
  generated=$(_full_demo_prepare_satellite_manifest)
  [ "$generated" = "$AAP_DEMO_DIR/satellite/manifest.zip" ]
  _full_demo_satellite_build "$generated"
  [ "$(tr '\n' ' ' <"$manifest_calls")" = 'generate build ' ]

  printf 'operator supplied manifest' >"$manifest_test_dir/provided.zip"
  MANIFEST="$manifest_test_dir/provided.zip"
  : >"$manifest_calls"
  provided=$(_full_demo_prepare_satellite_manifest)
  [ "$provided" = "$MANIFEST" ]
  [ ! -s "$manifest_calls" ]
)

# Existing VMs also enter the state-aware builder, which decides maintenance vs install.
: >"$LOG_FILE"
FULL_DEMO_SATELLITE=true SATELLITE_VM_EXISTS=true cmd_full_demo >/dev/null
grep -Fxq 'satellite build-and-configure with prepared manifest' "$LOG_FILE"
grep -Fq 'enable product-demo-satellite' "$LOG_FILE" || {
  echo "FAIL: satellite demo content was not installed with an existing VM"
  exit 1
}

# A terminal Satellite failure can reuse proven successful prerequisite phases
# only when a matching journal and its prepared manifest still exist. The
# resumed workflow must not replay the long cluster or AAP setup sequence. It
# does deliberately restart and re-register retained Fleet nodes, because their
# runtime state is not established by an earlier journal.
(
  : >"$LOG_FILE"
  mkdir -p "$AAP_DEMO_DIR/satellite"
  printf 'prepared manifest fixture' >"$AAP_DEMO_DIR/satellite/manifest.zip"
  infra_get_state() { printf 'running'; }
  workflow_find_resumable_failure() { printf '%s\n' "$AAP_DEMO_DIR/workflow-journals/full-demo.resume"; }
  FULL_DEMO_SATELLITE=true AAP_DEMO_FEATURE_CONSENT=satellite-manifest cmd_full_demo >/dev/null
  grep -Fxq 'satellite build-and-configure with prepared manifest' "$LOG_FILE"
  grep -Fxq wire "$LOG_FILE"
  if grep -Eq '^(create|deploy|enable setup-pah|credentials keepalive|enable product-demos|enable ollama|enable eda|enable ao|enable fleet|fleet add|satellite manifest prepare)' "$LOG_FILE"; then
    echo "FAIL: verified Satellite resume replayed a completed resource or prerequisite" >&2
    exit 1
  fi
)

# Hub credentials are collected before workflow_begin, before quiet phases can
# show a spinner while waiting for a hidden secret prompt.
: >"$LOG_FILE"
if GALAXY_AUTH_CONFIGURED=false cmd_full_demo >"$LOG_FILE.output" 2>&1; then
  echo "FAIL: full demo continued without Automation Hub credentials"
  exit 1
fi
grep -Fq 'ERROR: Automation Hub credential setup did not complete' "$LOG_FILE.output"
grep -Fxq 'galaxy credentials' "$LOG_FILE"
if grep -Fq 'create quiet=true' "$LOG_FILE"; then
  echo "FAIL: full demo entered quiet phases without Automation Hub credentials"
  exit 1
fi

: >"$LOG_FILE"
if FULL_DEMO_SATELLITE=true SATELLITE_VM_EXISTS=true FAIL_SATELLITE_BUILD=true \
  cmd_full_demo >"$LOG_FILE.output" 2>&1; then
  echo "FAIL: full demo reported success after Satellite reconciliation failure"
  exit 1
fi
grep -Fq 'ERROR: Satellite Build and Configure failed' "$LOG_FILE.output"
if grep -Fq 'enable product-demo-satellite' "$LOG_FILE" || grep -Fxq wire "$LOG_FILE"; then
  echo "FAIL: full demo continued after Satellite manifest failure"
  exit 1
fi

: >"$LOG_FILE"
if FULL_DEMO_SATELLITE=true SATELLITE_VM_EXISTS=true FAIL_SATELLITE_MANIFEST=true \
  cmd_full_demo >"$LOG_FILE.output" 2>&1; then
  echo "FAIL: full demo reported success after automatic Satellite manifest preparation failed" >&2
  exit 1
fi
grep -Fq 'ERROR: Satellite manifest preparation failed' "$LOG_FILE.output"
if grep -Fq 'satellite build-and-configure' "$LOG_FILE" || grep -Fq 'enable product-demo-satellite' "$LOG_FILE"; then
  echo "FAIL: full demo changed Satellite after automatic manifest preparation failed" >&2
  exit 1
fi

: >"$LOG_FILE"
AAP_DEMO_AUTO_SCALE_APD_CPU=true APD_CAPACITY_READY=false cmd_full_demo >/dev/null
grep -Fxq 'product-demos capacity preflight' "$LOG_FILE"
grep -Fxq 'product-demos auto-scale CPU' "$LOG_FILE"
if ! awk '/product-demos auto-scale CPU/{scale=NR} /enable product-demos/{enable=NR} END {exit !(scale < enable)}' "$LOG_FILE"; then
  echo "FAIL: Product Demos launched before approved CPU scaling completed" >&2
  exit 1
fi

: >"$LOG_FILE"
AAP_DEMO_AUTO_SCALE_APD_CPU=false APD_CAPACITY_READY=false cmd_full_demo >/dev/null
grep -Fxq 'notification Product Demos deferred for CPU capacity' "$LOG_FILE"
if grep -Fxq 'enable product-demos provider=unset' "$LOG_FILE"; then
  echo "FAIL: full demo launched an unschedulable Product Demos job" >&2
  exit 1
fi
grep -Fxq wire "$LOG_FILE"

: >"$LOG_FILE"
if ! FAIL_SERVICE_INSTALL=true cmd_full_demo >"$LOG_FILE.output" 2>&1; then
  echo "FAIL: full demo failed even though boot recovery can be deferred"
  exit 1
fi
grep -Fq 'Boot recovery was deferred because its systemd validation did not complete' "$LOG_FILE.output"
grep -Fxq 'notification Boot recovery deferred' "$LOG_FILE"
if ! grep -Fq 'dashboard' "$LOG_FILE" || grep -Fq 'automatic recovery are ready' "$LOG_FILE.output"; then
  echo "FAIL: full demo did not continue with the dashboard after boot recovery deferred"
  exit 1
fi
: >"$LOG_FILE"
if FAIL_DASHBOARD=true cmd_full_demo >"$LOG_FILE.output" 2>&1; then
  echo "FAIL: full demo reported success without the dashboard"
  exit 1
fi
if grep -Fq 'automatic recovery are ready' "$LOG_FILE.output"; then
  echo "FAIL: full demo printed success before dashboard readiness"
  exit 1
fi
rm -f "$LOG_FILE.output"

: >"$LOG_FILE"
MANAGED_DEMO=true cmd_full_demo >/dev/null
grep -Fxq 'start-existing' "$LOG_FILE"
if grep -Fq 'create quiet=' "$LOG_FILE"; then
  echo "FAIL: full demo recreated a stopped managed CRC"
  exit 1
fi

fleet_count() {
  printf '3'
}
: >"$LOG_FILE"
cmd_full_demo >/dev/null
if grep -Fq 'fleet add ' "$LOG_FILE"; then
  echo "FAIL: full demo duplicated an existing three-node Fleet"
  exit 1
fi
grep -Fq 'fleet start' "$LOG_FILE"
grep -Fq 'fleet register' "$LOG_FILE"

# shellcheck disable=SC2329
infra_get_state() {
  printf 'running'
}
: >"$LOG_FILE"
cmd_full_demo >/dev/null
if grep -Fq 'create quiet=' "$LOG_FILE"; then
  echo "FAIL: full demo tried to recreate an already-running cluster"
  exit 1
fi
grep -Fq 'deploy skip_ao=true' "$LOG_FILE"

# shellcheck disable=SC2329
infra_get_state() {
  printf 'not_created'
}
FLEET_AUTH_CONFIGURED=false
prompt_device=$(mktemp)
: >"$LOG_FILE"
AAP_DEMO_SECRET_PROMPT_DEVICE="$prompt_device" cmd_full_demo >/dev/null
cat >"$LOG_FILE.auth.expected" <<'EOF'
fleet auth status
fleet auth configure
fleet auth status
galaxy credentials
enable grafana provider=unset
create quiet=true addons=mcp-server,setup-pah,product-demos,ollama,eda,ao,fleet
EOF
if ! head -6 "$LOG_FILE" | cmp -s - "$LOG_FILE.auth.expected"; then
  echo "FAIL: full demo did not configure missing Fleet credentials first"
  diff -u "$LOG_FILE.auth.expected" <(head -6 "$LOG_FILE") || true
  rm -f "$LOG_FILE.auth.expected" "$prompt_device"
  exit 1
fi
rm -f "$LOG_FILE.auth.expected" "$prompt_device"

# Grafana is standard but must not turn an otherwise usable demo into a
# blocker: the journal, local capture notice, and later phases stay available.
: >"$LOG_FILE"
FAIL_GRAFANA=true cmd_full_demo >/dev/null
grep -Fxq 'notification Grafana observability needs attention' "$LOG_FILE"
grep -Fxq 'deploy skip_ao=true' "$LOG_FILE"

if QUIET=true "$AAP_DEMO_SH" status --full-demo >/tmp/aap-demo-full-demo-error 2>&1; then
  echo "FAIL: --full-demo was accepted outside create"
  rm -f /tmp/aap-demo-full-demo-error
  exit 1
fi
grep -Fq -- "--full-demo is supported only by create" /tmp/aap-demo-full-demo-error
rm -f /tmp/aap-demo-full-demo-error

# --satellite is a create profile and must be rejected for non-create commands.
if QUIET=true "$AAP_DEMO_SH" status --satellite >/tmp/aap-demo-sat-error 2>&1; then
  echo "FAIL: --satellite was accepted outside create"
  rm -f /tmp/aap-demo-sat-error
  exit 1
fi
grep -Fq -- "--satellite is supported only by create" /tmp/aap-demo-sat-error
rm -f /tmp/aap-demo-sat-error

if QUIET=true "$AAP_DEMO_SH" status --lightspeed >/tmp/aap-demo-lightspeed-error 2>&1; then
  echo "FAIL: --lightspeed was accepted outside create"
  rm -f /tmp/aap-demo-lightspeed-error
  exit 1
fi
grep -Fq -- "--lightspeed is supported only by create (it enables --ansible)" /tmp/aap-demo-lightspeed-error
rm -f /tmp/aap-demo-lightspeed-error

unconfigured_home=$(mktemp -d)
printf '%s' '{"auths":{"registry.redhat.io":{"auth":"test"}}}' >"$unconfigured_home/pull-secret.json"
if HOME="$unconfigured_home" QUIET=true AAP_DEMO_DISABLE_LOCK=true \
  AAP_DEMO_FEATURE_CONSENT=full-demo-local-create PULL_SECRET_PATH="$unconfigured_home/pull-secret.json" \
  CRC_CPUS=8 CRC_MEMORY=32768 CRC_DISK=120 CRC_PV_SIZE=70 OLLAMA_STORAGE_SIZE=10Gi \
  "$AAP_DEMO_SH" create --full-demo >"$unconfigured_home/output" 2>&1; then
  echo "FAIL: full demo accepted missing Fleet credentials"
  rm -rf "$unconfigured_home"
  exit 1
fi
grep -Fq 'Full demo cannot prompt for credentials with QUIET=true' "$unconfigured_home/output"
if grep -Fq 'failed unexpectedly' "$unconfigured_home/output"; then
  echo "FAIL: expected full-demo preflight failure was reported as an internal error"
  rm -rf "$unconfigured_home"
  exit 1
fi
rm -rf "$unconfigured_home"

: >"$LOG_FILE"
FULL_DEMO_LIGHTWELL=true FULL_DEMO_GITEA=true cmd_full_demo >"$LOG_FILE.output"
grep -Fxq 'lightwell preflight' "$LOG_FILE"
grep -Fxq 'gitea preflight' "$LOG_FILE"
grep -Fxq 'enable gitea provider=unset' "$LOG_FILE"
grep -Fxq 'enable lightwell provider=unset' "$LOG_FILE"
awk '/^enable gitea / {gitea=NR} /^create / {if(!gitea || NR<gitea) exit 1} /^wire$/ {wire=NR} /^enable lightwell / {if(!wire || NR<wire) exit 1}' "$LOG_FILE"
: >"$LOG_FILE"
FULL_DEMO_LIGHTWELL=true FULL_DEMO_SATELLITE=true \
  AAP_DEMO_FEATURE_CONSENT=satellite-manifest cmd_full_demo >"$LOG_FILE.output"
grep -Fxq 'satellite build-and-configure with prepared manifest' "$LOG_FILE"
grep -Fxq 'enable product-demo-satellite provider=unset' "$LOG_FILE"
grep -Fxq 'enable lightwell provider=unset' "$LOG_FILE"
awk '/^satellite build-and-configure/ {satellite=NR} /^wire$/ {wire=NR} /^enable lightwell / {lightwell=NR} /^enable product-demo-satellite / {demo=NR} END {exit !(satellite && wire && lightwell && demo && satellite < wire && wire < lightwell && lightwell < demo)}' "$LOG_FILE" || {
  echo "FAIL: Lightwell profile did not automatically enable Satellite Demo after stable wiring" >&2
  exit 1
}
: >"$LOG_FILE"
if FULL_DEMO_LIGHTWELL=true FAIL_LIGHTWELL_PREFLIGHT=true cmd_full_demo >"$LOG_FILE.output" 2>&1; then
  echo "FAIL: full demo continued after Lightwell preflight failed"
  exit 1
fi
[[ "$(cat "$LOG_FILE")" == 'lightwell preflight' ]]
if QUIET=true "$AAP_DEMO_SH" status --lightwell >"$LOG_FILE.output" 2>&1; then
  echo "FAIL: --lightwell was accepted outside create"
  exit 1
fi
grep -Fq -- '--lightwell is supported only by create' "$LOG_FILE.output"

: >"$LOG_FILE"
FULL_DEMO_LIGHTWELL=true FAIL_LIGHTWELL_ENABLE=true cmd_full_demo >"$LOG_FILE.output"
grep -Fxq 'notification Lightwell deferred after provisioning retries' "$LOG_FILE"
grep -Fxq system-info "$LOG_FILE"
grep -Fxq dashboard "$LOG_FILE"
if grep -Fq 'ERROR: Phase lightwell failed' "$LOG_FILE.output"; then
  echo "FAIL: an exhausted Lightwell retry stopped full-demo" >&2
  exit 1
fi
enable_block=$(sed -n '/^cmd_enable()/,/^cmd_wire()/p' "$AAP_DEMO_SH")
if ! grep -Fq 'workflow_record_recovery full-demo lightwell' <<<"$enable_block"; then
  echo "FAIL: a successful targeted Lightwell retry will not recover the full-demo journal" >&2
  exit 1
fi
parser=$(sed -n '/^# Parse command line arguments$/,/^# Check for unprocessed pending flag$/p' "$AAP_DEMO_SH")
while IFS='|' read -r args expected; do
  output=$(
    bash -s -- $args <<EOF
$parser
printf '%s|%s|%s|%s|%s|%s|%s' "\$COMMAND" "\$FULL_DEMO" "\$FULL_DEMO_SATELLITE" "\$SATELLITE_ONLY" "\$FULL_DEMO_LIGHTSPEED" "\$FULL_DEMO_GITEA" "\$FULL_DEMO_LIGHTWELL"
EOF
  )
  [[ "$output" == "$expected" ]] || {
    echo "FAIL: profile dependencies were not selected for '$args': $output"
    exit 1
  }
done <<'EOF'
create --ansible|create|true|false|false|false|false|false
--full-demo|create|true|false|false|false|false|false
--satellite|create|false|false|true|false|false|false
create --ansible --satellite|create|true|true|true|false|false|false
--lightspeed|create|true|false|false|true|false|false
create --lightwell|create|true|true|false|true|true|true
create --lightwell --sno|create|true|true|false|true|true|true
--lightwell|create|true|true|false|true|true|true
EOF

output=$(
  bash -s -- create --lightwell --sno <<EOF
$parser
printf '%s|%s|%s' "\$COMMAND" "\$FULL_DEMO_LIGHTWELL" "\${CRC_PRESET:-}"
EOF
)
[[ "$output" == 'create|true|openshift' ]] || {
  echo "FAIL: create --lightwell --sno did not retain the SNO preset: $output" >&2
  exit 1
}

: >"$LOG_FILE"
FULL_DEMO_LIGHTSPEED=true AAP_DEMO_FEATURE_CONSENT='' cmd_full_demo >"$LOG_FILE.output"
grep -Fxq 'enable lightspeed provider=unset' "$LOG_FILE"
grep -Fxq 'lightspeed consent=lightspeed' "$LOG_FILE"
grep -Fxq "safety batch $REPO_ROOT/addons/lightspeed/scenario.json quiet=false" "$LOG_FILE"
grep -Fxq 'vault set aap_demo.safety.feature_consents=lightspeed' "$LOG_FILE"
awk '/^safety batch .*lightspeed\/scenario\.json quiet=false$/ {gate=NR} /^create quiet=true/ {if (!gate || NR < gate) exit 1}' "$LOG_FILE"
awk '/^enable ao / {ao=NR} /^enable lightspeed / {if(!ao || NR<ao) exit 1; lightspeed=NR} /^enable fleet / {if(!lightspeed || NR<lightspeed) exit 1}' "$LOG_FILE"

: >"$LOG_FILE"
FULL_DEMO_LIGHTSPEED=true VAULT_FEATURE_CONSENTS=lightspeed cmd_full_demo >"$LOG_FILE.output"
grep -Fxq 'lightspeed consent=lightspeed' "$LOG_FILE"
if grep -q '^safety batch ' "$LOG_FILE" || grep -q '^vault set ' "$LOG_FILE"; then
  echo "FAIL: retained Lightspeed consent was prompted for or rewritten"
  exit 1
fi

: >"$LOG_FILE"
FULL_DEMO_LIGHTSPEED=true AAP_DEMO_FEATURE_CONSENT=lightspeed cmd_full_demo >"$LOG_FILE.output"
grep -Fxq 'lightspeed consent=lightspeed' "$LOG_FILE"
if grep -q '^safety gate ' "$LOG_FILE" || grep -q '^vault set ' "$LOG_FILE"; then
  echo "FAIL: temporary Lightspeed consent was persisted"
  exit 1
fi

: >"$LOG_FILE"
FULL_DEMO_SATELLITE=true AAP_DEMO_FEATURE_CONSENT='' cmd_full_demo >"$LOG_FILE.output"
grep -Fxq "safety batch $REPO_ROOT/addons/satellite-manifest/scenario.json quiet=false" "$LOG_FILE"
grep -Fxq 'vault set aap_demo.safety.feature_consents=satellite-manifest' "$LOG_FILE"
grep -Fxq 'satellite manifest prepare consent=satellite-manifest' "$LOG_FILE"
awk '/^safety batch .*satellite-manifest\/scenario\.json quiet=false$/ {gate=NR} /^create quiet=true/ {if (!gate || NR < gate) exit 1}' "$LOG_FILE"

: >"$LOG_FILE"
FULL_DEMO_SATELLITE=true AAP_DEMO_FEATURE_CONSENT=satellite-manifest cmd_full_demo >"$LOG_FILE.output"
grep -Fxq 'satellite manifest prepare consent=satellite-manifest' "$LOG_FILE"
if grep -q '^safety batch .*satellite-manifest' "$LOG_FILE" || grep -q '^vault set ' "$LOG_FILE"; then
  echo "FAIL: temporary Satellite manifest consent was prompted for or persisted"
  exit 1
fi

: >"$LOG_FILE"
FULL_DEMO_SATELLITE=true AAP_DEMO_FEATURE_CONSENT=satellite-manifest \
  FAIL_SATELLITE_DEMO_STAGING=true cmd_full_demo >"$LOG_FILE.output"
grep -Fxq 'notification Satellite Demo deferred while AAP stages its project' "$LOG_FILE"
grep -Fxq wire "$LOG_FILE"
if grep -Fq 'ERROR: Phase satellite-demo failed' "$LOG_FILE.output"; then
  echo "FAIL: an exhausted temporary Satellite Demo staging failure stopped full-demo" >&2
  exit 1
fi

: >"$LOG_FILE"
FULL_DEMO_LIGHTWELL=true FULL_DEMO_SATELLITE=true FULL_DEMO_LIGHTSPEED=true \
  AAP_DEMO_FEATURE_CONSENT='' cmd_full_demo >"$LOG_FILE.output"
grep -Fxq 'vault set aap_demo.safety.feature_consents=lightspeed,satellite-manifest' "$LOG_FILE"
grep -Fxq 'satellite manifest prepare consent=lightspeed,satellite-manifest' "$LOG_FILE"
grep -Fxq "safety batch $REPO_ROOT/addons/lightspeed/scenario.json $REPO_ROOT/addons/satellite-manifest/scenario.json quiet=false" "$LOG_FILE"
[ "$(grep -c '^safety batch ' "$LOG_FILE")" -eq 1 ] || {
  echo "FAIL: full-demo asked for more than one safety acknowledgement" >&2
  exit 1
}
[ "$(grep -c '^vault set aap_demo.safety.feature_consents=' "$LOG_FILE")" -eq 1 ] || {
  echo "FAIL: full-demo did not retain one atomic consent decision" >&2
  exit 1
}

: >"$LOG_FILE"
FULL_DEMO_GITEA=true cmd_full_demo >"$LOG_FILE.output"
grep -Fxq 'gitea preflight' "$LOG_FILE"
grep -Fxq 'enable gitea provider=unset' "$LOG_FILE"
awk '/^enable gitea / {gitea=NR} /^create / {if(!gitea || NR<gitea) exit 1}' "$LOG_FILE"
: >"$LOG_FILE"
if FULL_DEMO_GITEA=true FAIL_GITEA_PREFLIGHT=true cmd_full_demo >"$LOG_FILE.output" 2>&1; then
  echo "FAIL: full demo continued after Gitea preflight failed"
  exit 1
fi
[[ "$(cat "$LOG_FILE")" == 'gitea preflight' ]]
echo "PASS: create --full-demo bootstraps credentials and uses the required fail-fast order"
