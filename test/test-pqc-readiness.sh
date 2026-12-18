#!/usr/bin/env bash
# Regression coverage for the non-changing PQC readiness asset pack.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ADDON="$ROOT/addons/pqc-readiness"

python3 "$ROOT/scripts/validate-addon-contract.py" "$ADDON/scenario.json" >/dev/null
bash "$ADDON/deploy.sh" >/dev/null
bash "$ADDON/deploy.sh" --delete >/dev/null

# Local-only packs must not invoke cluster-wide add-on wiring, which could
# reconcile unrelated retained Fleet nodes while validating static assets.
enable_block=$(sed -n '/^cmd_enable()/,/^cmd_wire()/p' "$ROOT/aap-demo.sh")
grep -Fq '_aap_demo_local_asset_addon "$addon"' <<<"$enable_block" || {
  echo "FAIL: local-only asset add-ons are not isolated from global wiring" >&2
  exit 1
}
local_asset_helper=$(sed -n '/^_aap_demo_local_asset_addon()/,/^}/p' "$ROOT/aap-demo.sh")
for addon in fleet-reporting pqc-readiness rhel-leapp-upgrade; do
  grep -Fq "$addon" <<<"$local_asset_helper" || {
    echo "FAIL: $addon is not classified as a local-only asset pack" >&2
    exit 1
  }
done

for file in "$ADDON"/playbooks/pqc_discovery.yml "$ADDON"/playbooks/pqc_remediation_review.yml; do
  grep -Fq 'serial: 1' "$file" || {
    echo "FAIL: $file is not limited to one host at a time" >&2
    exit 1
  }
done

discovery="$ADDON/playbooks/pqc_discovery.yml"
review="$ADDON/playbooks/pqc_remediation_review.yml"
grep -Fq 'update-crypto-policies, --show' "$discovery"
grep -Fq 'sshd, -T' "$discovery"
grep -Fq 'pqc_readiness_discovery' "$discovery"
grep -Fq 'pqc_change_reference' "$review"
grep -Fq 'pqc_canary_validation_complete' "$review"
grep -Fq 'reviewed-no-change' "$review"

if grep -REq 'validate_certs:[[:space:]]*false|GIT_SSL_NO_VERIFY|ignore_unreachable:[[:space:]]*true|shell:[[:space:]]|update-crypto-policies[[:space:]]+--set|systemctl[[:space:]]+(restart|reload)' \
  "$ADDON/playbooks" "$ADDON/execution-environment"; then
  echo "FAIL: PQC asset pack contains a trust bypass or changing command" >&2
  exit 1
fi

echo "PASS: PQC readiness assets are read-only, scoped, and approval-preserving"
