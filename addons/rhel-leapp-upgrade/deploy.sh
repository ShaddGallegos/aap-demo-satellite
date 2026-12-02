#!/usr/bin/env bash
# Guarded RHEL major-version upgrade automation asset pack. Enablement validates
# only checked-in content; it never contacts a host, installs Leapp, launches an
# AAP job, creates a controller credential, or performs an upgrade.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ACTION="${1:-deploy}"

case "$ACTION" in
  --delete | delete)
    printf '%s\n' 'RHEL Leapp assets remain checked in; no AAP record or host was changed by this addon.'
    exit 0
    ;;
  deploy | --prepare) ;;
  *)
    printf '%s\n' 'ERROR: Usage: deploy.sh [--prepare|--delete]' >&2
    exit 2
    ;;
esac

if [ "${RHEL_LEAPP_UPGRADE_PREPARE:-false}" != true ]; then
  printf '%s\n' 'ERROR: RHEL Leapp preparation is guarded because the supplied playbooks can reboot and replace an operating system.' >&2
  printf '%s\n' 'Review addons/rhel-leapp-upgrade/README.md, then run:' >&2
  printf '%s\n' '  RHEL_LEAPP_UPGRADE_PREPARE=true aap-demo enable rhel-leapp-upgrade'
  exit 2
fi

for path in \
  "$SCRIPT_DIR/playbooks/leapp_assess.yml" \
  "$SCRIPT_DIR/playbooks/leapp_estate_report.yml" \
  "$SCRIPT_DIR/playbooks/leapp_preupgrade.yml" \
  "$SCRIPT_DIR/playbooks/leapp_remediation_adapter.yml" \
  "$SCRIPT_DIR/playbooks/adapters/subscription-manager-refresh.yml" \
  "$SCRIPT_DIR/playbooks/leapp_upgrade.yml" \
  "$SCRIPT_DIR/playbooks/leapp_postupgrade.yml" \
  "$SCRIPT_DIR/playbooks/leapp_compliance_validate.yml" \
  "$SCRIPT_DIR/playbooks/leapp_upgrade_path_plan.yml" \
  "$SCRIPT_DIR/execution-environment/requirements.yml" \
  "$SCRIPT_DIR/ao/README.md"; do
  [ -f "$path" ] || {
    printf 'ERROR: Required RHEL Leapp asset is missing: %s\n' "$path" >&2
    exit 1
  }
done

if grep -REq 'validate_certs:[[:space:]]*false|GIT_SSL_NO_VERIFY|ignore_unreachable:[[:space:]]*true|shell:[[:space:]]' \
  "$SCRIPT_DIR/playbooks" "$SCRIPT_DIR/execution-environment"; then
  printf '%s\n' 'ERROR: Refusing an insecure RHEL Leapp asset pack.' >&2
  exit 1
fi

printf '%s\n' '✓ RHEL Leapp major-upgrade assets are prepared for review'
printf '%s\n' "  Assets: ${SCRIPT_DIR}"
printf '%s\n' '  Next: import the assets into an owned private AAP project, run assessment and pre-upgrade templates first, then use an AO approval workflow for one approved host and one consecutive major-version hop.'
printf '%s\n' '  No AAP object, credential, target connection, package installation, Leapp command, reboot, or operating-system change was performed.'
