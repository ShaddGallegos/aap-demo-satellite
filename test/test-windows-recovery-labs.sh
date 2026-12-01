#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
OPERATIONS="$ROOT/addons/windows-operations-lab"
RECOVERY="$ROOT/addons/windows-winpe-recovery"
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

for addon in "$OPERATIONS" "$RECOVERY"; do
  python3 "$ROOT/scripts/validate-addon-contract.py" "$addon/scenario.json" >/dev/null
  bash -n "$addon/deploy.sh"
  if "$addon/deploy.sh" >"$TMP/guard" 2>&1; then
    echo "FAIL: $(basename "$addon") accepted a missing explicit preparation acknowledgement" >&2
    exit 1
  fi
done

WINDOWS_OPERATIONS_LAB_PREPARE=true "$OPERATIONS/deploy.sh" >"$TMP/operations"
WINPE_RECOVERY_LAB_PREPARE=true "$RECOVERY/deploy.sh" >"$TMP/recovery"
grep -Fq 'No AAP object, credential, connection, update, reboot, service restart, or Windows host change was performed.' "$TMP/operations"
grep -Fq 'No WinPE ISO, upload, media attach, power action, boot-order change, provider connection, or Windows host change was performed.' "$TMP/recovery"

if grep -REq 'validate_certs:[[:space:]]*false|server_cert_validation:[[:space:]]*(ignore|false)|GIT_SSL_NO_VERIFY|ansible_winrm_transport:[[:space:]]*basic|VMWARE_(USER|PASSWORD)' \
  "$OPERATIONS/playbooks" "$OPERATIONS/execution-environment" \
  "$RECOVERY/playbooks" "$RECOVERY/RUNBOOK.md"; then
  echo 'FAIL: Windows lab contains an insecure transport, TLS bypass, or provider environment credential pattern' >&2
  exit 1
fi

grep -Fq 'windows_change_approved | bool' "$OPERATIONS/playbooks/windows_patch.yml"
grep -Fq "windows_allowed_service in ['W3SVC', 'WinRM']" "$OPERATIONS/playbooks/windows_service_recovery.yml"
grep -Fq 'ansible.windows' "$OPERATIONS/execution-environment/requirements.yml"
grep -Fq 'recovery_change_approved | bool' "$RECOVERY/playbooks/winpe_recovery_preflight.yml"
grep -Fq "recovery_platform in ['vmware', 'kubevirt']" "$RECOVERY/playbooks/winpe_recovery_preflight.yml"
grep -Fq 'No ISO generation, upload, media attach, power action, boot-order change' "$RECOVERY/playbooks/winpe_recovery_preflight.yml"
grep -Fq 'ansible.windows' "$RECOVERY/execution-environment/requirements.yml"
grep -Fq 'windows-operations-lab' "$ROOT/config/addons-dashboard.json"
grep -Fq 'windows-winpe-recovery' "$ROOT/config/addons-dashboard.json"
grep -Fq 'confirm_windows_operations_prepare' "$ROOT/dashboard/server.py"
grep -Fq 'confirm_winpe_recovery_prepare' "$ROOT/dashboard/server.py"
grep -Fq 'windows-operations-lab' "$ROOT/aap-demo.sh"
grep -Fq 'windows-winpe-recovery' "$ROOT/aap-demo.sh"

echo 'PASS: Windows operations and WinPE recovery labs are clean-room, opt-in, TLS-safe, and non-mutating on preparation'
