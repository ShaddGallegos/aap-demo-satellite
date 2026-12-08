#!/usr/bin/env bash
# Characterize the isolated Windows prerequisite policy without a Windows host.

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
output="$(mktemp)"
trap 'rm -f "$output"' EXIT

source "${repo_root}/includes/host-prerequisites.sh"

_err() { printf 'ERROR: %s\n' "$*" >&2; }
uname() { printf 'MINGW64_NT\n'; }

command() {
  if [ "$1" = '-v' ]; then
    case "$2" in
      jq | python3 | python | py) return 1 ;;
    esac
  fi
  builtin command "$@"
}

if check_jq_windows >"$output" 2>&1; then
  echo 'FAIL: missing Windows jq must fail' >&2
  exit 1
fi
grep -Fq 'ERROR: jq not found' "$output"
grep -Fq 'winget install --id jqlang.jq' "$output"

if check_python_windows >"$output" 2>&1; then
  echo 'FAIL: missing Windows Python must fail' >&2
  exit 1
fi
grep -Fq 'ERROR: Python runtime not found' "$output"
grep -Fq 'winget install --id Python.Python.3.12' "$output"

if reject_windows_deferred_addon fleet >"$output" 2>&1; then
  echo 'FAIL: Windows Fleet addon must remain deferred' >&2
  exit 1
fi
grep -Fq "ERROR: Addon 'fleet' is disabled on Windows for now" "$output"

if ! reject_windows_deferred_addon product-demos >"$output" 2>&1; then
  echo 'FAIL: supported Windows addon must not be rejected' >&2
  exit 1
fi

echo 'Windows host prerequisite behavior checks passed'
