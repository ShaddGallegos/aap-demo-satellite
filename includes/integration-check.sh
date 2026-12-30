#!/usr/bin/env bash

if [ -n "${_AAP_DEMO_INTEGRATION_CHECK_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_INTEGRATION_CHECK_LOADED=1

_integration_result() {
  if [ "${OUTPUT_JSON:-false}" = true ]; then
    _integration_results=$(jq -c \
      --arg state "$1" --arg target "$2" --arg detail "$3" \
      '. + [{state: $state, target: $target, detail: $detail}]' \
      <<<"${_integration_results:-[]}") || return 1
  else
    printf '%-10s %-20s %s\n' "$1" "$2" "$3"
  fi
  [ "$1" != FAIL ] || _integration_failed=1
}

_integration_enabled() {
  case " $(_addons_list) " in *" $1 "*) return 0 ;; *) return 1 ;; esac
}

_integration_ao_get() {
  curl -fsS --max-time 20 -H "Authorization: Bearer ${_integration_token}" \
    "${_integration_ao_base}$1"
}

_integration_ao_login_token() {
  local api_base="$1" password payload
  password=$(wire_ao_admin_password) || return 1
  [ -n "$password" ] || return 1
  payload=$(jq -n --arg user admin --rawfile password /dev/fd/3 \
    '{username:$user,password:$password}' 3< <(printf '%s' "$password")) || return 1
  curl -fsS --connect-timeout 10 --max-time 20 -H 'Content-Type: application/json' \
    -d "$payload" "${api_base}/auth/login" | jq -er '.access_token'
}

_integration_aap_get() {
  curl -fsS --max-time 20 -u "admin:${_integration_aap_password}" \
    "https://${_integration_aap_route}/api/controller/v2/$1"
}

_integration_pah_get() {
  local path="$1" ca_file
  local -a ca_args=()
  ca_file="${AAP_DEMO_AAP_CA_FILE:-${AAP_DEMO_CONFIG_DIR:-${AAP_DEMO_DIR:-$HOME/.aap-demo}}/crc-ingress-ca.crt}"
  if [ -s "$ca_file" ]; then
    ca_args=(--cacert "$ca_file")
  fi
  curl --proto '=https' --tlsv1.2 -fsS --connect-timeout 10 --max-time 20 \
    "${ca_args[@]}" -H "${_integration_pah_authorization}" \
    "https://${_integration_aap_route}/api/galaxy/pulp/api/v3/$path"
}

_integration_item() {
  jq -ce --arg name "$1" --arg type "$2" '
    if (.resources | type) != "array" or (has("next") | not) or .next != null or
      (.total != null and (.total | type != "number")) or
      (.total != null and .total > (.resources | length)) then
      error("incomplete integration list")
    else [.resources[] | select(.name == $name and .integration_type == $type)] |
      if length == 1 then .[0] else error("integration missing or ambiguous") end
    end' <<<"$3"
}

cmd_check_integrations() {
  local _integration_failed=0 _integration_token="" _integration_ao_base="" _integration_results='[]'
  local _integration_aap_password="" _integration_aap_route="" _integration_pah_authorization=""
  local generated_at integrations item models id credential_id inventories sources jobs fleet_id
  local certified_remote certified_repository validated_remote validated_repository

  if [ ! -f "$AAP_DEMO_CONFIG" ]; then
    if [ "${OUTPUT_JSON:-false}" = true ]; then
      jq -n '{schema_version: 1, error: "Cannot determine enabled addons: configuration file not found."}'
    else
      echo "ERROR: Cannot determine enabled addons: configuration file not found." >&2
    fi
    return 1
  fi
  # shellcheck source=secure-curl.sh
  source "${SCRIPT_DIR}/includes/secure-curl.sh"
  # shellcheck source=addon-wire.sh
  source "${SCRIPT_DIR}/includes/addon-wire.sh"
  if [ "${OUTPUT_JSON:-false}" != true ]; then
    echo "Integration check (inspection only; no jobs or tools are executed)"
  fi

  if ! _integration_enabled ao; then
    _integration_result DISABLED AO "not listed as enabled"
    _integration_result NOT_TESTED AO-to-AAP "AO not enabled"
    _integration_result NOT_TESTED AO-to-MCP "AO not enabled"
    _integration_result NOT_TESTED AO-to-Ollama "AO not enabled"
  else
    if ! _integration_ao_base=$(wire_ao_api_base); then
      _integration_result FAIL AO "route discovery failed"
    elif ! _integration_token=$(_integration_ao_login_token "$_integration_ao_base") \
      || [ -z "$_integration_token" ]; then
      _integration_result FAIL AO "trusted HTTPS authentication failed"
    elif ! integrations=$(_integration_ao_get '/integrations?limit=100'); then
      _integration_result FAIL AO "authenticated integration-list read failed"
    elif ! jq -e '(.resources | type) == "array" and has("next") and .next == null and
      (.total == null or ((.total | type) == "number" and .total <= (.resources | length)))' <<<"$integrations" >/dev/null; then
      _integration_result FAIL AO "integration list is incomplete or malformed"
    else
      _integration_result PASS AO "authenticated integration list read"
    fi
    if [ "${_integration_failed:-0}" -ne 0 ]; then
      _integration_result NOT_TESTED AO-to-AAP "AO inspection failed"
      _integration_result NOT_TESTED AO-to-MCP "AO inspection failed"
      _integration_result NOT_TESTED AO-to-Ollama "AO inspection failed"
    else
      if item=$(_integration_item "$WIRE_AAP_INTEGRATION_NAME" ansible_automation_platform "$integrations" 2>/dev/null) \
        && jq -e '.enabled == true and .validation_status == "available"' <<<"$item" >/dev/null \
        && id=$(jq -er '.id | select(type == "string" and test("^[A-Za-z0-9._-]+$"))' <<<"$item") \
        && credential_id=$(jq -er '.management_credential_id | select(type == "string" and test("^[A-Za-z0-9._-]+$"))' <<<"$item") \
        && inventories=$(_integration_ao_get "/proxies/aap/inventories?integration_id=$id&credential_id=$credential_id") \
        && jq -e '(.results | type) == "array"' <<<"$inventories" >/dev/null; then
        _integration_result PASS AO-to-AAP "enabled and authenticated inventory proxy responds"
      else
        _integration_result FAIL AO-to-AAP "integration or authenticated inventory proxy failed"
      fi

      if ! _integration_enabled mcp-server; then
        _integration_result DISABLED AO-to-MCP "mcp-server not listed as enabled"
      elif item=$(_integration_item "$WIRE_MCP_INTEGRATION_NAME" mcp_server "$integrations" 2>/dev/null) \
        && jq -e '.enabled == true and .validation_status == "available" and
        (.enabled_tool_count | type == "number" and . > 0)' <<<"$item" >/dev/null; then
        _integration_result PASS AO-to-MCP "last validation available; enabled tools recorded"
      else
        _integration_result FAIL AO-to-MCP "integration unavailable or no enabled tools recorded"
      fi

      if ! _integration_enabled ollama; then
        _integration_result DISABLED AO-to-Ollama "ollama not listed as enabled"
      elif item=$(_integration_item "aap-demo Ollama" llm_provider "$integrations" 2>/dev/null) \
        && jq -e '.enabled == true and .validation_status == "available"' <<<"$item" >/dev/null \
        && id=$(jq -er '.id | select(type == "string" and test("^[A-Za-z0-9._-]+$"))' <<<"$item") \
        && models=$(_integration_ao_get "/integrations/$id/models?limit=100") \
        && jq -e '(.resources | type) == "array" and has("next") and .next == null and
        (.total == null or ((.total | type) == "number" and .total <= (.resources | length))) and
        any(.resources[]; .enabled == true and .is_default == true)' <<<"$models" >/dev/null; then
        _integration_result PASS AO-to-Ollama "last validation available; enabled default model recorded"
      else
        _integration_result FAIL AO-to-Ollama "integration unavailable or default model not enabled"
      fi
    fi
  fi

  if _integration_enabled product-demo-satellite || _integration_enabled fleet || _integration_enabled setup-pah; then
    _integration_aap_route=$(wire_aap_route_host)
    _integration_aap_password=$(wire_aap_admin_password)
  fi
  if ! _integration_enabled product-demo-satellite; then
    _integration_result DISABLED Satellite-sync "product-demo-satellite not listed as enabled"
  elif [ -z "$_integration_aap_route" ] || [ -z "$_integration_aap_password" ] \
    || ! sources=$(_integration_aap_get 'inventory_sources/?name=Satellite%20Inventory') \
    || ! jq -e '.count == 1 and (.results | length) == 1 and
      .results[0].status == "successful" and .results[0].last_job_run != null' <<<"$sources" >/dev/null; then
    _integration_result FAIL Satellite-sync "latest inventory source sync unavailable or unsuccessful"
  else
    _integration_result PASS Satellite-sync "last inventory sync succeeded at $(jq -r '.results[0].last_job_run' <<<"$sources")"
  fi
  if ! _integration_enabled fleet; then
    _integration_result DISABLED Fleet-ping "fleet not listed as enabled"
  elif [ -z "$_integration_aap_route" ] || [ -z "$_integration_aap_password" ] \
    || ! inventories=$(_integration_aap_get 'inventories/?name=Fleet') \
    || ! fleet_id=$(jq -er 'if .count == 1 and (.results | length) == 1 then
      .results[0].id | select(type == "number") else empty end' <<<"$inventories") \
    || ! jobs=$(_integration_aap_get "ad_hoc_commands/?inventory=$fleet_id&module_name=ping&order_by=-id&page_size=1") \
    || ! jq -e '(.results | type) == "array" and (.results | length) == 1 and
      .results[0].status == "successful" and .results[0].finished != null' <<<"$jobs" >/dev/null; then
    _integration_result FAIL Fleet-ping "latest Fleet ping unavailable or unsuccessful"
  else
    _integration_result PASS Fleet-ping "last ping succeeded at $(jq -r '.results[0].finished' <<<"$jobs")"
  fi
  if ! _integration_enabled setup-pah; then
    _integration_result DISABLED PAH-sync "setup-pah not listed as enabled"
    _integration_result DISABLED PAH-validated "setup-pah not listed as enabled"
  elif [ -z "$_integration_aap_route" ] || [ -z "$_integration_aap_password" ]; then
    _integration_result FAIL PAH-sync "AAP route or authentication is unavailable"
    _integration_result NOT_TESTED PAH-validated "AAP route or authentication is unavailable"
  else
    # Some base64 implementations wrap long output. An HTTP header must stay
    # on one line; secure-curl receives it through stdin rather than argv.
    _integration_pah_authorization="Authorization: Basic $(printf 'admin:%s' "${_integration_aap_password}" | base64 | tr -d '\n')"
    # The global task feed includes unrelated Pulp work.  In particular, an
    # optional Validated Content entitlement denial can be newer than a
    # successful Certified Content sync.  Inspect the named remotes and their
    # attached repositories instead of treating one global task as the health
    # of every configured content source.
    if ! certified_remote=$(_integration_pah_get 'remotes/ansible/collection/?name=rh-certified') \
      || ! certified_repository=$(_integration_pah_get 'repositories/ansible/ansible/?name=rh-certified') \
      || ! jq -e '
        (.results | type) == "array" and (.results | length) == 1 and
        .results[0].name == "rh-certified" and
        (.results[0].pulp_href | type) == "string" and
        (.results[0].pulp_href | startswith("/api/galaxy/pulp/api/v3/remotes/ansible/collection/"))
      ' <<<"$certified_remote" >/dev/null \
      || ! jq -e --arg remote "$(jq -r '.results[0].pulp_href' <<<"$certified_remote")" '
        (.results | type) == "array" and (.results | length) == 1 and
        .results[0].name == "rh-certified" and .results[0].remote == $remote and
        (.results[0].latest_version_href | type) == "string" and
        (.results[0].latest_version_href | test("/versions/[1-9][0-9]*/$"))
      ' <<<"$certified_repository" >/dev/null; then
      _integration_result FAIL PAH-sync "Certified Content remote or completed repository version is unavailable"
    else
      _integration_result PASS PAH-sync "Certified Content remote is linked and has a completed repository version"
    fi

    # Validated Content is an optional Red Hat entitlement.  Its absence or an
    # empty repository must not make a verified Certified Content integration
    # look broken.  It remains explicit, rather than being silently hidden.
    if ! validated_remote=$(_integration_pah_get 'remotes/ansible/collection/?name=rh-validated') \
      || ! validated_repository=$(_integration_pah_get 'repositories/ansible/ansible/?name=validated') \
      || ! jq -e '
        (.results | type) == "array" and (.results | length) == 1 and
        .results[0].name == "rh-validated" and
        (.results[0].pulp_href | type) == "string" and
        (.results[0].pulp_href | startswith("/api/galaxy/pulp/api/v3/remotes/ansible/collection/"))
      ' <<<"$validated_remote" >/dev/null \
      || ! jq -e --arg remote "$(jq -r '.results[0].pulp_href' <<<"$validated_remote")" '
        (.results | type) == "array" and (.results | length) == 1 and
        .results[0].name == "validated" and .results[0].remote == $remote and
        (.results[0].latest_version_href | type) == "string" and
        (.results[0].latest_version_href | test("/versions/[1-9][0-9]*/$"))
      ' <<<"$validated_repository" >/dev/null; then
      _integration_result NOT_TESTED PAH-validated "Validated Content is not synchronized; verify the optional Red Hat entitlement"
    else
      _integration_result PASS PAH-validated "Validated Content remote is linked and has a completed repository version"
    fi
    unset _integration_pah_authorization
  fi
  generated_at=$(date -u '+%Y-%m-%dT%H:%M:%SZ') || return 1
  if [ "${OUTPUT_JSON:-false}" = true ]; then
    jq -n \
      --arg generated_at "$generated_at" \
      --argjson results "$_integration_results" \
      '{
        schema_version: 1,
        generated_at: $generated_at,
        observation: {
          collector: "aap-demo check-integrations",
          mode: "read-only",
          jobs_executed: false,
          tools_executed: false,
          scope: "saved validation records and selected authenticated APIs"
        },
        results: $results,
        summary: {
          pass: ($results | map(select(.state == "PASS")) | length),
          fail: ($results | map(select(.state == "FAIL")) | length),
          disabled: ($results | map(select(.state == "DISABLED")) | length),
          not_tested: ($results | map(select(.state == "NOT_TESTED")) | length)
        },
        limitations: [
          "Current Fleet registration, Pulp synchronization, tool execution, LLM responses, and external demo integrations are not tested.",
          "Recorded validations and past jobs do not establish current end-to-end health."
        ]
      }'
  else
    echo "NOT TESTED: current Fleet registration, Pulp synchronization, tool execution, LLM responses, and external demo integrations."
    echo "Recorded validations and past jobs do not establish current end-to-end health."
  fi
  [ "$_integration_failed" -eq 0 ]
}
