#!/usr/bin/env bash

# Resolve local executable prerequisites consistently.  This module never
# downloads an arbitrary binary: package installation is limited to named
# operating-system packages and is opt-in through an explicit command or
# AAP_DEMO_AUTO_INSTALL_DEPENDENCIES=true.
if [ -n "${_AAP_DEMO_DEPENDENCY_RESOLVER_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_DEPENDENCY_RESOLVER_LOADED=1

aap_demo_dependency_tools() {
  local target="${1:-}"
  case "$target" in
    dashboard) printf '%s\n' python3 ;;
    status | preflight) printf '%s\n' jq python3 ;;
    create | deploy | start | restart) printf '%s\n' jq python3 curl ;;
    addon:fleet) printf '%s\n' virsh qemu-img ssh ;;
    addon:gitea | addon:grafana) printf '%s\n' python3 virsh ;;
    addon:local-cache) printf '%s\n' podman ;;
    addon:apme-eap) printf '%s\n' kubectl jq python3 helm ansible-playbook ansible-galaxy ;;
    addon:fleet-reporting | addon:pqc-readiness | addon:rhel-leapp-upgrade | addon:windows-operations-lab | addon:windows-winpe-recovery) ;;
    addon:*) printf '%s\n' kubectl jq ;;
    *) return 2 ;;
  esac
}

aap_demo_dependency_package() {
  local tool="$1" manager="$2"
  case "$manager:$tool" in
    dnf:python3) printf '%s\n' python3 ;;
    dnf:jq) printf '%s\n' jq ;;
    dnf:curl) printf '%s\n' curl ;;
    dnf:podman) printf '%s\n' podman ;;
    dnf:virsh) printf '%s\n' libvirt-client ;;
    dnf:qemu-img) printf '%s\n' qemu-img ;;
    dnf:helm) printf '%s\n' helm ;;
    dnf:ansible-playbook | dnf:ansible-galaxy) printf '%s\n' ansible-core ;;
    apt-get:python3) printf '%s\n' python3 ;;
    apt-get:jq) printf '%s\n' jq ;;
    apt-get:curl) printf '%s\n' curl ;;
    apt-get:podman) printf '%s\n' podman ;;
    apt-get:virsh) printf '%s\n' libvirt-clients ;;
    apt-get:qemu-img) printf '%s\n' qemu-utils ;;
    apt-get:helm) printf '%s\n' helm ;;
    apt-get:ansible-playbook | apt-get:ansible-galaxy) printf '%s\n' ansible-core ;;
    brew:python3) printf '%s\n' python ;;
    brew:jq) printf '%s\n' jq ;;
    brew:curl) printf '%s\n' curl ;;
    brew:podman) printf '%s\n' podman ;;
    brew:helm) printf '%s\n' helm ;;
    brew:ansible-playbook | brew:ansible-galaxy) printf '%s\n' ansible ;;
    *) return 1 ;;
  esac
}

aap_demo_dependency_manager() {
  local manager
  for manager in dnf apt-get brew; do
    if command -v "$manager" >/dev/null 2>&1; then
      printf '%s\n' "$manager"
      return 0
    fi
  done
  return 1
}

aap_demo_dependency_missing_tools() {
  local target="$1" tool
  while IFS= read -r tool; do
    [ -n "$tool" ] || continue
    command -v "$tool" >/dev/null 2>&1 || printf '%s\n' "$tool"
  done < <(aap_demo_dependency_tools "$target")
}

aap_demo_dependency_install_tool() {
  local tool="$1" manager package
  manager=$(aap_demo_dependency_manager) || {
    echo "ERROR: No supported package manager is available for '$tool'." >&2
    return 1
  }
  package=$(aap_demo_dependency_package "$tool" "$manager") || {
    echo "ERROR: '$tool' is not installed automatically. Use its vendor-supported installation method." >&2
    return 1
  }
  case "$manager" in
    dnf) sudo dnf install -y -- "$package" ;;
    apt-get) sudo apt-get install -y -- "$package" ;;
    brew) brew install "$package" ;;
  esac
  command -v "$tool" >/dev/null 2>&1 || {
    echo "ERROR: Installed package '$package' but '$tool' is still not on PATH." >&2
    return 1
  }
}

aap_demo_dependency_install() {
  local target="$1" tool failed=0
  while IFS= read -r tool; do
    [ -n "$tool" ] || continue
    echo "Installing dependency for ${target}: ${tool}"
    aap_demo_dependency_install_tool "$tool" || failed=1
  done < <(aap_demo_dependency_missing_tools "$target")
  return "$failed"
}

aap_demo_dependency_require() {
  local target="$1" missing
  missing=$(aap_demo_dependency_missing_tools "$target") || return 1
  [ -z "$missing" ] && return 0
  if [ "${AAP_DEMO_AUTO_INSTALL_DEPENDENCIES:-false}" = true ]; then
    aap_demo_dependency_install "$target" || return 1
    return 0
  fi
  echo "ERROR: Missing local dependencies for ${target}: $(tr '\n' ' ' <<<"$missing")" >&2
  echo "  Review then run: aap-demo dependencies install ${target}" >&2
  echo "  Or set AAP_DEMO_AUTO_INSTALL_DEPENDENCIES=true for this explicitly requested operation." >&2
  return 1
}

cmd_dependencies() {
  local action="${1:-check}" target="${2:-}" tool missing=0
  case "$action" in
    check | install) ;;
    help | --help | -h)
      echo "Usage: aap-demo dependencies check|install <dashboard|status|preflight|create|deploy|start|addon:NAME>"
      echo "Install changes only local host packages. It never downloads CRC, oc, or external service clients."
      return 0
      ;;
    *)
      echo "ERROR: dependencies action must be check or install" >&2
      return 2
      ;;
  esac
  [ -n "$target" ] || {
    echo "ERROR: dependencies requires a target" >&2
    return 2
  }
  if ! aap_demo_dependency_tools "$target" >/dev/null; then
    echo "ERROR: Unknown dependency target: $target" >&2
    return 2
  fi
  if [ "$action" = install ]; then
    aap_demo_dependency_install "$target"
    return
  fi
  echo "Dependencies for ${target}:"
  while IFS= read -r tool; do
    [ -n "$tool" ] || continue
    if command -v "$tool" >/dev/null 2>&1; then
      echo "  available: $tool"
    else
      echo "  missing:   $tool"
      missing=1
    fi
  done < <(aap_demo_dependency_tools "$target")
  if [ "$missing" -ne 0 ]; then
    echo "Run: aap-demo dependencies install $target" >&2
    return 1
  fi
}
