#!/usr/bin/env bash
# Host prerequisite checks used by command dispatch. These checks are
# intentionally Windows-only so Unix hosts retain their existing behavior.

if [ -n "${_AAP_DEMO_HOST_PREREQUISITES_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_HOST_PREREQUISITES_LOADED=1

check_kubectl() {
  if command -v kubectl &>/dev/null && kubectl version --client &>/dev/null; then
    return 0
  fi

  # OpenShift Local / MicroShift hosts often have oc but not kubectl.
  if command -v oc &>/dev/null; then
    kubectl() {
      oc "$@"
    }
    export -f kubectl
    return 0
  fi

  if command -v crc &>/dev/null; then
    local _crc_oc_path
    _crc_oc_path=$(crc oc-env 2>/dev/null | grep 'PATH=' | sed 's/.*PATH="\([^:]*\):.*/\1/' | head -1)
    if [ -n "$_crc_oc_path" ] && [ -d "$_crc_oc_path" ] && [ -x "$_crc_oc_path/oc" ]; then
      export PATH="$_crc_oc_path:$PATH"
      kubectl() {
        oc "$@"
      }
      export -f kubectl
      return 0
    fi
  fi

  _err "kubectl not found"
  echo ""
  echo "Install kubectl or the OpenShift CLI (oc):"
  echo ""
  case "$(uname -s)" in
    Darwin)
      echo "  # macOS (Homebrew)"
      echo "  brew install kubectl"
      echo ""
      echo "  # macOS (manual)"
      case "$(uname -m)" in
        arm64 | aarch64)
          echo "  curl -LO https://dl.k8s.io/release/\$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/darwin/arm64/kubectl"
          ;;
        x86_64 | amd64)
          echo "  curl -LO https://dl.k8s.io/release/\$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/darwin/amd64/kubectl"
          ;;
        *)
          echo "  Unsupported macOS architecture: $(uname -m)"
          ;;
      esac
      echo "  chmod +x kubectl && sudo mv kubectl /usr/local/bin/"
      ;;
    MINGW* | MSYS* | CYGWIN*)
      echo "  winget install --id RedHat.OpenShift-Client -e --source winget"
      echo "  # oc works as kubectl for aap-demo commands"
      ;;
    *)
      echo "  # Linux"
      echo "  sudo dnf install kubectl"
      echo "  OR"
      echo "  curl -LO https://dl.k8s.io/release/\$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
      echo "  chmod +x kubectl && sudo mv kubectl /usr/local/bin/"
      ;;
  esac
  echo ""
  echo "Or download from: https://kubernetes.io/docs/tasks/tools/"
  return 1
}

# jq is required by the Bash deploy and addon wiring paths.
check_jq_windows() {
  case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*)
      if command -v jq &>/dev/null; then
        return 0
      fi
      _err "jq not found"
      echo ""
      echo "Install jq from PowerShell or Git Bash with:"
      echo "  winget install --id jqlang.jq -e --source winget"
      echo ""
      return 1
      ;;
  esac
  return 0
}

# Demo provisioning/imports use Python.
check_python_windows() {
  case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*)
      local _python
      for _python in python3 python py; do
        if command -v "$_python" &>/dev/null \
          && "$_python" -c 'import sys' &>/dev/null 2>&1; then
          return 0
        fi
      done
      _err "Python runtime not found"
      echo ""
      echo "Install Python from PowerShell or Git Bash with:"
      echo "  winget install --id Python.Python.3.12 -e --source winget"
      echo ""
      return 1
      ;;
  esac
  return 0
}

reject_windows_deferred_addon() {
  local _addon="${1:-}"
  case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*)
      case "$_addon" in
        fleet | local-cache)
          _err "Addon '$_addon' is disabled on Windows for now"
          return 1
          ;;
      esac
      ;;
  esac
  return 0
}
