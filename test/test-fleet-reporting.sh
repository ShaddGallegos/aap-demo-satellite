#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
addon="$root/addons/fleet-reporting"

python3 "$root/scripts/validate-addon-contract.py" "$addon/scenario.json" >/dev/null
bash -n "$addon/deploy.sh"
bash -n "$root/fleet-reporting/scripts/run-live-demo.sh"
[ -f "$root/fleet-reporting/ansible/playbooks/preflight-fleet-reporting.yml" ]
python3 "$root/fleet-reporting/observability/validate_telemetry_profile.py" \
  "$root/fleet-reporting/observability/telemetry-profile.example.json" >/dev/null

output=$(bash "$addon/deploy.sh")
grep -Fq 'Fleet Reporting assets are prepared for review' <<<"$output"
grep -Fq 'No RHEL node' <<<"$output"

disable_output=$(bash "$addon/deploy.sh" --delete)
grep -Fq 'no reporting node' <<<"$disable_output"
