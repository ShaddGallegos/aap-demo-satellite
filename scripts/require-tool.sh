#!/usr/bin/env bash
# Pre-commit helper: verify a tool exists, then exec it.
# Usage: require-tool.sh <tool> <install-hint> [tool-args...] [files...]
tool="$1" hint="$2"
shift 2

# Make the pinned, user-local validation binaries available to direct
# pre-commit invocations.  Make targets export this directory themselves, but
# a Git hook starts with a fresh environment.
VALIDATION_TOOLS_DIR="${AAP_DEMO_VALIDATION_TOOLS_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/aap-demo/validation-tools}"
VALIDATION_TOOLS_BIN="${VALIDATION_TOOLS_DIR}/bin"
if [ -x "${VALIDATION_TOOLS_BIN}/${tool}" ]; then
  export PATH="${VALIDATION_TOOLS_BIN}:${PATH}"
fi

# Auto-activate .venv-lint if the tool isn't on PATH
if ! command -v "$tool" >/dev/null 2>&1; then
  VENV_BIN="$(cd "$(dirname "$0")/.." && pwd)/.venv-lint/bin"
  if [ -x "${VENV_BIN}/${tool}" ]; then
    export PATH="${VENV_BIN}:${PATH}"
  elif [ "$tool" = "shfmt" ] || [ "$tool" = "kubeconform" ]; then
    if ! "$(cd "$(dirname "$0")" && pwd)/install-validation-tools.sh"; then
      echo "$tool could not be installed in ${VALIDATION_TOOLS_BIN} ($hint)" >&2
      exit 1
    fi
    export PATH="${VALIDATION_TOOLS_BIN}:${PATH}"
  else
    echo "$tool not found ($hint)" >&2
    exit 1
  fi
fi
exec "$tool" "$@"
