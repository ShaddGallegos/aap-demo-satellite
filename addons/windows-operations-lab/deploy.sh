#!/usr/bin/env bash
# Guarded clean-room Windows operations asset pack.  This addon deliberately
# creates no controller object, credential, inventory, target connection, or
# Windows change.  Operators review/import the versioned assets explicitly.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTION="${1:-deploy}"

case "$ACTION" in
  --delete | delete)
    printf '%s\n' 'Windows operations assets remain checked in; no AAP record, credential, or Windows host was created by this addon.'
    exit 0
    ;;
  deploy | --prepare) ;;
  *)
    printf '%s\n' 'ERROR: Usage: deploy.sh [--prepare|--delete]' >&2
    exit 2
    ;;
esac

if [ "${WINDOWS_OPERATIONS_LAB_PREPARE:-false}" != true ]; then
  printf '%s\n' 'ERROR: Windows operations preparation is guarded because imported jobs can patch or restart services.' >&2
  printf '%s\n' 'Review addons/windows-operations-lab/README.md, then run:' >&2
  printf '%s\n' '  WINDOWS_OPERATIONS_LAB_PREPARE=true aap-demo enable windows-operations-lab' >&2
  exit 2
fi

for path in \
  "$SCRIPT_DIR/playbooks/windows_health_check.yml" \
  "$SCRIPT_DIR/playbooks/windows_patch.yml" \
  "$SCRIPT_DIR/playbooks/windows_service_recovery.yml" \
  "$SCRIPT_DIR/execution-environment/requirements.yml"; do
  [ -f "$path" ] || {
    printf 'ERROR: Required Windows operations asset is missing: %s\n' "$path" >&2
    exit 1
  }
done

if grep -REq 'validate_certs:[[:space:]]*false|server_cert_validation:[[:space:]]*(ignore|false)|GIT_SSL_NO_VERIFY|ansible_winrm_transport:[[:space:]]*basic' \
  "$SCRIPT_DIR/playbooks" "$SCRIPT_DIR/execution-environment"; then
  printf '%s\n' 'ERROR: Refusing an insecure Windows operations asset pack.' >&2
  exit 1
fi

printf '%s\n' '✓ Windows operations assets are prepared for review'
printf '%s\n' "  Assets: ${SCRIPT_DIR}"
printf '%s\n' '  Next: import the assets into an owned private project, attach a Vault-backed AAP credential, and run the read-only health check first.'
printf '%s\n' '  No AAP object, credential, connection, update, reboot, service restart, or Windows host change was performed.'
