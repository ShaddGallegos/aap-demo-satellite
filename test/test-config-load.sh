#!/usr/bin/env bash
# Characterize non-secret config loading without invoking the CLI or a cluster.

set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT
config="$test_root/config"

cat >"$config" <<'EOF'
# Comment
SAFE_VALUE=from-config
ALREADY_SET=from-config
API_TOKEN=must-not-load
SERVICE_PASSWORD=must-not-load
PRIVATE_KEY_FILE=/tmp/allowed-key-file
NOT-A-KEY=ignored
EOF

(
  export AAP_DEMO_CONFIG="$config"
  export ALREADY_SET=from-environment
  unset SAFE_VALUE API_TOKEN SERVICE_PASSWORD PRIVATE_KEY_FILE
  source "${repo_root}/includes/config-load.sh"
  aap_demo_load_config
  [ "$SAFE_VALUE" = from-config ]
  [ "$ALREADY_SET" = from-environment ]
  [ "$PRIVATE_KEY_FILE" = /tmp/allowed-key-file ]
  [ -z "${API_TOKEN+x}" ]
  [ -z "${SERVICE_PASSWORD+x}" ]
  if env | grep -Fqx 'NOT-A-KEY=ignored'; then
    echo 'FAIL: invalid config keys must not be exported' >&2
    exit 1
  fi
)

echo 'Shared config loader preserves precedence and rejects inline secret values'
