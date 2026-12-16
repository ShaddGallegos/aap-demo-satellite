#!/usr/bin/env bash
# Regression checks for trusted TLS in local AO integrations.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT

# shellcheck source=../includes/addon-wire.sh
source "$repo_root/includes/addon-wire.sh"

ca_file="$test_dir/ingress-ca.crt"
printf '%s\n' '-----BEGIN CERTIFICATE-----' 'synthetic CA' '-----END CERTIFICATE-----' >"$ca_file"
AAP_DEMO_AO_CA_FILE="$ca_file"

config=$(wire_ao_integration_config_json mcp_server https://mcp.example.test/mcp)
[ "$(jq -r '.allow_http' <<<"$config")" = false ]
[ "$(jq -r '.insecure_skip_tls_verify' <<<"$config")" = false ]
[ "$(jq -r '.ca_certificate' <<<"$config")" = "$(<"$ca_file")" ]

missing_ca="$test_dir/missing-ca.crt"
AAP_DEMO_AO_CA_FILE="$missing_ca"
if wire_ao_integration_config_json mcp_server https://mcp.example.test/mcp >/dev/null 2>&1; then
  echo 'FAIL: AO integration configuration accepted a missing CA' >&2
  exit 1
fi

if rg -n 'insecure_skip_tls_verify[[:space:]]*[:=][[:space:]]*(\$true|true)' \
  "$repo_root/includes/addon-wire.sh" "$repo_root/addons/ao-pr-testing/deploy.sh" \
  "$repo_root/powershell/native/Private/NativeAoWire.ps1" >/dev/null; then
  echo 'FAIL: AO wiring retains a TLS verification bypass' >&2
  exit 1
fi

echo 'AO integration TLS checks passed'
