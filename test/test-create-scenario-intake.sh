#!/usr/bin/env bash
# shellcheck disable=SC2329 # Stub functions are invoked indirectly by eval-loaded intake code.
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
intake=$(sed -n '/^_aap_demo_create_scenario_intake() {$/,/^}$/p' "$repo_root/aap-demo.sh")
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT

(
  ESD_CREATE=true
  SATELLITE_ONLY=false
  FULL_DEMO=true
  calls="$test_dir/esd.calls"
  _err() { printf 'ERROR: %s\n' "$*" >&2; }
  aap_demo_feature_gate() { printf 'gate:%s:%s\n' "$1" "$2" >>"$calls"; }
  _fleet_delegate_v2() {
    printf 'v2:%s\n' "$*" >>"$calls"
    case "$*" in *approval-status*) return 1 ;; esac
  }
  aap_demo_pull_secret_get() { printf 'pull-secret-fixture'; }
  aap_demo_vault_get() { return 1; }
  aap_demo_pull_secret_fetch_redhat() { return 1; }
  eval "$intake"
  _aap_demo_create_scenario_intake
)
grep -Fxq 'gate:esd-local-create:guarded' "$test_dir/esd.calls"
grep -Fxq 'v2:scenario record --scenario rhis --yes' "$test_dir/esd.calls"
grep -Fxq 'v2:scenario approve --roadmap-id RM-AUTO-01' "$test_dir/esd.calls"

(
  ESD_CREATE=true
  SATELLITE_ONLY=false
  FULL_DEMO=false
  calls="$test_dir/esd-reuse.calls"
  _err() { printf 'ERROR: %s\n' "$*" >&2; }
  aap_demo_feature_gate() { printf 'gate:%s:%s\n' "$1" "$2" >>"$calls"; }
  _fleet_delegate_v2() { printf 'v2:%s\n' "$*" >>"$calls"; }
  aap_demo_pull_secret_get() { printf 'pull-secret-fixture'; }
  aap_demo_vault_get() { return 1; }
  aap_demo_pull_secret_fetch_redhat() { return 1; }
  eval "$intake"
  _aap_demo_create_scenario_intake
)
grep -Fxq 'v2:scenario approval-status --roadmap-id RM-AUTO-01 --scenario rhis --boundary local' "$test_dir/esd-reuse.calls"
if grep -Fq 'v2:scenario approve --roadmap-id RM-AUTO-01' "$test_dir/esd-reuse.calls"; then
  echo 'FAIL: RHIS intake prompted again despite a current local approval' >&2
  exit 1
fi

(
  ESD_CREATE=false
  SATELLITE_ONLY=true
  FULL_DEMO=false
  calls="$test_dir/satellite.calls"
  _err() { printf 'ERROR: %s\n' "$*" >&2; }
  aap_demo_feature_gate() { printf 'gate:%s:%s\n' "$1" "$2" >>"$calls"; }
  _fleet_delegate_v2() {
    printf 'unexpected-rhis-scenario-call\n' >&2
    return 1
  }
  aap_demo_pull_secret_get() {
    printf 'unexpected-pull-secret-read\n' >&2
    return 1
  }
  aap_demo_vault_get() { return 1; }
  aap_demo_pull_secret_fetch_redhat() { return 1; }
  eval "$intake"
  _aap_demo_create_scenario_intake
)
grep -Fxq 'gate:satellite-local-create:guarded' "$test_dir/satellite.calls"
if grep -Rq 'pull-secret-fixture' "$test_dir"; then
  echo 'FAIL: pull-secret fixture leaked into intake evidence' >&2
  exit 1
fi
printf '%s\n' 'PASS: every create profile uses exact Vault-backed consent before consuming its prerequisites'
