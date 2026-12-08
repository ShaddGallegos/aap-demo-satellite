#!/usr/bin/env bash
# Guarded Post-Quantum Cryptography readiness asset pack. Enablement validates
# only checked-in content; it does not contact a host or alter cryptography.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTION="${1:-deploy}"

case "$ACTION" in
  --delete | delete)
    printf '%s\n' 'PQC readiness assets remain checked in; no AAP record, credential, host connection, or cryptographic setting was created by this addon.'
    exit 0
    ;;
  deploy | --prepare) ;;
  *)
    printf '%s\n' 'ERROR: Usage: deploy.sh [--prepare|--delete]' >&2
    exit 2
    ;;
esac

for path in \
  "$SCRIPT_DIR/playbooks/pqc_discovery.yml" \
  "$SCRIPT_DIR/playbooks/pqc_monitor.yml" \
  "$SCRIPT_DIR/playbooks/pqc_remediation_review.yml" \
  "$SCRIPT_DIR/execution-environment/requirements.yml" \
  "$SCRIPT_DIR/README.md"; do
  [ -f "$path" ] || {
    printf 'ERROR: Required PQC readiness asset is missing: %s\n' "$path" >&2
    exit 1
  }
done

if grep -REq 'validate_certs:[[:space:]]*false|GIT_SSL_NO_VERIFY|ignore_unreachable:[[:space:]]*true|shell:[[:space:]]|update-crypto-policies[[:space:]]+--set|systemctl[[:space:]]+(restart|reload)' \
  "$SCRIPT_DIR/playbooks" "$SCRIPT_DIR/execution-environment"; then
  printf '%s\n' 'ERROR: Refusing PQC readiness assets that bypass trust or alter cryptographic or service configuration.' >&2
  exit 1
fi

printf '%s\n' '✓ PQC readiness assets are prepared for review'
printf '%s\n' "  Assets: ${SCRIPT_DIR}"
printf '%s\n' '  Next: import the assets into an owned private AAP project, attach a reviewed Vault-backed credential, and run PQC | Discovery against a canary or Satellite-managed inventory.'
printf '%s\n' '  No AAP object, credential, inventory, host connection, package, crypto policy, SSH/TLS configuration, Satellite content setting, or service was changed.'
