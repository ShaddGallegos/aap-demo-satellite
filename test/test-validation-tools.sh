#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALLER="$REPO_ROOT/scripts/install-validation-tools.sh"

expected="${XDG_DATA_HOME:-$HOME/.local/share}/aap-demo/validation-tools/bin"
test "$(bash "$INSTALLER" --path)" = "$expected"
grep -Fq 'SHFMT_VERSION="v3.13.1"' "$INSTALLER"
grep -Fq 'KUBECONFORM_VERSION="v0.8.0"' "$INSTALLER"
grep -Fq 'SHA-256 mismatch' "$INSTALLER"
checksum_count=$(grep -Eo "'[a-f0-9]{64}'" "$INSTALLER" | wc -l | tr -d ' ')
test "$checksum_count" -eq 8
if grep -Eq 'releases/latest|^[[:space:]]*sudo[[:space:]]' "$INSTALLER"; then
  echo 'FAIL: validation-tool installer must be pinned and user-local' >&2
  exit 1
fi
grep -Fq 'validation-tools:' "$REPO_ROOT/lint.mk"
grep -Fq 'install-validation-tools.sh' "$REPO_ROOT/lint.mk"
grep -Fq 'VALIDATION_TOOLS_DIR=' "$REPO_ROOT/scripts/require-tool.sh"
grep -Fq 'install-validation-tools.sh' "$REPO_ROOT/scripts/require-tool.sh"
grep -Fq 'make validation-tools' "$REPO_ROOT/.pre-commit-config.yaml"

echo 'PASS: validation tools use pinned, verified user-local installation in Make and pre-commit'
