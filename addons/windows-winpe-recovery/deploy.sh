#!/usr/bin/env bash
# Guarded clean-room WinPE recovery runbook.  It only validates local files so
# an operator can review them before making any provider-specific integration.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTION="${1:-deploy}"

case "$ACTION" in
  --delete | delete)
    printf '%s\n' 'WinPE recovery assets remain checked in; no ISO, provider credential, virtual machine, or Windows host was created by this addon.'
    exit 0
    ;;
  deploy | --prepare) ;;
  *)
    printf '%s\n' 'ERROR: Usage: deploy.sh [--prepare|--delete]' >&2
    exit 2
    ;;
esac

if [ "${WINPE_RECOVERY_LAB_PREPARE:-false}" != true ]; then
  printf '%s\n' 'ERROR: WinPE recovery preparation is guarded because a provider integration can alter boot media and virtual machine state.' >&2
  printf '%s\n' 'Review addons/windows-winpe-recovery/README.md, then run:' >&2
  printf '%s\n' '  WINPE_RECOVERY_LAB_PREPARE=true aap-demo enable windows-winpe-recovery' >&2
  exit 2
fi

for path in \
  "$SCRIPT_DIR/playbooks/winpe_recovery_preflight.yml" \
  "$SCRIPT_DIR/playbooks/windows_post_recovery_health.yml" \
  "$SCRIPT_DIR/execution-environment/requirements.yml" \
  "$SCRIPT_DIR/RUNBOOK.md"; do
  [ -f "$path" ] || {
    printf 'ERROR: Required WinPE recovery asset is missing: %s\n' "$path" >&2
    exit 1
  }
done

if grep -REq 'validate_certs:[[:space:]]*false|server_cert_validation:[[:space:]]*(ignore|false)|GIT_SSL_NO_VERIFY|VMWARE_(USER|PASSWORD)' \
  "$SCRIPT_DIR/playbooks" "$SCRIPT_DIR/RUNBOOK.md"; then
  printf '%s\n' 'ERROR: Refusing an insecure WinPE recovery asset pack.' >&2
  exit 1
fi

printf '%s\n' '✓ WinPE recovery assets are prepared for review'
printf '%s\n' "  Assets: ${SCRIPT_DIR}"
printf '%s\n' '  Next: run the read-only preflight in an owned AAP project, then implement one provider action only after review, a change record, and rollback testing.'
printf '%s\n' '  No WinPE ISO, upload, media attach, power action, boot-order change, provider connection, or Windows host change was performed.'
