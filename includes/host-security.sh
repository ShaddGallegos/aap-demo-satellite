#!/usr/bin/env bash
# Read-only host SELinux and firewalld posture check. Component installers own
# their narrow, idempotent rules; this check never weakens host policy.

aap_demo_host_security_preflight() {
  local selinux_mode firewall_state warning=false

  if command -v getenforce >/dev/null 2>&1; then
    selinux_mode=$(getenforce 2>/dev/null || true)
    case "$selinux_mode" in
      Enforcing) printf '  ✓ SELinux: Enforcing\n' ;;
      Permissive)
        printf '  ⚠ SELinux: Permissive; keep enforcement enabled and resolve AVC denials with scoped labels or policy.\n'
        warning=true
        ;;
      Disabled)
        printf '  ⚠ SELinux: Disabled; enable enforcing mode before exposing integrated services.\n'
        warning=true
        ;;
      *)
        printf '  ⚠ SELinux state could not be determined.\n'
        warning=true
        ;;
    esac
  else
    printf '  ⚠ SELinux tools are unavailable; cannot verify host MAC policy.\n'
    warning=true
  fi

  if command -v firewall-cmd >/dev/null 2>&1; then
    firewall_state=$(firewall-cmd --state 2>/dev/null || true)
    if [ "$firewall_state" = running ]; then
      printf '  ✓ firewalld: active; component rules remain least-privilege and source-scoped.\n'
    else
      printf '  ⚠ firewalld is not running; enable it before relying on component interoperability rules.\n'
      warning=true
    fi
  else
    printf '  ⚠ firewall-cmd is unavailable; cannot verify host network policy.\n'
    warning=true
  fi

  [ "$warning" = false ]
}
