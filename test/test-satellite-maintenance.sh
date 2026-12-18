#!/usr/bin/env bash
set -euo pipefail
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT
AAP_DEMO_DIR="$TEST_DIR/state"
export AAP_DEMO_DIR
source "$REPO_ROOT/satellite-lab/maintain-satellite.sh"
LOG="$TEST_DIR/log"
os_major=$(
  . /etc/os-release
  printf '%s' "${VERSION_ID%%.*}"
)
reset_case() {
  : >"$LOG"
  printf 6.17.12 >"$TEST_DIR/version"
  printf 6.17 >"$TEST_DIR/target"
  printf 0 >"$TEST_DIR/pending"
  RELEASES="" BACKUP_FAIL=false CHECK_FAIL=false PARTIAL=false REBOOT_RC=0 PACKAGE_DISCOVERY_RC="" NO_APPLY=false ACTIVE_TASKS='[]' SATELLITE_MAINTENANCE_CHECKPOINT=""
  OFFLINE_REPO_BUG=false UPGRADE_FAIL=false REGISTERED=false REPO_ENABLE_FAIL=false REPO_ENABLE_NOOP=false
  ENABLED_REPOS="" REPO_BUG_TRIGGERED=false UPDATE_RUN_FAILS=0
  unset SATELLITE_MAINTENANCE_PACKAGE_RETRY_ATTEMPTS SATELLITE_MAINTENANCE_PACKAGE_RETRY_SECONDS
}
rpm() {
  case "$*" in
    '-q --qf %{VERSION} satellite') cat "$TEST_DIR/version" ;;
    '--eval %{_arch}') printf x86_64 ;;
    '-q satellite') return 0 ;;
    *) return 1 ;;
  esac
}
test() {
  if [ "${1:-}" = -s ] && [[ "${2:-}" == /etc/foreman* ]]; then
    [ "$PARTIAL" != true ]
  elif [ "${1:-}" = ! ] && [ "${2:-}" = -s ] && [ "${3:-}" = /etc/pki/consumer/cert.pem ]; then
    [ "$REGISTERED" != true ]
  else
    builtin test "$@"
  fi
}
satellite_maintenance_target() { cat "$TEST_DIR/target"; }
satellite-maintain() {
  printf '%s\n' "$*" >>"$LOG"
  case "$1 ${2:-}" in
    'backup offline') [ "$BACKUP_FAIL" != true ] ;;
    'packages check-update') return "${PACKAGE_DISCOVERY_RC:-$(cat "$TEST_DIR/pending")}" ;;
    'packages update')
      if [ "$UPDATE_RUN_FAILS" -gt 0 ]; then
        UPDATE_RUN_FAILS=$((UPDATE_RUN_FAILS - 1))
        return 1
      fi
      if [ "$NO_APPLY" != true ]; then
        printf 0 >"$TEST_DIR/pending"
      fi
      ;;
    'upgrade check') [ "$CHECK_FAIL" != true ] ;;
    'upgrade run')
      [ "$UPGRADE_FAIL" != true ] || return 1
      if [ "$OFFLINE_REPO_BUG" = true ] && [ "$REPO_BUG_TRIGGERED" != true ]; then
        REPO_BUG_TRIGGERED=true
        ENABLED_REPOS="satellite-maintenance-$(cat "$TEST_DIR/target")-for-rhel-${os_major}-x86_64-rpms"
        return 1
      fi
      printf '%s.0' "$(cat "$TEST_DIR/target")" >"$TEST_DIR/version"
      ;;
  esac
}
dnf() {
  printf 'dnf %s\n' "$*" >>"$LOG"
  case "$*" in
    *check-update) return "${DISCOVERY_RC:-$(cat "$TEST_DIR/pending")}" ;;
    *needs-restarting*) return "$REBOOT_RC" ;;
    'clean all' | 'makecache --refresh') return 0 ;;
    *satellite-maintenance-6.18-*)
      [[ "$*" == *--disableplugin=foreman-protector* ]] || return 0
      printf 6.18 >"$TEST_DIR/target"
      ;;
    *satellite-maintenance-6.19-*)
      [[ "$*" == *--disableplugin=foreman-protector* ]] || return 0
      printf 6.19 >"$TEST_DIR/target"
      ;;
    *) return 1 ;;
  esac
}
subscription-manager() {
  local release
  case "${1:-}" in
    refresh)
      printf 'subscription-manager %s\n' "$*" >>"$LOG"
      return 0
      ;;
  esac
  case "${2:-}" in
    --list-enabled)
      for release in $ENABLED_REPOS; do printf 'Repo ID: %s\n' "$release"; done
      return
      ;;
    --enable=*)
      printf 'subscription-manager %s\n' "$*" >>"$LOG"
      [ "$REPO_ENABLE_FAIL" != true ] || return 1
      if [ "$REPO_ENABLE_NOOP" != true ]; then
        ENABLED_REPOS="$ENABLED_REPOS ${2#--enable=}"
      fi
      return 0
      ;;
  esac
  for release in $RELEASES; do
    printf 'Repo ID: satellite-%s-for-rhel-%s-x86_64-rpms\n' "$release" "$os_major"
    printf 'Repo ID: satellite-maintenance-%s-for-rhel-%s-x86_64-rpms\n' "$release" "$os_major"
  done
}
hammer() {
  case "$*" in
    "--output json task list --search state = running --per-page 100") printf '%s\n' "$ACTIVE_TASKS" ;;
    "task progress --id "*) ACTIVE_TASKS='[]' ;;
    *) return 1 ;;
  esac
}
timeout() {
  shift
  "$@"
}
reset_case
satellite_maintenance_main >"$TEST_DIR/output"
! grep -Eq '^backup |^(update|upgrade) run' "$LOG"
reset_case
ACTIVE_TASKS='[{"ID":"task-1","Action":"Wait and Red Hat Lightspeed scheduled sync"}]'
SATELLITE_MAINTENANCE_CHECKPOINT='aap-demo-maintenance-test'
satellite_backup 6.17 >"$TEST_DIR/output" 2>&1
grep -q 'Using managed hypervisor checkpoint: aap-demo-maintenance-test' "$TEST_DIR/output"
! grep -q '^backup offline' "$LOG"
satellite_backup 6.17 >"$TEST_DIR/output" 2>&1
! grep -q '^backup offline' "$LOG"
reset_case
printf 100 >"$TEST_DIR/pending"
RELEASES=6.17
satellite_maintenance_main >"$TEST_DIR/output"
[[ "$(cat "$TEST_DIR/version")" == 6.17.12 ]]
! grep -q '^upgrade run' "$LOG"
! grep -q '^dnf .*satellite-maintenance-' "$LOG"
grep -q '^packages update$' "$LOG"
grep -q 'at the latest entitled release; checking all supported packages' "$TEST_DIR/output"
reset_case
printf 100 >"$TEST_DIR/pending"
RELEASES=6.17 UPDATE_RUN_FAILS=1 SATELLITE_MAINTENANCE_PACKAGE_RETRY_SECONDS=0 \
  satellite_maintenance_main >"$TEST_DIR/output" 2>&1
[[ "$(grep -c '^packages update' "$LOG")" == 2 ]]
grep -q '^subscription-manager refresh$' "$LOG"
grep -q '^dnf clean all$' "$LOG"
grep -q '^dnf makecache --refresh$' "$LOG"
grep -q 'retrying after repository metadata refresh' "$TEST_DIR/output"
! grep -Eq -- '--whitelist|--nobest|--skip-broken' "$LOG"
if SATELLITE_MAINTENANCE_PACKAGE_RETRY_ATTEMPTS=4 satellite_maintenance_package_retry_config >"$TEST_DIR/output" 2>&1; then
  echo "FAIL: invalid Satellite maintenance retry count was accepted" >&2
  exit 1
fi
grep -q 'SATELLITE_MAINTENANCE_PACKAGE_RETRY_ATTEMPTS' "$TEST_DIR/output"
if SATELLITE_MAINTENANCE_PACKAGE_RETRY_SECONDS=1000 satellite_maintenance_package_retry_config >"$TEST_DIR/output" 2>&1; then
  echo "FAIL: invalid Satellite maintenance retry delay was accepted" >&2
  exit 1
fi
grep -q 'SATELLITE_MAINTENANCE_PACKAGE_RETRY_SECONDS' "$TEST_DIR/output"
reset_case
printf 100 >"$TEST_DIR/pending"
RELEASES="6.18 6.19"
satellite_maintenance_main >"$TEST_DIR/output"
[[ "$(cat "$TEST_DIR/version")" == 6.19.0 ]]
[[ "$(grep -c '^upgrade run' "$LOG")" == 2 ]]
awk '
  /^dnf .* upgrade satellite-maintain/ {stage=NR}
  /^upgrade check/ {check=NR; if(!stage || stage>NR) exit 1}
  /^upgrade run/ {if(!check || check>NR) exit 1}
' "$LOG"
satellite_maintenance_main >"$TEST_DIR/output"
[[ "$(grep -c '^upgrade run' "$LOG")" == 2 ]]
! grep -q '^backup offline' "$LOG"
for failure in discovery partial; do
  reset_case
  printf 100 >"$TEST_DIR/pending"
  case "$failure" in
    discovery) PACKAGE_DISCOVERY_RC=1 ;;
    partial) PARTIAL=true ;;
  esac
  if satellite_maintenance_main >"$TEST_DIR/output" 2>&1; then
    echo "FAIL: $failure failure was ignored" >&2
    exit 1
  fi
  ! grep -Eq '^(packages update|upgrade) run|^dnf .* upgrade satellite-maintain' "$LOG"
done

# A fresh VM must never be provisioned against an existing Pulp export.  The
# marker permits a pre-provision retry while the target is absent, but a
# previous export is retained and stops the build for review.
(
  source "$REPO_ROOT/satellite-lab/build-and-configure.sh"
  AAP_DEMO_DIR="$TEST_DIR/fresh-nfs-state"
  SATLAB_NFS_ROOT="$TEST_DIR/fresh-nfs-root"
  unset SATLAB_NFS_DIR SATLAB_NFS_INSTALL_ID
  sudo() { "$@"; }
  _satellite_prepare_fresh_nfs >"$TEST_DIR/output"
  first_export="$SATLAB_NFS_DIR"
  [[ "$first_export" == "$SATLAB_NFS_ROOT"/satellite-*/pulp ]]
  [ -f "$AAP_DEMO_DIR/satellite/nfs-install-id" ]
  _satellite_prepare_fresh_nfs >"$TEST_DIR/output"
  [ "$SATLAB_NFS_DIR" = "$first_export" ]
  mkdir -p "$first_export"
  if _satellite_prepare_fresh_nfs >"$TEST_DIR/output" 2>&1; then
    echo "FAIL: existing Satellite Pulp export was accepted without a VM" >&2
    exit 1
  fi
  grep -q 'already exists without a managed VM' "$TEST_DIR/output"
  rm -rf "$AAP_DEMO_DIR"
  unset SATLAB_NFS_DIR
  SATLAB_NFS_INSTALL_ID='satellite-20261118T010203Z-next'
  _satellite_prepare_fresh_nfs >"$TEST_DIR/output"
  [ "$SATLAB_NFS_DIR" = "$SATLAB_NFS_ROOT/satellite-20261118T010203Z-next/pulp" ]
  SATLAB_NFS_DIR="$TEST_DIR/unmanaged/pulp"
  if _satellite_prepare_fresh_nfs >"$TEST_DIR/output" 2>&1; then
    echo "FAIL: unmanaged Satellite NFS override was accepted" >&2
    exit 1
  fi
)
reset_case
printf 100 >"$TEST_DIR/pending"
NO_APPLY=true
if satellite_maintenance_main >"$TEST_DIR/output" 2>&1; then
  echo "FAIL: maintenance reported success with unapplied updates" >&2
  exit 1
fi
grep -q 'Package updates remain' "$TEST_DIR/output"
reset_case
printf 6.19 >"$TEST_DIR/target"
RELEASES=6.19
if satellite_maintenance_main >"$TEST_DIR/output" 2>&1; then
  echo "FAIL: unsupported release jump was accepted" >&2
  exit 1
fi
! grep -q '^backup ' "$LOG"
reset_case
REBOOT_RC=1
rc=0
satellite_maintenance_main >"$TEST_DIR/output" 2>&1 || rc=$?
[[ "$rc" == 194 ]]

reset_case
RELEASES=6.18 OFFLINE_REPO_BUG=true
satellite_maintenance_main >"$TEST_DIR/output" 2>&1
[[ "$(cat "$TEST_DIR/version")" == 6.18.0 ]]
[[ "$(grep -c '^upgrade run' "$LOG")" == 2 ]]
[[ "$(grep -c '^upgrade check' "$LOG")" == 2 ]]
[[ "$(grep -c '^subscription-manager repos --enable=' "$LOG")" == 4 ]]
grep -q 'one native upgrade retry' "$TEST_DIR/output"
! grep -Eq -- '--force|--whitelist|--allowerasing|--skip-broken' "$LOG"

grep -Fq 'workflow_record_recovery full-demo satellite' "$REPO_ROOT/satellite-lab/build-and-configure.sh"
if rg -n -w eturn "$REPO_ROOT/satellite-lab"; then
  echo "FAIL: Satellite shell scripts contain a misspelled return command" >&2
  exit 1
fi

for failure in unrelated registered enable verification retry; do
  reset_case
  RELEASES=6.18 OFFLINE_REPO_BUG=true
  case "$failure" in
    unrelated) OFFLINE_REPO_BUG=false UPGRADE_FAIL=true ;;
    registered) REGISTERED=true ;;
    enable) REPO_ENABLE_FAIL=true ;;
    verification) REPO_ENABLE_NOOP=true ;;
    retry)
      UPGRADE_FAIL=true
      ENABLED_REPOS="satellite-maintenance-6.18-for-rhel-${os_major}-x86_64-rpms"
      ;;
  esac
  if satellite_maintenance_main >"$TEST_DIR/output" 2>&1; then
    echo "FAIL: $failure upgrade recovery failure was ignored" >&2
    exit 1
  fi
  if [ "$failure" = retry ]; then
    [[ "$(grep -c '^upgrade run' "$LOG")" == 2 ]]
  else
    [[ "$(grep -c '^upgrade run' "$LOG")" == 1 ]]
  fi
  if [ "$failure" = unrelated ] || [ "$failure" = registered ]; then
    ! grep -q '^subscription-manager repos --enable=' "$LOG"
  fi
done

(
  source "$REPO_ROOT/satellite-lab/build-and-configure.sh"
  SAT_SSH=mock_ssh VIRSH=mock_virsh
  SSH_MODE=changed
  mock_ssh() {
    echo ssh >>"$LOG"
    case "$SSH_MODE" in
      changed)
        echo 'WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!' >&2
        return 255
        ;;
      verification)
        echo 'Host key verification failed.' >&2
        return 255
        ;;
      starting)
        if [ "$(grep -c '^ssh$' "$LOG")" -eq 1 ]; then
          echo 'Connection refused' >&2
          return 255
        fi
        ;;
    esac
  }
  mock_virsh() {
    echo "virsh $*" >>"$LOG"
    [ "$*" = 'domstate satellite' ] || return 1
    echo running
  }
  sleep() { echo sleep >>"$LOG"; }
  _stage_network() { echo network >>"$LOG"; }
  for SSH_MODE in changed verification; do
    : >"$LOG"
    rc=0
    _sat_ssh_ready || rc=$?
    [[ "$rc" == 2 ]]
    : >"$LOG"
    if _stage_wait_install >"$TEST_DIR/output" 2>&1; then
      echo "FAIL: SSH trust failure was ignored" >&2
      exit 1
    fi
    [[ "$(cat "$LOG")" == ssh ]]
    grep -q 'saved trust was not changed' "$TEST_DIR/output"
    : >"$LOG"
    if main >"$TEST_DIR/output" 2>&1; then
      echo "FAIL: builder continued after SSH trust failure" >&2
      exit 1
    fi
    [[ "$(cat "$LOG")" == ssh ]]
    jq -e '.status == "failed" and .phases[-1].name == "ssh-trust"' \
      "$_WORKFLOW_JOURNAL" >/dev/null
  done
  SSH_MODE=starting
  : >"$LOG"
  _stage_wait_install >"$TEST_DIR/output"
  [[ "$(grep -c '^ssh$' "$LOG")" == 2 ]]
  [[ "$(grep -c '^sleep$' "$LOG")" == 1 ]]
)

# A newly provisioned managed lab VM must not inherit a stale host key from a
# prior VM at the same stable IP. The reset is limited to aap-demo's store.
(
  source "$REPO_ROOT/satellite-lab/build-and-configure.sh"
  SAT_STATE_DIR="$TEST_DIR/satellite-state"
  SAT_KNOWN_HOSTS="$SAT_STATE_DIR/known_hosts"
  mkdir -p "$SAT_STATE_DIR"
  printf '%s\n' '192.168.122.20 ssh-ed25519 stale-fixture' >"$SAT_KNOWN_HOSTS"
  chmod 600 "$SAT_KNOWN_HOSTS"
  _satellite_reset_fresh_vm_ssh_trust
  [ ! -s "$SAT_KNOWN_HOSTS" ]
  [ "$(stat -c %a "$SAT_KNOWN_HOSTS")" = 600 ]
)

# Exercise the real builder dispatch without a VM, registration, or package changes.
(
  source "$REPO_ROOT/satellite-lab/build-and-configure.sh"
  _sat_ssh_ready() { [ "${SSH_READY:-true}" = true ]; }
  _sat_install_state() {
    [ "${STATE_FAIL:-false}" != true ] || return 255
    cat "$TEST_DIR/install-state"
  }
  _stage_network() { echo network >>"$LOG"; }
  _stage_manifest() { echo manifest >>"$LOG"; }
  _stage_provision() { echo provision >>"$LOG"; }
  _stage_wait_install() { echo wait >>"$LOG"; }
  _stage_register() { echo register >>"$LOG"; }
  _stage_installer() {
    echo installer >>"$LOG"
    echo installed >"$TEST_DIR/install-state"
  }
  _stage_maintenance() {
    echo maintenance >>"$LOG"
    [ "${MAINTENANCE_FAIL:-false}" != true ] || return 75
  }
  _stage_upload_manifest() { echo import >>"$LOG"; }
  _stage_content() { echo content >>"$LOG"; }
  _stage_provisioning() { echo provisioning >>"$LOG"; }
  _stage_integrations() { echo integrations >>"$LOG"; }
  _stage_settings_baseline() { echo settings >>"$LOG"; }
  _stage_installation_media() { echo media >>"$LOG"; }
  _stage_sync_plan() { echo sync-plan >>"$LOG"; }
  _stage_openscap() { echo openscap >>"$LOG"; }
  _stage_ca_trust() { echo trust >>"$LOG"; }
  : >"$LOG"
  echo absent >"$TEST_DIR/install-state"
  main >"$TEST_DIR/output"
  [[ "$(grep -c '^installer$' "$LOG")" == 1 ]]
  : >"$LOG"
  main >"$TEST_DIR/output"
  [[ "$(cat "$LOG")" == $'maintenance\nmanifest\nimport\nregister\nprovisioning\nintegrations\nsettings\nmedia\nsync-plan\nopenscap\ntrust' ]]
  : >"$LOG"
  SSH_READY=false main >"$TEST_DIR/output"
  [[ "$(cat "$LOG")" == $'network\nmanifest\nprovision\nwait\nmaintenance\nimport\nregister\nprovisioning\nintegrations\nsettings\nmedia\nsync-plan\nopenscap\ntrust' ]]
  : >"$LOG"
  MAINTENANCE_FAIL=true main >"$TEST_DIR/output"
  [[ "$(cat "$LOG")" == $'maintenance\nmanifest\nimport\nregister\nprovisioning\nintegrations\nsettings\nmedia\nsync-plan\nopenscap\ntrust' ]]
  jq -e '.status == "succeeded" and any(.phases[]; .name == "maintenance" and .status == "deferred")' \
    "$_WORKFLOW_JOURNAL" >/dev/null
  : >"$LOG"
  if STATE_FAIL=true main >"$TEST_DIR/output" 2>&1; then exit 1; fi
  [[ ! -s "$LOG" ]]
)
(
  # A supported package or version-maintenance failure becomes a deferred
  # workflow phase and a local-only triage notice. The managed checkpoint is
  # retained for deliberate rollback or inspection.
  source "$REPO_ROOT/satellite-lab/build-and-configure.sh"
  AAP_DEMO_DIR="$TEST_DIR/maintenance-notice"
  mock_scp() { :; }
  mock_virsh() {
    case "$1" in
      snapshot-list) : ;;
      snapshot-create-as) printf 'create %s\n' "$*" >>"$LOG" ;;
      snapshot-delete) printf 'delete %s\n' "$*" >>"$LOG" ;;
      *) return 1 ;;
    esac
  }
  mock_ssh() {
    case "$1" in
      'cat /proc/sys/kernel/random/boot_id') printf 'test-boot\n' ;;
      'bash -s')
        cat >/dev/null
        return 75
        ;;
      *) return 1 ;;
    esac
  }
  sleep() { :; }
  SAT_SCP=mock_scp SAT_SSH=mock_ssh VIRSH=mock_virsh
  : >"$LOG"
  rc=0
  _stage_maintenance >"$TEST_DIR/output" 2>&1 || rc=$?
  [ "$rc" -eq 75 ]
  grep -q '^create snapshot-create-as satellite aap-demo-maintenance-' "$LOG"
  ! grep -q '^delete snapshot-delete satellite aap-demo-maintenance-' "$LOG"
  notice=$(find "$AAP_DEMO_DIR/reports/outbox" -maxdepth 1 -name '*.eml' -type f | head -n1)
  [ -n "$notice" ]
  grep -Fq 'Satellite package update needs triage' "$notice"
  grep -Fq 'aap-demo steward scan' "$notice"
)
(
  source "$REPO_ROOT/satellite-lab/build-and-configure.sh"
  printf old-boot >"$TEST_DIR/boot"
  printf 0 >"$TEST_DIR/maintenance-calls"
  mock_scp() { :; }
  mock_virsh() {
    case "$1" in
      snapshot-list) : ;;
      snapshot-create-as) printf 'create %s\n' "$*" >>"$LOG" ;;
      snapshot-delete) printf 'delete %s\n' "$*" >>"$LOG" ;;
      *) return 1 ;;
    esac
  }
  sleep() { :; }
  mock_ssh() {
    case "$1" in
      'cat /proc/sys/kernel/random/boot_id') cat "$TEST_DIR/boot" ;;
      'bash -s')
        cat >/dev/null
        count=$(cat "$TEST_DIR/maintenance-calls")
        printf '%s' "$((count + 1))" >"$TEST_DIR/maintenance-calls"
        [ "$count" -ne 0 ] || return 194
        ;;
      systemd-run*) printf new-boot >"$TEST_DIR/boot" ;;
      *) return 1 ;;
    esac
  }
  SAT_SCP=mock_scp SAT_SSH=mock_ssh VIRSH=mock_virsh
  _stage_maintenance >"$TEST_DIR/output"
  [[ "$(cat "$TEST_DIR/maintenance-calls")" == 2 ]]
  [[ "$(cat "$TEST_DIR/boot")" == new-boot ]]
  grep -q '^create snapshot-create-as satellite aap-demo-maintenance-' "$LOG"
  grep -q '^delete snapshot-delete satellite aap-demo-maintenance-' "$LOG"
)
(
  source "$REPO_ROOT/satellite-lab/build-and-configure.sh"
  export TEST_DIR CONTENT_ORGS=1
  hammer() {
    case "$1 $2" in
      'organization list') printf '[{"Id":1,"Name":"Demo Org"},{"Id":3,"Name":"Default Organization"}]' ;;
      'subscription upload') printf '%s\n' "$4" >"$TEST_DIR/imported-org" ;;
      *)
        case "$*" in
          *'repository list'*)
            if [[ "$*" == *'--organization-id 1' ]] || [ "$CONTENT_ORGS" = 2 ]; then
              printf '[{"Id":8}]'
            else
              printf '[]'
            fi
            ;;
          *'organization list'*) printf '[{"Id":1,"Name":"Demo Org"},{"Id":3,"Name":"Default Organization"}]' ;;
          *) return 1 ;;
        esac
        ;;
    esac
  }
  export -f hammer
  mock_scp() { :; }
  mock_ssh() { bash -s; }
  SAT_SCP=mock_scp SAT_SSH=mock_ssh SAT_ORG=""
  _stage_upload_manifest >"$TEST_DIR/output"
  [[ "$(cat "$TEST_DIR/imported-org")" == 'Demo Org' ]]
  rm "$TEST_DIR/imported-org"
  mock_ssh() {
    [ "$1" = 'bash -s' ] || return 1
    cat >/dev/null
    printf '%s\n' 'Import is the same as existing data The following conflicts were found: [ MANIFEST_SAME ]' >&2
    return 1
  }
  _stage_upload_manifest >"$TEST_DIR/output"
  grep -Fq 'Subscription manifest is already imported; no upload change required' "$TEST_DIR/output"
  mock_ssh() { bash -s; }
  if CONTENT_ORGS=2 _stage_upload_manifest >"$TEST_DIR/output" 2>&1; then
    echo "FAIL: ambiguous content organizations were accepted" >&2
    exit 1
  fi
  [[ ! -e "$TEST_DIR/imported-org" ]]
  SAT_ORG="Custom's Org" _stage_upload_manifest >"$TEST_DIR/output"
  [[ "$(cat "$TEST_DIR/imported-org")" == "Custom's Org" ]]
)
echo "PASS: existing Satellite is maintained with one hypervisor checkpoint, sequential upgrades, and safe failure stops"
