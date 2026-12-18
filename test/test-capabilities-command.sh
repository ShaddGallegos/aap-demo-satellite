#!/usr/bin/env bash
# Verify the read-only CLI feature catalog uses validated scenario contracts.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

text_output="$(QUIET=true "${ROOT_DIR}/aap-demo.sh" capabilities)"
grep -Fq "Project capabilities (read-only" <<<"${text_output}"
grep -Eq '^  grafana[[:space:]]+' <<<"${text_output}"
grep -Eq '^  ao-eap[[:space:]]+read-only' <<<"${text_output}"

json_output="$(QUIET=true "${ROOT_DIR}/aap-demo.sh" --json capabilities)"
python3 -c '
import json
import sys

payload = json.load(sys.stdin)
assert payload["schema_version"] == 1
items = {item["id"]: item for item in payload["capabilities"]}
assert items["grafana"]["dashboard_action"] is True
assert items["ao-eap"]["dashboard_action"] is False
assert items["fleet"]["command_surface"] == "v2-native"
assert items["grafana"]["command_surface"] == "legacy-only"
' <<<"${json_output}"

echo "PASS: capabilities command exposes safe feature metadata"
