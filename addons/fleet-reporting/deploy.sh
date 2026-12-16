#!/usr/bin/env bash
# Guarded Fleet Reporting asset-pack preparation. This validates only the
# checked-in files; actual deployment stays operator-run and inventory-scoped.
set -euo pipefail

addon_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
asset_root="$(cd "${addon_dir}/../.." && pwd)/fleet-reporting"
action="${1:-deploy}"

case "$action" in
  --delete | delete)
    printf '%s\n' 'Fleet Reporting assets remain checked in; no reporting node, telemetry source, EDA activation, model endpoint, or managed host was created by this addon.'
    exit 0
    ;;
  deploy | --prepare) ;;
  *)
    printf '%s\n' 'ERROR: Usage: deploy.sh [--prepare|--delete]' >&2
    exit 2
    ;;
esac

required_files=(
  "$asset_root/README.md"
  "$asset_root/ansible/playbooks/deploy-fleet-reporting.yml"
  "$asset_root/ansible/playbooks/preflight-fleet-reporting.yml"
  "$asset_root/ansible/roles/detect_platform/tasks/main.yml"
  "$asset_root/ansible/roles/fleet_reporting_node/tasks/main.yml"
  "$asset_root/ansible/roles/fleet_reporting_portal/tasks/main.yml"
  "$asset_root/ansible/roles/fleet_reporting_triage/tasks/main.yml"
  "$asset_root/ansible/roles/remediate_infra/tasks/main.yml"
  "$asset_root/grafana/dashboards/fleet-overview.json"
  "$asset_root/grafana/dashboards/fleet-node-drilldown.json"
  "$asset_root/portal/site/index.html"
  "$asset_root/common/evidence_store.py"
  "$asset_root/reporting/fleet_reporting.py"
  "$asset_root/triage/fleet_triage.py"
  "$asset_root/eda/rulebooks/fleet-triage.yml"
  "$asset_root/eda/playbooks/triage-normalized-alert.yml"
  "$asset_root/observability/telemetry-profile.example.json"
  "$asset_root/observability/validate_telemetry_profile.py"
  "$asset_root/integration/validate-reporting-node.yml"
  "$asset_root/integration/eda-triage-ingress.md"
  "$asset_root/supply-chain/generate-sbom.py"
  "$asset_root/scripts/run-live-demo.sh"
  "$asset_root/../docs/fleet-reporting-architecture.md"
)

for path in "${required_files[@]}"; do
  [ -f "$path" ] || {
    printf 'ERROR: Required Fleet Reporting asset is missing: %s\n' "$path" >&2
    exit 1
  }
done

if grep -REq 'validate_certs:[[:space:]]*false|GIT_SSL_NO_VERIFY|curl[[:space:]].*-k|setenforce[[:space:]]+0|firewall-cmd[[:space:]].*--add-service|0\.0\.0\.0/0' \
  "$asset_root/ansible" "$asset_root/eda" "$asset_root/triage" "$asset_root/scripts"; then
  printf '%s\n' 'ERROR: Refusing Fleet Reporting assets that bypass TLS, SELinux, or scoped firewall controls.' >&2
  exit 1
fi

printf '%s\n' '✓ Fleet Reporting assets are prepared for review'
printf '%s\n' "  Assets: ${asset_root}"
printf '%s\n' '  Next: review docs/fleet-reporting-architecture.md, select an approved disposable reporting node and inventory, then run the documented Ansible syntax checks and scoped deployment.'
printf '%s\n' '  No RHEL node, data source, log stream, report, AAP object, EDA activation, model endpoint, provider, firewall rule, SELinux label, credential, or remediation action was changed.'
