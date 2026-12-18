#!/usr/bin/env bash

if [ -n "${_AAP_DEMO_WORKFLOW_JOURNAL_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_WORKFLOW_JOURNAL_LOADED=1

_workflow_write() {
  local tmp
  tmp=$(
    umask 077
    mktemp "${_WORKFLOW_JOURNAL}.tmp.XXXXXX"
  ) || return 1
  if ! jq "$@" "$_WORKFLOW_JOURNAL" >"$tmp"; then
    rm -f "$tmp"
    return 1
  fi
  if ! mv -f "$tmp" "$_WORKFLOW_JOURNAL"; then
    rm -f "$tmp"
    return 1
  fi
}

workflow_begin() {
  local name="$1" dir environment
  case "$name" in full-demo | satellite | satellite-manifest | satellite-cloud-connector) ;; *) return 1 ;; esac
  dir="${AAP_DEMO_DIR:-$HOME/.aap-demo}/workflow-journals"
  if ! (
    umask 077
    mkdir -p "$dir" && chmod 700 "$dir"
  ); then
    echo "ERROR: Cannot create private workflow journal directory." >&2
    return 1
  fi
  _WORKFLOW_JOURNAL=$(
    umask 077
    mktemp "$dir/$name.XXXXXX"
  ) || {
    echo "ERROR: Cannot create workflow journal." >&2
    return 1
  }
  environment="${AAP_DEMO_WORKFLOW_ENVIRONMENT:-local}"
  if ! jq -n --arg name "$name" --arg time "$(date -u +%FT%TZ)" \
    --arg environment "$environment" --arg pid "$$" \
    '{schema_version:2, workflow:$name, environment:$environment, started:$time,
      process:{pid:($pid | tonumber), started:$time}, status:"running", phases:[], warnings:[], diagnostics:[]}' >"$_WORKFLOW_JOURNAL"; then
    echo "ERROR: Cannot initialize workflow journal: $_WORKFLOW_JOURNAL" >&2
    return 1
  fi
  echo "Progress journal: $_WORKFLOW_JOURNAL"
}

# A workflow declares its safe, non-secret phase names before it starts work.
# This provides an honest progress denominator without recording arguments,
# commands, output, or credentials.  Dynamic branches may remove a phase that
# becomes unnecessary before it starts.
workflow_set_plan() {
  local phase planned
  [ "$#" -gt 0 ] || return 2
  for phase in "$@"; do
    [[ "$phase" =~ ^[a-z0-9-]{1,64}$ ]] || return 2
  done
  planned=$(printf '%s\n' "$@" | jq -R . | jq -sc .) || return 1
  _workflow_write --argjson planned "$planned" '.planned_phases = $planned'
}

workflow_remove_planned_phase() {
  local phase="${1:-}"
  [[ "$phase" =~ ^[a-z0-9-]{1,64}$ ]] || return 2
  _workflow_write --arg phase "$phase" '.planned_phases = [(.planned_phases // [])[] | select(. != $phase)]'
}

# Return the newest matching failed workflow only when a requested phase is
# its terminal failure and every named predecessor has recorded success. This
# is evidence for a narrow, idempotent resume; it never treats an interrupted
# or partially recorded phase as complete.
workflow_find_resumable_failure() {
  local workflow="$1" phase="$2" environment="$3" candidate root required
  shift 3
  [[ "$workflow" =~ ^[a-z0-9-]{1,64}$ ]] || return 2
  [[ "$phase" =~ ^[a-z0-9-]{1,64}$ ]] || return 2
  [ -n "$environment" ] || return 2
  required=$(printf '%s\n' "$@" | jq -R . | jq -sc .) || return 1
  root="${AAP_DEMO_DIR:-$HOME/.aap-demo}/workflow-journals"
  [ -d "$root" ] && [ ! -L "$root" ] || return 0
  while IFS= read -r candidate; do
    [ -f "$candidate" ] && [ ! -L "$candidate" ] || continue
    if jq -e --arg workflow "$workflow" --arg phase "$phase" \
      --arg environment "$environment" --argjson required "$required" '
        def succeeded($expected): any(.phases[]?; .name == $expected and .status == "succeeded");
        .workflow == $workflow
        and .environment == $environment
        and .status == "failed"
        and ([.phases[]? | select(.name == $phase and .status == "failed")] | length == 1)
        and ((.phases | map(.name) | index($phase)) as $index | $index != null and $index == ((.phases | length) - 1))
        and ([$required[] as $required_phase | select(succeeded($required_phase))] | length == ($required | length))
      ' "$candidate" >/dev/null 2>&1; then
      printf '%s\n' "$candidate"
      return 0
    fi
  done < <(find "$root" -maxdepth 1 -type f -name "${workflow}.??????" \
    -printf '%T@ %p\n' 2>/dev/null | sort -rn | cut -d' ' -f2-)
}

_workflow_color_enabled() {
  case "${AAP_DEMO_COLOR:-auto}" in
    always) return 0 ;;
    never) return 1 ;;
    auto | '') [ -t 1 ] || [ -t 2 ] ;;
    *) return 1 ;;
  esac
}

_workflow_notify_fatal_phase() {
  # The workflow records categories and status only. Raw command output may
  # contain cluster, subscription, or credential-adjacent data and must remain
  # in the local terminal/session rather than in a notification.
  local phase="$1" rc="$2" workflow body
  [ "${AAP_DEMO_WORKFLOW_PARENT:-}" = full-demo ] && return 0
  [ "${_AAP_DEMO_WORKFLOW_FATAL_NOTIFIED:-false}" != true ] || return 0
  declare -F _reports_capture_notification >/dev/null 2>&1 || return 0
  workflow=$(jq -r '.workflow // "aap-demo"' "${_WORKFLOW_JOURNAL:-/dev/null}" 2>/dev/null || printf '%s' 'aap-demo')
  body="The ${workflow} workflow stopped at component '${phase}' (exit status ${rc}). This is a fatal boundary: later phases were not started, and no security, trust, credential, or integrity check was bypassed.

Recommended next command (read-only):
aap-demo steward scan

Review the current workflow journal and local terminal evidence before retrying. No LLM, MCP tool, vendor API, or automatic remediation was used."
  _reports_capture_notification "${workflow} component needs triage" "$body" >/dev/null || return 1
  _AAP_DEMO_WORKFLOW_FATAL_NOTIFIED=true
}

workflow_warning() {
  local type="${1:-warning}" message
  shift || true
  message="$*"
  case "$type" in warning | improvement | capacity-deferred | grafana-deferred | satellite-demo-deferred | satellite-maintenance-deferred | lightwell-deferred | boot-recovery-deferred) ;; *) return 2 ;; esac
  [ -n "$message" ] || return 2
  _workflow_write --arg type "$type" --arg message "$message" \
    --arg time "$(date -u +%FT%TZ)" \
    '.warnings += [{type:$type, message:$message, time:$time}]' || return 1
  printf '%s: %s\n' "${type^}" "$message" >&2
}

# Diagnostics deliberately record a bounded category and phase, never command
# arguments or command output.  The dashboard maps these categories to safe,
# actionable guidance without exposing credentials from the local terminal.
workflow_phase_diagnostic() {
  local name="$1" severity="$2" category="$3"
  [[ "$name" =~ ^[a-z0-9-]{1,64}$ ]] || return 2
  case "$severity" in warning | error | failure) ;; *) return 2 ;; esac
  case "$category" in phase-failed | capacity-deferred | grafana-deferred | satellite-demo-deferred | satellite-maintenance-deferred | lightwell-deferred | boot-recovery-deferred) ;; *) return 2 ;; esac
  _workflow_write --arg name "$name" --arg severity "$severity" --arg category "$category" \
    --arg time "$(date -u +%FT%TZ)" \
    '.diagnostics += [{phase:$name, severity:$severity, category:$category, time:$time}]'
}

workflow_phase_deferred() {
  local name="$1" message="$2"
  [[ "$name" =~ ^[a-z0-9-]{1,64}$ ]] || return 2
  [ -n "$message" ] || return 2
  _workflow_write --arg name "$name" --arg time "$(date -u +%FT%TZ)" \
    '.phases += [{name:$name, started:$time, status:"deferred", finished:$time}]' || return 1
  workflow_warning capacity-deferred "$message" || return 1
  workflow_phase_diagnostic "$name" warning capacity-deferred || return 1
  printf '  ↷ %s deferred: %s\n' "$name" "$message" >&2
}

workflow_report() {
  local journal="${1:-${_WORKFLOW_JOURNAL:-}}" red='' yellow='' reset=''
  [ -n "$journal" ] && [ -r "$journal" ] || return 1
  if _workflow_color_enabled; then
    red=$'\033[31m'
    yellow=$'\033[33m'
    reset=$'\033[0m'
  fi
  jq -r --arg red "$red" --arg yellow "$yellow" --arg reset "$reset" '
    def duration:
      floor as $seconds |
      "\(($seconds / 3600 | floor))h \((($seconds % 3600) / 60 | floor))m \($seconds % 60)s";
    def elapsed($start; $finish):
      (($finish | fromdateiso8601) - ($start | fromdateiso8601)) | duration;
    def status_label($status):
      if $status == "failed" then "\($red)\($status)\($reset)"
      elif $status == "warning" then "\($yellow)\($status)\($reset)"
      else $status end;
    "",
    "=== aap-demo deployment summary ===",
    "Workflow: \(.workflow)  |  Environment: \(.environment // "local")",
    "Result: \(status_label(.status))  |  Total time: \(elapsed(.started; .finished))",
    "Started: \(.started)  |  Finished: \(.finished)",
    "Phases:",
    (.phases[] | "  \(.name): \(status_label(.status)) — \(elapsed(.started; .finished))"),
    if (.warnings // [] | length) > 0 then
      "\($yellow)Warnings and improvements:\($reset)",
      (.warnings[] | "\($yellow)  [\(.type)] \(.message)\($reset)")
    else empty end,
    "Journal: \($journal)"
  ' --arg journal "$journal" "$journal"
}

_workflow_phase_elapsed() {
  local elapsed="$1"
  printf '%02dm%02ds' "$((elapsed / 60))" "$((elapsed % 60))"
}

_workflow_progress_interactive() {
  [ "${AAP_DEMO_PROGRESS:-auto}" != off ] && [ -t 1 ]
}

_workflow_spinner_start() {
  local name="$1" started="$2"
  _workflow_progress_interactive || return 0
  (
    local frames='|/-\' frame=0 elapsed
    trap 'exit 0' INT TERM EXIT
    while :; do
      elapsed=$((SECONDS - started))
      printf '\r  [%s] %s in progress (%s)' "${frames:frame++%${#frames}:1}" \
        "$name" "$(_workflow_phase_elapsed "$elapsed")" >&2
      sleep 0.2
    done
  ) &
  _WORKFLOW_SPINNER_PID=$!
}

_workflow_spinner_stop() {
  local name="$1" started="$2" status="$3" elapsed
  elapsed=$((SECONDS - started))
  if [ -n "${_WORKFLOW_SPINNER_PID:-}" ]; then
    kill "$_WORKFLOW_SPINNER_PID" 2>/dev/null || true
    wait "$_WORKFLOW_SPINNER_PID" 2>/dev/null || true
    _WORKFLOW_SPINNER_PID=""
    printf '\r\033[K' >&2
  fi
  if [ "$status" = succeeded ]; then
    printf '  ✓ %s completed in %s\n' "$name" "$(_workflow_phase_elapsed "$elapsed")" >&2
  elif [ "$status" = deferred ]; then
    printf '  ↷ %s deferred after %s\n' "$name" "$(_workflow_phase_elapsed "$elapsed")" >&2
  else
    printf '  ✗ %s failed after %s\n' "$name" "$(_workflow_phase_elapsed "$elapsed")" >&2
  fi
}

workflow_phase() {
  local name="$1" rc=0 started status
  shift
  if ! _workflow_write --arg name "$name" --arg time "$(date -u +%FT%TZ)" \
    '.phases += [{name:$name, started:$time, status:"running"}]'; then
    echo "ERROR: Cannot record workflow phase start." >&2
    return 1
  fi
  started=$SECONDS
  # Progress is stderr because selected phases return a small machine value
  # through stdout (for example the Satellite installation state).
  printf '  ▸ %s in progress\n' "$name" >&2
  _workflow_spinner_start "$name" "$started"
  "$@" || rc=$?
  status="$([ "$rc" -eq 0 ] && echo succeeded || echo failed)"
  _workflow_spinner_stop "$name" "$started" "$status"
  if ! _workflow_write --arg status "$status" \
    --arg time "$(date -u +%FT%TZ)" \
    '.phases[-1].status=$status | .phases[-1].finished=$time |
     if $status == "failed" then .status="failed" | .finished=$time else . end'; then
    echo "ERROR: Cannot record workflow phase result; inspect the environment before retrying." >&2
    return 1
  fi
  if [ "$rc" -ne 0 ]; then
    workflow_phase_diagnostic "$name" failure phase-failed || true
    _workflow_notify_fatal_phase "$name" "$rc" \
      || echo "WARNING: Could not route the fatal ${name} notice to the Local Capture Mailbox" >&2
    echo "ERROR: Phase $name failed. Inspect its output and current state before retrying." >&2
    workflow_report >&2 || true
  fi
  return "$rc"
}

# Run a phase whose documented temporary exit status means the optional work
# was deferred, not that the parent workflow failed. Required failures keep
# the ordinary workflow_phase behavior above.
workflow_phase_defer_on_rc() {
  local name="$1" deferred_rc="$2" warning_type="$3" message="$4" rc=0 started status
  shift 4
  [[ "$name" =~ ^[a-z0-9-]{1,64}$ ]] || return 2
  [[ "$deferred_rc" =~ ^[1-9][0-9]*$ ]] || return 2
  [ -n "$message" ] || return 2
  if ! _workflow_write --arg name "$name" --arg time "$(date -u +%FT%TZ)" \
    '.phases += [{name:$name, started:$time, status:"running"}]'; then
    echo "ERROR: Cannot record workflow phase start." >&2
    return 1
  fi
  started=$SECONDS
  printf '  ▸ %s in progress\n' "$name" >&2
  _workflow_spinner_start "$name" "$started"
  "$@" || rc=$?
  if [ "$rc" -eq 0 ]; then
    status=succeeded
  elif [ "$rc" -eq "$deferred_rc" ]; then
    status=deferred
  else
    status=failed
  fi
  _workflow_spinner_stop "$name" "$started" "$status"
  if ! _workflow_write --arg status "$status" --arg time "$(date -u +%FT%TZ)" \
    '.phases[-1].status=$status | .phases[-1].finished=$time |
     if $status == "failed" then .status="failed" | .finished=$time else . end'; then
    echo "ERROR: Cannot record workflow phase result; inspect the environment before retrying." >&2
    return 1
  fi
  if [ "$status" = deferred ]; then
    workflow_warning "$warning_type" "$message" || return 1
    workflow_phase_diagnostic "$name" warning "$warning_type" || return 1
    printf '  ↷ %s deferred: %s\n' "$name" "$message" >&2
    return 0
  fi
  if [ "$rc" -ne 0 ]; then
    workflow_phase_diagnostic "$name" failure phase-failed || true
    echo "ERROR: Phase $name failed. Inspect its output and current state before retrying." >&2
    workflow_report >&2 || true
    return "$rc"
  fi
}

workflow_finish() {
  if ! _workflow_write --arg time "$(date -u +%FT%TZ)" \
    '.status="succeeded" | .finished=$time'; then
    echo "ERROR: Cannot record workflow completion." >&2
    return 1
  fi
  workflow_report
}

# A targeted retry must not rewrite a failed workflow as if its original
# execution had succeeded. Record the verified recovery separately instead.
# The dashboard can then distinguish an active failure from a retained,
# historically accurate failure whose failed phase was subsequently repaired.
workflow_record_recovery() {
  local workflow="${1:-}" phase="${2:-}" root candidate journal="" tmp
  [[ "$workflow" =~ ^[a-z0-9-]{1,64}$ ]] || return 2
  [[ "$phase" =~ ^[a-z0-9-]{1,64}$ ]] || return 2
  root="${AAP_DEMO_DIR:-$HOME/.aap-demo}/workflow-journals"
  [ -d "$root" ] && [ ! -L "$root" ] || return 0

  # Recover the newest matching failed or deferred workflow phase only. Journal
  # paths are never executed and are validated again by jq before their
  # contents are changed. A deferred full-demo journal itself finishes
  # successfully, so limiting this to failed journals leaves a completed
  # targeted retry permanently displayed as deferred in the dashboard.
  while IFS= read -r candidate; do
    [ -f "$candidate" ] && [ ! -L "$candidate" ] || continue
    if jq -e --arg workflow "$workflow" --arg phase "$phase" '
      .workflow == $workflow
      and any(.phases[]?; .name == $phase and (.status == "failed" or .status == "deferred"))
    ' "$candidate" >/dev/null 2>&1; then
      journal="$candidate"
      break
    fi
  done < <(find "$root" -maxdepth 1 -type f -name "${workflow}.??????" \
    -printf '%T@ %p\n' 2>/dev/null | sort -rn | cut -d' ' -f2-)
  [ -n "$journal" ] || return 0

  tmp=$(
    umask 077
    mktemp "${journal}.tmp.XXXXXX"
  ) || return 1
  if ! jq --arg phase "$phase" --arg time "$(date -u +%FT%TZ)" '
    .recoveries = (((.recoveries // []) | map(select(.phase != $phase))) +
      [{phase:$phase, status:"succeeded", completed:$time}])
  ' "$journal" >"$tmp"; then
    rm -f "$tmp"
    return 1
  fi
  if ! mv -f "$tmp" "$journal"; then
    rm -f "$tmp"
    return 1
  fi
}
