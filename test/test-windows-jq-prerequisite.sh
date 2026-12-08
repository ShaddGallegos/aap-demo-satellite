#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
script="$(cat "${repo_root}/aap-demo.sh")"
module="$(cat "${repo_root}/includes/host-prerequisites.sh")"

if ! grep -q 'source "${SCRIPT_DIR}/includes/host-prerequisites.sh"' <<<"$script"; then
  echo '✗ deploy script must load the host prerequisite module' >&2
  exit 1
fi
if ! grep -q '^check_jq_windows()' <<<"$module"; then
  echo '✗ host prerequisite module must define the Windows jq check' >&2
  exit 1
fi
if ! grep -q 'MINGW\* | MSYS\* | CYGWIN\*)' <<<"$module"; then
  echo '✗ jq prerequisite must be guarded for Windows shells' >&2
  exit 1
fi
if ! grep -q 'command -v jq' <<<"$module"; then
  echo '✗ Windows jq prerequisite must check PATH' >&2
  exit 1
fi
if ! grep -q 'winget install --id jqlang.jq' <<<"$module"; then
  echo '✗ Windows jq prerequisite must provide the winget install command' >&2
  exit 1
fi

echo 'Windows jq prerequisite checks passed'
