#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT

export AAP_DEMO_DIR="$TEST_DIR/state"
# shellcheck source=../includes/operation-state.sh
source "$ROOT/includes/operation-state.sh"

[ "$(aap_demo_operation_state_json)" = "null" ]
mkdir -p "$AAP_DEMO_DIR"
printf '%s\n' '{"schema_version":1,"id":"0123456789abcdef","scope":"environment-blueprint","action":"deploy","state":"failed","attempt":2,"error_category":"command-failed","next_action":"Review local result","started_at":"2026-12-17T18:45:00Z","completed_at":"2026-12-17T18:46:00Z","output":"token=never-expose","message":"password=never-expose"}' >"$AAP_DEMO_OPERATION_STATE_FILE"

summary=$(aap_demo_operation_state_json)
jq -e '.schema_version == 1 and .id == "0123456789abcdef" and .state == "failed" and .attempt == 2 and .error_category == "command-failed"' <<<"$summary" >/dev/null
if grep -Eq 'never-expose|output|message' <<<"$summary"; then
  echo "FAIL: operation state reader exposed a disallowed field" >&2
  exit 1
fi

printf '%s\n' '{"schema_version":1,"id":"not-an-operation-id"}' >"$AAP_DEMO_OPERATION_STATE_FILE"
[ "$(aap_demo_operation_state_json)" = "null" ]

rm -f "$AAP_DEMO_OPERATION_STATE_FILE"
ln -s /dev/null "$AAP_DEMO_OPERATION_STATE_FILE"
[ "$(aap_demo_operation_state_json)" = "null" ]

echo "PASS: operation state reader emits only validated redacted metadata"
