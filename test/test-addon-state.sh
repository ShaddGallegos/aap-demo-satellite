#!/usr/bin/env bash
# Preserve the compatible ADDONS= state format while it lives in a shared module.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT

export AAP_DEMO_CONFIG="$TEST_ROOT/config"
printf '%s\n' 'UNRELATED_SETTING=keep-me' >"$AAP_DEMO_CONFIG"

# shellcheck source=../includes/addon-state.sh
source "$REPO_ROOT/includes/addon-state.sh"

[ "$(_addons_list)" = "" ]
_addons_add gittea
_addons_add gitea
_addons_add ao-eap
[ "$(_addons_list)" = "gitea ao" ]
grep -Fxq 'ADDONS=gitea,ao' "$AAP_DEMO_CONFIG"
grep -Fxq 'UNRELATED_SETTING=keep-me' "$AAP_DEMO_CONFIG"
[ ! -e "${AAP_DEMO_CONFIG}.bak" ]

_addons_remove gittea
[ "$(_addons_list)" = "ao" ]
grep -Fxq 'ADDONS=ao' "$AAP_DEMO_CONFIG"
[ ! -e "${AAP_DEMO_CONFIG}.bak" ]

printf '%s\n' 'ADDONS=ao-eap,gittea,ao' >"$AAP_DEMO_CONFIG"
[ "$(_addons_list)" = "ao gitea" ]

echo "PASS: addon selection state preserves aliases, order, unrelated config, and atomic cleanup"
