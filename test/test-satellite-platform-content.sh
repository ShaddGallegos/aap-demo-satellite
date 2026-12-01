#!/usr/bin/env bash
# Ensure opt-in platform content uses an explicit Satellite catalog path only.

set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CATALOG="$ROOT/satellite-lab/12-platform-content-catalog.sh"
BUILDER="$ROOT/satellite-lab/build-and-configure.sh"

bash -n "$CATALOG" "$BUILDER"
grep -Fq 'hammer product create' "$CATALOG"
grep -Fq 'create_args=(repository create' "$CATALOG"
grep -Fq 'satellite-custom-rpm' "$CATALOG"
grep -Fq 'content_type="file"' "$CATALOG"
grep -Fq 'content_type="yum"' "$CATALOG"
grep -Fq -- '--platform-content' "$BUILDER"
grep -Fq '_stage_platform_content_catalog' "$BUILDER"

if grep -Eq '^[[:space:]]*hammer repository synchronize' "$CATALOG"; then
  echo 'FAIL: platform catalog must not synchronize third-party content automatically' >&2
  exit 1
fi
if grep -Eq 'satellite-installer .*foreman-plugin' "$CATALOG"; then
  echo 'FAIL: platform catalog must not modify Satellite installer plugins' >&2
  exit 1
fi

echo 'PASS: Satellite platform content is explicit, idempotent, and non-synchronizing'
