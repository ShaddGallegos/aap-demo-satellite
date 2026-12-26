#!/usr/bin/env bash
set -euo pipefail
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
export AAP_DEMO_GITEA_DIR="$test_dir/gitea"
mkdir -p "$AAP_DEMO_GITEA_DIR"
printf '%s\n' '{' '  "url": "https://192.168.122.95:3000"' '}' >"$AAP_DEMO_GITEA_DIR/state.json"
source "$repo_root/includes/credential-vault.sh"
source "$repo_root/includes/rhis-gitea.sh"
_err() { printf '%s\n' "$*" >&2; }
aap_demo_vault_get() { printf 'vault-only-fixture'; }
seen_file="$test_dir/seen"
check_netrc() {
  local netrc="$1" base_url="$2"
  printf '%s %s\n' "$(stat -c '%a' "$netrc")" "$netrc" >"$seen_file"
  [ "$base_url" = 'https://192.168.122.95:3000' ]
  grep -Fq 'machine 192.168.122.95 login aap-demo password vault-only-fixture' "$netrc"
}
aap_demo_rhis_gitea_with_netrc check_netrc
read -r mode netrc_path <"$seen_file"
test "$mode" = 600
test ! -e "$netrc_path"
printf '%s\n' 'PASS: RHIS Gitea credentials use the managed endpoint and a temporary Vault-backed netrc'
