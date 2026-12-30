#!/usr/bin/env bash
# Create and reconcile the project virtual environment from pyproject.toml.
#
# This intentionally handles only dependencies declared by this checkout.  It
# never invokes sudo or a host package manager: platform clients such as CRC,
# kubectl, and Ansible collections retain their explicit preflight/install
# boundaries.

set -euo pipefail

usage() {
  cat <<'EOF'
Usage: scripts/ensure-project-dependencies.sh [--runtime|--dev]

Create the project virtual environment when absent and install the declared
runtime or development dependency set.  --dev is the default.  Set
AAP_DEMO_VENV_DIR to use an approved alternate virtual-environment directory,
or AAP_DEMO_PYTHON to choose the Python used to create it.
EOF
}

mode="dev"
case "${1:---dev}" in
  --runtime) mode="runtime" ;;
  --dev) ;;
  --help | -h)
    usage
    exit 0
    ;;
  *)
    usage >&2
    exit 2
    ;;
esac

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
venv_dir="${AAP_DEMO_VENV_DIR:-${repo_root}/.venv}"
bootstrap_python="${AAP_DEMO_PYTHON:-python3}"
venv_python="${venv_dir}/bin/python"
stamp_file="${venv_dir}/.aap-demo-${mode}-dependencies.sha256"

require_supported_python() {
  "$1" -c 'import sys; raise SystemExit(sys.version_info < (3, 9))' || {
    printf 'dependencies: Python 3.9 or newer is required\n' >&2
    exit 1
  }
}

project_fingerprint() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "${repo_root}/pyproject.toml" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "${repo_root}/pyproject.toml" | awk '{print $1}'
  else
    printf 'dependencies: sha256sum or shasum is required to verify dependency state\n' >&2
    return 1
  fi
}

modules_present() {
  local module
  for module in "$@"; do
    "$venv_python" -c "import importlib; importlib.import_module('${module}')" \
      >/dev/null 2>&1 || return 1
  done
}

if [ ! -x "$venv_python" ]; then
  command -v "$bootstrap_python" >/dev/null 2>&1 || {
    printf 'dependencies: Python executable not found: %s\n' "$bootstrap_python" >&2
    exit 127
  }
  require_supported_python "$bootstrap_python"
  install -d -m 700 "$(dirname "$venv_dir")"
  "$bootstrap_python" -m venv "$venv_dir"
  printf 'dependencies: created virtual environment at %s\n' "$venv_dir"
fi

require_supported_python "$venv_python"
fingerprint="$(project_fingerprint)"

case "$mode" in
  runtime)
    requirement="${repo_root}"
    modules=(aap_demo yaml jsonschema keyring argcomplete rich)
    ;;
  dev)
    requirement="${repo_root}[dev]"
    modules=(aap_demo build pytest ruff yaml jsonschema keyring argcomplete rich)
    ;;
esac

if [ -f "$stamp_file" ] && [ "$(<"$stamp_file")" = "$fingerprint" ] && modules_present "${modules[@]}"; then
  printf 'dependencies: %s environment is ready at %s\n' "$mode" "$venv_dir"
  exit 0
fi

printf 'dependencies: installing declared %s dependencies into %s\n' "$mode" "$venv_dir"
"$venv_python" -m pip install --disable-pip-version-check --no-input --editable "$requirement"
modules_present "${modules[@]}" || {
  printf 'dependencies: installation completed but required modules are unavailable\n' >&2
  exit 1
}
printf '%s\n' "$fingerprint" >"$stamp_file"
printf 'dependencies: %s environment is ready at %s\n' "$mode" "$venv_dir"
