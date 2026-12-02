#!/usr/bin/env bash
# Regression coverage for guarded, approval-gated RHEL Leapp upgrade assets.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ADDON="$ROOT/addons/rhel-leapp-upgrade"

if RHEL_LEAPP_UPGRADE_PREPARE=false bash "$ADDON/deploy.sh" >/dev/null 2>&1; then
  echo "FAIL: Leapp assets prepared without explicit acknowledgement" >&2
  exit 1
fi
RHEL_LEAPP_UPGRADE_PREPARE=true bash "$ADDON/deploy.sh" >/dev/null

for file in "$ADDON"/playbooks/*.yml; do
  grep -Fq 'serial: 1' "$file" || {
    echo "FAIL: $file is not limited to one host at a time" >&2
    exit 1
  }
done

upgrade="$ADDON/playbooks/leapp_upgrade.yml"
preupgrade="$ADDON/playbooks/leapp_preupgrade.yml"
plan="$ADDON/playbooks/leapp_upgrade_path_plan.yml"
estate="$ADDON/playbooks/leapp_estate_report.yml"
remediation="$ADDON/playbooks/leapp_remediation_adapter.yml"
postupgrade="$ADDON/playbooks/leapp_postupgrade.yml"
compliance="$ADDON/playbooks/leapp_compliance_validate.yml"
grep -Fq 'rhel_leapp_execution_approved' "$upgrade"
grep -Fq 'rhel_leapp_reboot_approved' "$upgrade"
grep -Fq 'rhel_leapp_backup_verified' "$upgrade"
grep -Fq 'rhel_leapp_rollback_plan_reference' "$upgrade"
grep -Fq 'rhel_leapp_inhibitors_resolved' "$upgrade"
grep -Fq 'rhel_leapp_answerfile_reviewed' "$upgrade"
grep -Fq 'rhel_leapp_recovery_method' "$upgrade"
grep -Fq 'rhel_leapp_recovery_restore_tested' "$upgrade"
grep -Fq 'rhel_leapp_application_validation_plan_reference' "$upgrade"
grep -Fq 'rhel_leapp_compliance_baseline_reference' "$upgrade"
grep -Fq 'leapp, upgrade, --target' "$upgrade"
grep -Fq 'leapp, preupgrade, --target' "$preupgrade"
grep -Fq 'leapp-report.txt' "$preupgrade"
grep -Fq "'inhibitor' not in" "$preupgrade"
grep -Fq 'one consecutive major-version hop' "$plan"
grep -Fq 'rhel_leapp_estate_report' "$estate"
grep -Fq 'set_stats' "$estate"
grep -Fq "subscription-manager-refresh" "$remediation"
grep -Fq 'include_tasks' "$remediation"
grep -Fq 'rhel_leapp_expected_systemd_units' "$postupgrade"
grep -Fq 'service_facts' "$postupgrade"
grep -Fq 'rhel_leapp_compliance_baseline_reference' "$compliance"
grep -Fq 'oscap' "$compliance"

if grep -REq 'validate_certs:[[:space:]]*false|GIT_SSL_NO_VERIFY|ignore_unreachable:[[:space:]]*true|shell:[[:space:]]' \
  "$ADDON/playbooks" "$ADDON/execution-environment"; then
  echo "FAIL: Leapp assets contain an insecure bypass" >&2
  exit 1
fi

echo "PASS: RHEL Leapp assets are guarded, serial, approval-gated, and trust-preserving"
