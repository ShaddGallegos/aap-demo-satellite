#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT
AAP_DEMO_CONFIG="$TEST_DIR/config"
touch "$AAP_DEMO_CONFIG"
source "$SCRIPT_DIR/includes/integration-check.sh"
_AAP_DEMO_SECURE_CURL_LOADED=1
_AAP_DEMO_ADDON_WIRE_LOADED=1
if grep -Eq '(^|[[:space:]])(--insecure|-[[:alnum:]]*k)' "$SCRIPT_DIR/includes/integration-check.sh"; then
  echo 'FAIL: integration inspection must not disable TLS verification' >&2
  exit 1
fi
if ! sed -n '/^  check-integrations)/,/^    ;;/p' "$SCRIPT_DIR/aap-demo.sh" \
  | grep -Fxq '    setup_kubeconfig_read_only'; then
  echo 'FAIL: integration inspection must use read-only kubeconfig setup' >&2
  exit 1
fi
readonly_setup=$(sed -n '/^setup_kubeconfig_read_only()/,/^}$/p' "$SCRIPT_DIR/includes/kubeconfig-guard.sh")
touch "$TEST_DIR/existing-kubeconfig"
(
  check_kubectl() { :; }
  aap_demo_resolve_kubeconfig() { printf '%s' "$TEST_DIR/existing-kubeconfig"; }
  aap_demo_reject_remote_kubeconfig() { :; }
  cp() {
    echo 'FAIL: read-only setup tried to copy a kubeconfig' >&2
    return 1
  }
  COMMAND=check-integrations
  AAP_DEMO_DIR="$TEST_DIR/missing-state"
  KUBECTL_KUBECONFIG=""
  eval "$readonly_setup"
  setup_kubeconfig_read_only
  [ "$KUBECONFIG" = "$TEST_DIR/existing-kubeconfig" ]
  [ ! -e "$AAP_DEMO_DIR" ]
)
WIRE_AAP_INTEGRATION_NAME='aap-demo AAP'
WIRE_MCP_INTEGRATION_NAME='aap-demo MCP Server'
_addons_list() {
  if [ "$SCENARIO" = disabled ]; then echo ""; else echo 'ao mcp-server ollama fleet product-demo-satellite setup-pah'; fi
}
wire_ao_api_base() { echo https://example.invalid/api/v1; }
_integration_ao_login_token() { [ "$SCENARIO" != auth_failure ] && printf 'private-token'; }
wire_aap_route_host() { echo example.invalid; }
wire_aap_admin_password() { printf 'private-password'; }
_integration_ao_get() {
  case "$1" in
    '/integrations?limit=100')
      local next=null
      local credential='"aap-credential"'
      [ "$SCENARIO" != paginated ] || next='"next-page"'
      [ "$SCENARIO" != missing_credential ] || credential=null
      printf '{"next":%s,"total":null,"resources":[
        {"name":"aap-demo AAP","id":"aap-integration","management_credential_id":%s,"integration_type":"ansible_automation_platform","enabled":true,"validation_status":"available"},
        {"name":"aap-demo MCP Server","integration_type":"mcp_server","enabled":true,"validation_status":"available","enabled_tool_count":3},
        {"name":"aap-demo Ollama","integration_type":"llm_provider","enabled":true,"validation_status":"available","id":"123"}
      ]}\n' "$next" "$credential"
      ;;
    '/proxies/aap/inventories?integration_id=aap-integration&credential_id=aap-credential')
      [ "$SCENARIO" != proxy_failure ] || return 1
      echo '{"results":[]}'
      ;;
    '/integrations/123/models?limit=100')
      echo '{"next":null,"total":1,"resources":[{"enabled":true,"is_default":true}]}'
      ;;
    *) return 1 ;;
  esac
}
_integration_aap_get() {
  case "$1" in
    'inventory_sources/?name=Satellite%20Inventory')
      if [ "$SCENARIO" = sync_failure ]; then
        echo '{"count":1,"results":[{"status":"failed","last_job_run":"2026-01-01"}]}'
      else
        echo '{"count":1,"results":[{"status":"successful","last_job_run":"2026-01-01"}]}'
      fi
      ;;
    'inventories/?name=Fleet') echo '{"count":1,"results":[{"id":2}]}' ;;
    'ad_hoc_commands/?inventory=2&module_name=ping&order_by=-id&page_size=1')
      echo '{"results":[{"status":"successful","finished":"2026-01-01"}]}'
      ;;
    *) return 1 ;;
  esac
}
_integration_pah_get() {
  [ "$SCENARIO" != pah_failure ] || return 1
  case "$1" in
    'remotes/ansible/collection/?name=rh-certified')
      echo '{"results":[{"name":"rh-certified","pulp_href":"/api/galaxy/pulp/api/v3/remotes/ansible/collection/certified/"}]}'
      ;;
    'repositories/ansible/ansible/?name=rh-certified')
      echo '{"results":[{"name":"rh-certified","remote":"/api/galaxy/pulp/api/v3/remotes/ansible/collection/certified/","latest_version_href":"/api/galaxy/pulp/api/v3/repositories/ansible/ansible/certified/versions/1/"}]}'
      ;;
    'remotes/ansible/collection/?name=rh-validated')
      echo '{"results":[{"name":"rh-validated","pulp_href":"/api/galaxy/pulp/api/v3/remotes/ansible/collection/validated/"}]}'
      ;;
    'repositories/ansible/ansible/?name=validated')
      if [ "$SCENARIO" = validated_unavailable ]; then
        echo '{"results":[{"name":"validated","remote":"/api/galaxy/pulp/api/v3/remotes/ansible/collection/validated/","latest_version_href":"/api/galaxy/pulp/api/v3/repositories/ansible/ansible/validated/versions/0/"}]}'
      else
        echo '{"results":[{"name":"validated","remote":"/api/galaxy/pulp/api/v3/remotes/ansible/collection/validated/","latest_version_href":"/api/galaxy/pulp/api/v3/repositories/ansible/ansible/validated/versions/1/"}]}'
      fi
      ;;
    *) return 1 ;;
  esac
}
for SCENARIO in ready disabled auth_failure paginated proxy_failure missing_credential sync_failure pah_failure validated_unavailable; do
  rc=0
  cmd_check_integrations >"$TEST_DIR/output" 2>"$TEST_DIR/error" || rc=$?
  ! grep -qE 'private-token|private-password' "$TEST_DIR/output" "$TEST_DIR/error"
  case "$SCENARIO" in
    ready)
      if [ "$rc" -ne 0 ]; then
        echo 'FAIL: ready integration inspection returned nonzero' >&2
        cat "$TEST_DIR/output" "$TEST_DIR/error" >&2
        exit 1
      fi
      grep -Eq '^PASS +AO-to-AAP' "$TEST_DIR/output"
      grep -Eq '^PASS +AO-to-MCP' "$TEST_DIR/output"
      grep -Eq '^PASS +AO-to-Ollama' "$TEST_DIR/output"
      grep -Eq '^PASS +Satellite-sync' "$TEST_DIR/output"
      grep -Eq '^PASS +Fleet-ping' "$TEST_DIR/output"
      grep -Eq '^PASS +PAH-sync' "$TEST_DIR/output"
      ;;
    disabled)
      [ "$rc" -eq 0 ]
      grep -Eq '^DISABLED +AO' "$TEST_DIR/output"
      ;;
    auth_failure)
      [ "$rc" -ne 0 ]
      grep -Eq '^FAIL +AO +trusted HTTPS authentication failed$' "$TEST_DIR/output"
      ;;
    paginated)
      [ "$rc" -ne 0 ]
      grep -Eq '^FAIL +AO +integration list is incomplete or malformed$' "$TEST_DIR/output"
      ;;
    proxy_failure | missing_credential)
      [ "$rc" -ne 0 ]
      grep -Eq '^FAIL +AO-to-AAP' "$TEST_DIR/output"
      ;;
    sync_failure)
      [ "$rc" -ne 0 ]
      grep -Eq '^FAIL +Satellite-sync' "$TEST_DIR/output"
      ;;
    pah_failure)
      [ "$rc" -ne 0 ]
      grep -Eq '^FAIL +PAH-sync +Certified Content remote or completed repository version is unavailable$' "$TEST_DIR/output"
      ;;
    validated_unavailable)
      [ "$rc" -eq 0 ]
      grep -Eq '^PASS +PAH-sync' "$TEST_DIR/output"
      grep -Eq '^NOT_TESTED +PAH-validated +Validated Content is not synchronized' "$TEST_DIR/output"
      ;;
  esac
done

OUTPUT_JSON=true
SCENARIO=ready
if ! json_output=$(cmd_check_integrations); then
  echo 'FAIL: ready integration inspection should succeed in JSON mode' >&2
  exit 1
fi
if ! jq -e '
  .schema_version == 1 and
  (.generated_at | type == "string") and
  .observation.collector == "aap-demo check-integrations" and
  .observation.mode == "read-only" and
  .observation.jobs_executed == false and
  .observation.tools_executed == false and
  (.results | type == "array") and
  (.summary.pass == 8) and
  (.summary.fail == 0) and
  (.limitations | length == 2)
' <<<"$json_output" >/dev/null; then
  echo 'FAIL: integration JSON report is incomplete or not safely structured' >&2
  echo "$json_output" >&2
  exit 1
fi
if grep -qE 'private-token|private-password' <<<"$json_output"; then
  echo 'FAIL: integration JSON report exposed a credential-shaped fixture' >&2
  exit 1
fi

SCENARIO=auth_failure
json_rc=0
json_output=$(cmd_check_integrations) || json_rc=$?
if [ "$json_rc" -eq 0 ] || ! jq -e '.summary.fail == 1 and (.results | any(.state == "FAIL" and .target == "AO"))' <<<"$json_output" >/dev/null; then
  echo 'FAIL: integration JSON report must retain failed evidence and a nonzero exit' >&2
  echo "$json_output" >&2
  exit 1
fi
if grep -qE 'private-token|private-password' <<<"$json_output"; then
  echo 'FAIL: failed integration JSON report exposed a credential-shaped fixture' >&2
  exit 1
fi

# A long password can cause base64 implementations to wrap at 76 columns.
# The secure curl wrapper must receive a one-line authorization header via its
# stdin config, never through the curl process arguments.
MOCK_CURL_DIR="$TEST_DIR/mock-curl"
mkdir -p "$MOCK_CURL_DIR"
# shellcheck disable=SC2016 # These lines are the body of the mock executable.
printf '%s\n' \
  '#!/usr/bin/env bash' \
  'set -euo pipefail' \
  '[ "$1" = "--config" ] && [ "$2" = "-" ]' \
  'cat >"$AAP_DEMO_TEST_CURL_CONFIG"' \
  'printf "%s\\n" "$@" >"$AAP_DEMO_TEST_CURL_ARGS"' \
  'printf "{}\\n"' >"$MOCK_CURL_DIR/curl"
chmod 700 "$MOCK_CURL_DIR/curl"
long_password=$(printf 'x%.0s' {1..128})
export AAP_DEMO_TEST_CURL_CONFIG="$TEST_DIR/curl-config"
export AAP_DEMO_TEST_CURL_ARGS="$TEST_DIR/curl-args"
(
  unset _AAP_DEMO_INTEGRATION_CHECK_LOADED
  source "$SCRIPT_DIR/includes/integration-check.sh"
  unset _AAP_DEMO_SECURE_CURL_LOADED
  source "$SCRIPT_DIR/includes/secure-curl.sh"
  PATH="$MOCK_CURL_DIR:$PATH"
  _integration_aap_route=example.invalid
  _integration_pah_authorization="Authorization: Basic $(printf 'admin:%s' "$long_password" | base64 | tr -d '\n')"
  _integration_pah_get 'tasks/?limit=1' >/dev/null
)
if [ "$(wc -l <"$AAP_DEMO_TEST_CURL_CONFIG")" -ne 1 ] \
  || ! grep -Fq 'header = "Authorization: Basic ' "$AAP_DEMO_TEST_CURL_CONFIG" \
  || grep -Fq 'Authorization: Basic' "$AAP_DEMO_TEST_CURL_ARGS"; then
  echo 'FAIL: PAH authorization was wrapped or exposed through curl arguments' >&2
  exit 1
fi

OUTPUT_JSON=false
echo "PASS: integration inspection reports enabled, disabled, failed, and incomplete evidence"
