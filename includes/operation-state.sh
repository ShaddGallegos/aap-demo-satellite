#!/usr/bin/env bash

# Read the small, redacted operation summary written by the local dashboard.
# This module deliberately has no write path: the CLI remains authoritative
# for lifecycle locks and this status field must never become a command or log
# transport.
if [ -n "${_AAP_DEMO_OPERATION_STATE_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_OPERATION_STATE_LOADED=1

AAP_DEMO_OPERATION_STATE_FILE="${AAP_DEMO_OPERATION_STATE_FILE:-${AAP_DEMO_DIR:-$HOME/.aap-demo}/operation-state.json}"

aap_demo_operation_state_json() {
  local state_file size
  state_file="$AAP_DEMO_OPERATION_STATE_FILE"

  if [ ! -f "$state_file" ] || [ -L "$state_file" ] || [ ! -r "$state_file" ]; then
    printf '%s\n' 'null'
    return 0
  fi
  size=$(wc -c <"$state_file" 2>/dev/null || printf '%s' 0)
  if ! [[ "$size" =~ ^[0-9]+$ ]] || [ "$size" -gt 16384 ]; then
    printf '%s\n' 'null'
    return 0
  fi

  # Construct a new object rather than returning the file.  This makes a
  # malformed or manually altered local record harmless and prevents future
  # fields such as output, command lines, or credentials from leaking through
  # the read-only status command.
  jq -ce '
    def timestamp: type == "string" and test("^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$");
    def state: . == "requested" or . == "preflight" or . == "awaiting_approval"
      or . == "queued" or . == "running" or . == "cancellation_requested"
      or . == "deferred" or . == "recovery_required" or . == "succeeded"
      or . == "failed" or . == "cancelled";
    def error_category: . == null or . == "command-failed" or . == "timeout"
      or . == "validation-failed" or . == "internal-error" or . == "cancelled";
    select(
      type == "object"
      and .schema_version == 1
      and (.id | type == "string" and test("^[a-f0-9]{16}$"))
      and (.scope | type == "string" and test("^[a-z0-9-]{1,64}$"))
      and (.action | type == "string" and test("^[a-z0-9-]{1,64}$"))
      and (.state | state)
      and (.attempt | type == "number" and floor == . and . >= 1 and . <= 100)
      and (.error_category | error_category)
      and (.next_action | type == "string" and test("^[A-Za-z0-9 -]{1,120}$"))
      and (.started_at | timestamp)
      and (.completed_at == null or (.completed_at | timestamp))
    )
    | {schema_version, id, scope, action, state, attempt, error_category, next_action, started_at, completed_at}
  ' "$state_file" 2>/dev/null || printf '%s\n' 'null'
}
