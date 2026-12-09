#!/usr/bin/env bash
# Verify the host security posture check is read-only and never recommends
# disabling SELinux or firewalld.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT/includes/host-security.sh"

getenforce() { printf '%s\n' "${TEST_SELINUX_MODE:-Enforcing}"; }
firewall-cmd() {
  [ "${1:-}" = --state ] || return 2
  printf '%s\n' "${TEST_FIREWALL_STATE:-running}"
}

if ! output=$(TEST_SELINUX_MODE=Enforcing TEST_FIREWALL_STATE=running aap_demo_host_security_preflight); then
  echo "FAIL: enforcing SELinux and active firewalld should pass" >&2
  exit 1
fi
grep -Fq 'SELinux: Enforcing' <<<"$output"
grep -Fq 'firewalld: active' <<<"$output"

if TEST_SELINUX_MODE=Permissive TEST_FIREWALL_STATE=stopped aap_demo_host_security_preflight >/dev/null; then
  echo "FAIL: permissive SELinux and stopped firewalld should warn" >&2
  exit 1
fi
if grep -Eiq 'setenforce 0|disable firewalld|trusted zone|0\.0\.0\.0/0' "$ROOT/includes/host-security.sh"; then
  echo "FAIL: host-security check must not recommend weakening security controls" >&2
  exit 1
fi

echo "PASS: host security preflight preserves SELinux and firewalld controls"
