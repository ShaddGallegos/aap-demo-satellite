#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT

_err() { printf 'ERROR: %s\n' "$*" >&2; }
AVAILABLE_ADDONS='openshift-delivery openshift-security openshift-quay openshift-acm opa keycloak'
# shellcheck source=../includes/environment-blueprint.sh
source "$REPO_ROOT/includes/environment-blueprint.sh"

blueprint="$TEST_DIR/local-lightwell.json"
cmd_environment init local-lightwell "$blueprint"
test "$(stat -c '%a' "$blueprint")" = 600
if cmd_environment validate "$blueprint" >/dev/null 2>&1; then
  echo 'FAIL: incomplete environment blueprint was accepted' >&2
  exit 1
fi

jq '
  .ownership = {
    customer_id: "customer-123",
    operator: "operator@example.test",
    approval_contact: "owner@example.test",
    cost_center: "demo"
  }
' "$blueprint" >"$TEST_DIR/ready.json"

cmd_environment validate "$TEST_DIR/ready.json" >/dev/null
plan=$(cmd_environment plan "$TEST_DIR/ready.json")
grep -Fq 'ENVIRONMENT PLAN ONLY: no cluster, provider, credential, vendor, or ticket action was run.' <<<"$plan"
grep -Fq 'aap-demo create --lightwell --sno' <<<"$plan"
grep -Fq 'aap-demo enable openshift-delivery' <<<"$plan"
cmd_environment verify "$TEST_DIR/ready.json" | grep -Fq 'without contacting live infrastructure'

jq '.credential_refs.redhat_pull_secret = "plaintext-not-allowed"' "$TEST_DIR/ready.json" >"$TEST_DIR/unsafe.json"
if cmd_environment validate "$TEST_DIR/unsafe.json" >/dev/null 2>&1; then
  echo 'FAIL: plaintext secret-like field was accepted' >&2
  exit 1
fi

jq '.intent.optional_addons += ["not-a-public-addon"]' "$TEST_DIR/ready.json" >"$TEST_DIR/unknown-addon.json"
if cmd_environment validate "$TEST_DIR/unknown-addon.json" >/dev/null 2>&1; then
  echo 'FAIL: unavailable optional addon was accepted' >&2
  exit 1
fi

cli_home="$TEST_DIR/home"
mkdir -p "$cli_home"
cli_output=$(HOME="$cli_home" AAP_DEMO_DIR="$cli_home/.aap-demo" "$REPO_ROOT/aap-demo.sh" environment profiles)
grep -Fxq 'local-lightwell' <<<"$cli_output"
grep -Fxq 'governed-platform' <<<"$cli_output"
HOME="$cli_home" AAP_DEMO_DIR="$cli_home/.aap-demo" "$REPO_ROOT/aap-demo.sh" environment --help | grep -Fq 'Environment blueprints are local-only'

echo 'PASS: environment blueprints validate non-secret, local-only platform intent'
