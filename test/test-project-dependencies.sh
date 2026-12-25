#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALLER="$REPO_ROOT/scripts/ensure-project-dependencies.sh"

bash -n "$INSTALLER"
bash "$INSTALLER" --help | grep -Fq -- '--runtime|--dev'
grep -Fq -- '--no-input --editable' "$INSTALLER"
grep -Fq 'modules=(aap_demo build pytest ruff' "$INSTALLER"
grep -Fq 'never invokes sudo or a host package manager' "$INSTALLER"
grep -Fq 'project-dependencies:' "$REPO_ROOT/lint.mk"
# shellcheck disable=SC2016 # The Make variable must be matched literally.
grep -Fq 'AAP_DEMO_PYTHON="$(PROJECT_PYTHON)"' "$REPO_ROOT/lint.mk"
# shellcheck disable=SC2016 # The shell parameter expansion must be matched literally.
grep -Fq 'PYTHON_RUNNER="${AAP_DEMO_PYTHON:-python3}"' "$REPO_ROOT/test/run-unit-tests.sh"

if rg -n '^[[:space:]]*(sudo|apt(-get)?|dnf|yum|brew)[[:space:]]' "$INSTALLER" >/dev/null; then
  echo 'FAIL: project dependency bootstrap must not mutate host packages' >&2
  exit 1
fi

echo 'PASS: declared project dependencies bootstrap in an idempotent local virtual environment'
