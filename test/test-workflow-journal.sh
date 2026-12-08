#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT
AAP_DEMO_DIR="$TEST_DIR/state"
source "$ROOT/includes/workflow-journal.sh"
# shellcheck source=../includes/reports.sh
source "$ROOT/includes/reports.sh"

workflow_begin full-demo >"$TEST_DIR/output"
successful="$_WORKFLOW_JOURNAL"
workflow_set_plan prepare configure
workflow_phase prepare true >"$TEST_DIR/phase-output" 2>&1
grep -Fq 'prepare in progress' "$TEST_DIR/phase-output"
grep -Fq 'prepare completed in' "$TEST_DIR/phase-output"
workflow_phase configure printf '%s' 'private-argument' >/dev/null
workflow_warning improvement 'A reusable image cache would reduce future setup time'
summary=$(AAP_DEMO_COLOR=always workflow_finish)
jq -e '.schema_version == 2 and .process.pid > 0 and .planned_phases == ["prepare", "configure"] and .status == "succeeded" and (.phases | length == 2) and
  all(.phases[]; .status == "succeeded" and .finished != null)' "$successful" >/dev/null
! grep -q 'private-argument' "$successful"
grep -Fq '=== aap-demo deployment summary ===' <<<"$summary"
grep -Fq 'Total time:' <<<"$summary"
grep -Fq 'prepare: succeeded' <<<"$summary"
grep -Fq $'\033[33mWarnings and improvements:' <<<"$summary"
grep -Fq '[improvement] A reusable image cache' <<<"$summary"
file_mode=$(stat -c '%a' "$successful" 2>/dev/null || stat -f '%Lp' "$successful")
dir_mode=$(stat -c '%a' "$AAP_DEMO_DIR/workflow-journals" 2>/dev/null || stat -f '%Lp' "$AAP_DEMO_DIR/workflow-journals")
[ "$file_mode" = 600 ]
[ "$dir_mode" = 700 ]

workflow_begin satellite >"$TEST_DIR/output"
workflow_set_plan installer maintenance
workflow_remove_planned_phase maintenance
jq -e '.planned_phases == ["installer"]' "$_WORKFLOW_JOURNAL" >/dev/null

workflow_begin satellite >"$TEST_DIR/output"
failed="$_WORKFLOW_JOURNAL"
if AAP_DEMO_COLOR=always workflow_phase maintenance false 2>"$TEST_DIR/error"; then
  echo "FAIL: a failed phase returned success" >&2
  exit 1
fi
jq -e '.status == "failed" and .phases[-1].status == "failed"' "$failed" >/dev/null
grep -q 'Inspect its output and current state' "$TEST_DIR/error"
grep -Fq $'\033[31mfailed\033[0m' "$TEST_DIR/error"
fatal_notice=$(find "$AAP_DEMO_DIR/reports/outbox" -maxdepth 1 -name '*.eml' -type f | head -n1)
[ -n "$fatal_notice" ]
grep -Fq 'satellite component needs triage' "$fatal_notice"
grep -Fq 'aap-demo steward scan' "$fatal_notice"
workflow_record_recovery satellite maintenance
jq -e '.status == "failed" and .recoveries == [{phase:"maintenance",status:"succeeded",completed:.recoveries[0].completed}]' "$failed" >/dev/null

workflow_begin full-demo >"$TEST_DIR/output"
deferred="$_WORKFLOW_JOURNAL"
workflow_phase_defer_on_rc satellite-demo 75 satellite-demo-deferred \
  'Satellite Demo staging is temporarily unavailable.' bash -c 'exit 75'
workflow_finish >/dev/null
jq -e '.status == "succeeded" and .phases[-1].status == "deferred" and
  .warnings[-1].type == "satellite-demo-deferred" and
  .diagnostics[-1] == {phase:"satellite-demo",severity:"warning",category:"satellite-demo-deferred",time:.diagnostics[-1].time}' "$deferred" >/dev/null
workflow_record_recovery full-demo satellite-demo
jq -e '.recoveries == [{phase:"satellite-demo",status:"succeeded",completed:.recoveries[0].completed}]' "$deferred" >/dev/null

# Resume is allowed only when the requested phase is the terminal failure and
# all named predecessors have an explicit successful record in the same
# environment.
AAP_DEMO_WORKFLOW_ENVIRONMENT='resume-fixture' workflow_begin full-demo >"$TEST_DIR/output"
resume_candidate="$_WORKFLOW_JOURNAL"
workflow_phase deploy true
workflow_phase setup-pah true
if workflow_phase satellite false >"$TEST_DIR/resume-error" 2>&1; then
  echo 'FAIL: resume fixture did not preserve terminal failure' >&2
  exit 1
fi
resume_found=$(workflow_find_resumable_failure full-demo satellite resume-fixture deploy setup-pah)
[ "$resume_found" = "$resume_candidate" ]
resume_missing=$(workflow_find_resumable_failure full-demo satellite resume-fixture deploy product-demos)
if [ -n "$resume_missing" ]; then
  echo 'FAIL: resume accepted an unverified predecessor' >&2
  exit 1
fi

workflow_begin full-demo >"$TEST_DIR/output"
lightwell_deferred="$_WORKFLOW_JOURNAL"
workflow_phase_defer_on_rc lightwell 75 lightwell-deferred \
  'Lightwell provisioning is temporarily unavailable.' bash -c 'exit 75'
workflow_finish >/dev/null
jq -e '.status == "succeeded" and .phases[-1].status == "deferred" and
  .warnings[-1].type == "lightwell-deferred" and
  .diagnostics[-1] == {phase:"lightwell",severity:"warning",category:"lightwell-deferred",time:.diagnostics[-1].time}' "$lightwell_deferred" >/dev/null

(
  workflow_begin satellite >"$TEST_DIR/output"
  printf '%s' "$_WORKFLOW_JOURNAL" >"$TEST_DIR/interrupted-path"
  interrupt() { kill -TERM "$BASHPID"; }
  workflow_phase installer interrupt
) || true
interrupted=$(cat "$TEST_DIR/interrupted-path")
jq -e '.status == "running" and .phases[-1].status == "running"' "$interrupted" >/dev/null

workflow_begin satellite >"$TEST_DIR/output"
retry="$_WORKFLOW_JOURNAL"
workflow_phase installer true
workflow_finish
[ "$retry" != "$interrupted" ]
jq -e '.status == "running"' "$interrupted" >/dev/null

(
  workflow_begin full-demo >"$TEST_DIR/output"
  _workflow_write() { return 1; }
  if workflow_phase installer touch "$TEST_DIR/should-not-exist" 2>"$TEST_DIR/error"; then
    exit 1
  fi
  [ ! -e "$TEST_DIR/should-not-exist" ]
)
grep -q 'Cannot record workflow phase start' "$TEST_DIR/error"
echo "PASS: private journals preserve success, failure and interrupted attempts without arguments"
