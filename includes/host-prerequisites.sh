#!/usr/bin/env bash
# Host prerequisite checks used by command dispatch. These checks are
# intentionally Windows-only so Unix hosts retain their existing behavior.

if [ -n "${_AAP_DEMO_HOST_PREREQUISITES_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_HOST_PREREQUISITES_LOADED=1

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
