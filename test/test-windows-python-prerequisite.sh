#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
script="$(cat "${repo_root}/aap-demo.sh")"
module="$(cat "${repo_root}/includes/host-prerequisites.sh")"

if ! grep -q 'source "${SCRIPT_DIR}/includes/host-prerequisites.sh"' <<<"$script"; then
  echo '✗ deploy script must load the host prerequisite module' >&2
  exit 1
fi
if ! grep -q '^check_python_windows()' <<<"$module"; then
  echo '✗ host prerequisite module must define the Windows Python check' >&2
  exit 1
fi
if ! grep -q 'MINGW\* | MSYS\* | CYGWIN\*)' <<<"$module"; then
  echo '✗ Python prerequisite must be guarded for Windows shells' >&2
  exit 1
fi
if ! grep -q "'import sys'" <<<"$module"; then
  echo '✗ Python prerequisite must validate an executable runtime' >&2
  exit 1
fi
if ! grep -q 'python3 python py' <<<"$module"; then
  echo '✗ Python prerequisite must recognize the Windows py launcher' >&2
  exit 1
fi
if ! grep -q 'winget install --id Python.Python.3.12' <<<"$module"; then
  echo '✗ Python prerequisite must provide the winget install command' >&2
  exit 1
fi

echo 'Windows Python prerequisite checks passed'
