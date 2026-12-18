#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT
# shellcheck source=../includes/dependency-resolver.sh
source "$ROOT/includes/dependency-resolver.sh"

mapfile -t dashboard_tools < <(aap_demo_dependency_tools dashboard)
[ "${dashboard_tools[*]}" = "python3" ]
mapfile -t portal_tools < <(aap_demo_dependency_tools addon:portal)
[ "${portal_tools[*]}" = "kubectl jq" ]

[ "$(aap_demo_dependency_package jq dnf)" = jq ]
[ "$(aap_demo_dependency_package virsh apt-get)" = libvirt-clients ]
if aap_demo_dependency_package kubectl dnf >/dev/null 2>&1; then
  echo "FAIL: kubectl must retain a vendor-supported installation boundary" >&2
  exit 1
fi

command() {
  if [ "${1:-}" = -v ] && [ "${2:-}" = python3 ]; then
    return 1
  fi
  builtin command "$@"
}
if aap_demo_dependency_require dashboard >"$TEST_DIR/output" 2>&1; then
  echo "FAIL: a missing dashboard runtime must not be accepted" >&2
  exit 1
fi
grep -Fq 'aap-demo dependencies install dashboard' "$TEST_DIR/output"

if cmd_dependencies check no-such-target >/dev/null 2>&1; then
  echo "FAIL: unknown dependency target must be rejected" >&2
  exit 1
fi

echo "PASS: dependency profiles are explicit and unsupported clients stay manual"
