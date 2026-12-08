#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/includes/feature-gate.sh"

passed=0
failed=0

check() {
  local name="$1"
  shift
  if "$@"; then
    printf '✓ %s\n' "$name"
    passed=$((passed + 1))
  else
    printf '✗ %s\n' "$name" >&2
    failed=$((failed + 1))
  fi
}

accept_exact_feature() {
  QUIET=true AAP_DEMO_FEATURE_CONSENT=portal-operator \
    aap_demo_feature_gate portal-operator preview 'fixture notice' >/dev/null
}

reject_global_bypass() {
  ! QUIET=true AAP_DEMO_FEATURE_CONSENT=all \
    aap_demo_feature_gate portal-operator preview 'fixture notice' >/dev/null 2>&1
}

allow_standard_contract_without_consent() {
  QUIET=true AAP_DEMO_FEATURE_CONSENT='' \
    aap_demo_addon_safety_gate "$ROOT/addons/gitea/scenario.json" >/dev/null
}

require_preview_contract_consent() {
  ! QUIET=true AAP_DEMO_FEATURE_CONSENT='' \
    aap_demo_addon_safety_gate "$ROOT/addons/portal-operator/scenario.json" >/dev/null 2>&1
}

accept_batch_exact_features() {
  QUIET=true AAP_DEMO_FEATURE_CONSENT=portal-operator,satellite-manifest \
    aap_demo_addon_safety_gate_batch \
      "$ROOT/addons/portal-operator/scenario.json" \
      "$ROOT/addons/satellite-manifest/scenario.json" >/dev/null
}

reject_batch_without_exact_features() {
  ! QUIET=true AAP_DEMO_FEATURE_CONSENT='' \
    aap_demo_addon_safety_gate_batch \
      "$ROOT/addons/portal-operator/scenario.json" \
      "$ROOT/addons/satellite-manifest/scenario.json" >/dev/null 2>&1
}

cli_invokes_contract_gate_before_deployment() {
  grep -Fq 'aap_demo_addon_safety_gate "$addon_dir/scenario.json" || return 1' "$ROOT/aap-demo.sh"
}

check exact_feature_consent_is_accepted accept_exact_feature
check global_bypass_is_rejected reject_global_bypass
check standard_contract_does_not_prompt allow_standard_contract_without_consent
check preview_contract_requires_consent require_preview_contract_consent
check batch_accepts_exact_feature_consents accept_batch_exact_features
check batch_requires_all_exact_feature_consents reject_batch_without_exact_features
check cli_invokes_contract_gate_before_deployment cli_invokes_contract_gate_before_deployment

printf '\nPassed: %d  Failed: %d\n' "$passed" "$failed"
test "$failed" -eq 0
