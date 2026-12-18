#!/usr/bin/env bash
# Synchronize a local RHIS source checkout to private local Gitea safely.
set -euo pipefail

SCRIPT_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
_err() { printf 'ERROR: %s\n' "$*" >&2; }
# shellcheck source=../includes/credential-vault.sh
source "$SCRIPT_DIR/includes/credential-vault.sh"
# shellcheck source=../includes/rhis-gitea.sh
source "$SCRIPT_DIR/includes/rhis-gitea.sh"

aap_demo_rhis_gitea_sync "$@"
