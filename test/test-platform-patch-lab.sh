#!/usr/bin/env bash
# Regression tests for local-only cross-platform patch-lab plans.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT

_err() { printf 'ERROR: %s\n' "$*" >&2; }
# shellcheck source=../includes/platform-patch-lab.sh
source "$REPO_ROOT/includes/platform-patch-lab.sh"

for platform in rhel-leapp windows oracle-linux ubuntu suse; do
  profile="$TEST_DIR/$platform.json"
  cmd_patch_lab profile init "$platform" "$profile"
  test "$(stat -c '%a' "$profile")" = 600
  if cmd_patch_lab profile validate "$profile" >/dev/null 2>&1; then
    echo "FAIL: incomplete $platform profile was accepted" >&2
    exit 1
  fi
  jq '
    .name = "customer-patch-lab" |
    .inventory_ref = "external:customer-inventory" |
    .credential_ref = "aap_demo.patch_labs.customer_automation" |
    .approvals = {content_source_reviewed:true, maintenance_window_approved:true}
    | if .platform == "rhel-leapp" then .leapp = {mode:"next-major",source_major:8,target_major:9,target_release:"9.10",channel:"",preupgrade_report_reviewed:true,inhibitors_resolved:true,answerfile_reviewed:true,backup_verified:true,recovery_method:"snapshot",recovery_evidence_ref:"external:snapshot-123",recovery_restore_tested:true,rollback_plan_ref:"external:rollback-runbook",application_validation_plan_ref:"external:app-validation-123",compliance_baseline_ref:"external:baseline-123",change_reference:"external:change-123"} else . end
  ' "$profile" >"$TEST_DIR/$platform-ready.json"
  cmd_patch_lab profile validate "$TEST_DIR/$platform-ready.json" >/dev/null
done

cmd_patch_lab profile init windows "$TEST_DIR/owner-only/windows.json" >/dev/null
test "$(stat -c '%a' "$TEST_DIR/owner-only")" = 700

jq '.satellite.enabled = true' "$TEST_DIR/oracle-linux-ready.json" >"$TEST_DIR/oracle-satellite-enabled.json"
if cmd_patch_lab prepare "$TEST_DIR/oracle-satellite-enabled.json" >/dev/null 2>&1; then
  echo "FAIL: Satellite catalog preparation ran without --apply" >&2
  exit 1
fi
if ! PATCH_LAB_APPLY=true AAP_DEMO_PATCH_LAB_BUILDER=/usr/bin/true \
  cmd_patch_lab prepare "$TEST_DIR/oracle-satellite-enabled.json" >/dev/null; then
  echo "FAIL: explicit Satellite catalog preparation did not delegate to its reconciler" >&2
  exit 1
fi

if jq '.[("pass" + "word")] = "not-allowed"' "$TEST_DIR/windows-ready.json" >"$TEST_DIR/unsafe.json" \
  && cmd_patch_lab profile validate "$TEST_DIR/unsafe.json" >/dev/null 2>&1; then
  echo "FAIL: plaintext secret-like patch-lab profile field was accepted" >&2
  exit 1
fi

if jq '.update_authority.kind = "wsus" | .update_authority.wsus_url = "http://wsus.example.test"' "$TEST_DIR/windows-ready.json" >"$TEST_DIR/wsus-insecure-url.json" \
  && cmd_patch_lab profile validate "$TEST_DIR/wsus-insecure-url.json" >/dev/null 2>&1; then
  echo "FAIL: WSUS plan without an HTTPS endpoint was accepted" >&2
  exit 1
fi

if jq '.update_authority.kind = "wsus" | .update_authority.wsus_url = ""' "$TEST_DIR/windows-ready.json" >"$TEST_DIR/wsus-missing-url.json" \
  && cmd_patch_lab profile validate "$TEST_DIR/wsus-missing-url.json" >/dev/null 2>&1; then
  echo "FAIL: WSUS plan without an HTTPS endpoint was accepted" >&2
  exit 1
fi

if jq '.platform = "ubuntu" | .update_authority.kind = "satellite-custom-rpm"' "$TEST_DIR/ubuntu-ready.json" >"$TEST_DIR/unsupported-authority.json" \
  && cmd_patch_lab profile validate "$TEST_DIR/unsupported-authority.json" >/dev/null 2>&1; then
  echo "FAIL: unsupported Ubuntu update authority was accepted" >&2
  exit 1
fi

if ! jq '.update_authority.kind = "satellite-custom-rpm" | .update_authority.repository_baseurl = "https://satellite.example.test/pulp/content/customer/oracle/9"' "$TEST_DIR/oracle-linux-ready.json" >"$TEST_DIR/oracle-satellite-relay.json" \
  || ! cmd_patch_lab profile validate "$TEST_DIR/oracle-satellite-relay.json" >/dev/null; then
  echo "FAIL: secure experimental Satellite RPM relay profile was not accepted" >&2
  exit 1
fi

if jq '.leapp.target_major = 10 | .leapp.target_release = "10.2"' "$TEST_DIR/rhel-leapp-ready.json" >"$TEST_DIR/rhel-direct-major-skip.json" \
  && cmd_patch_lab profile validate "$TEST_DIR/rhel-direct-major-skip.json" >/dev/null 2>&1; then
  echo "FAIL: direct multi-major Leapp profile was accepted" >&2
  exit 1
fi

if jq '.leapp.preupgrade_report_reviewed = false' "$TEST_DIR/rhel-leapp-ready.json" >"$TEST_DIR/rhel-unreviewed-report.json" \
  && cmd_patch_lab profile validate "$TEST_DIR/rhel-unreviewed-report.json" >/dev/null 2>&1; then
  echo "FAIL: Leapp profile with unreviewed pre-upgrade report was accepted" >&2
  exit 1
fi

echo "PASS: patch-lab profiles remain local, reference-only, and secret-free"
