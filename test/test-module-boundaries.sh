#!/usr/bin/env bash
# Directly loaded shell modules must be inert when sourced by a strict caller.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT

mkdir -p "$TEST_ROOT/guard"
for guarded_command in crc oc kubectl virsh ssh scp sftp curl wget git aws az gcloud govc \
  systemctl firewall-cmd semanage setenforce; do
  cat >"$TEST_ROOT/guard/$guarded_command" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$(basename "$0")" >>"${AAP_DEMO_MODULE_GUARD_LOG:?}"
exit 99
EOF
  chmod 700 "$TEST_ROOT/guard/$guarded_command"
done

MODULES=(
  aap-demo-version aap-demo-paths config-load host-prerequisites dependency-resolver addon-state preset cmd-dashboard cmd-status workflow-journal operation-state
  integration-check addon-contract steward reports support-bundle cloud-profile help
  cmd-fleet operation-lock kubernetes-readiness resource-preflight ao-llm
  host-security
  credential-vault github-auth addon-restore kubeconfig-guard json-utils
  persistent-crio-store aap-readiness storage-capacity system-inventory
  system-info-document maintenance demo-start crc-storage state-service
  gpu-passthrough aap-version infra-api ingress-ca-trust galaxy-auth
)

for module in "${MODULES[@]}"; do
  sandbox="$TEST_ROOT/$module"
  mkdir -p "$sandbox/home"
  before=$(find "$sandbox" -mindepth 1 -printf '%P\n' | LC_ALL=C sort)
  if ! env -i \
    PATH="$TEST_ROOT/guard:$PATH" \
    HOME="$sandbox/home" \
    SCRIPT_DIR="$REPO_ROOT" \
    AAP_DEMO_DIR="$sandbox/state" \
    AAP_DEMO_CONFIG="$sandbox/config" \
    AAP_DEMO_MODULE_GUARD_LOG="$TEST_ROOT/guard.log" \
    INFRA_TYPE=crc \
    bash -c 'set -euo pipefail; source "$SCRIPT_DIR/includes/$1.sh"' source "$module"; then
    echo "FAIL: sourcing ${module}.sh failed or invoked a guarded command" >&2
    exit 1
  fi
  after=$(find "$sandbox" -mindepth 1 -printf '%P\n' | LC_ALL=C sort)
  if [ "$before" != "$after" ]; then
    echo "FAIL: sourcing ${module}.sh changed isolated state" >&2
    exit 1
  fi
done

if [ -s "$TEST_ROOT/guard.log" ]; then
  echo "FAIL: a sourceable module invoked a guarded command" >&2
  sed -n '1,20p' "$TEST_ROOT/guard.log" >&2
  exit 1
fi

echo "PASS: directly loaded modules source inertly under strict isolated state"
