#!/usr/bin/env bash
set -euo pipefail
repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source "$repo_root/includes/credential-vault.sh"
source "$repo_root/includes/rhis-gitea.sh"
_err() { printf '%s\n' "$*" >&2; }
aap_demo_vault_get() { printf 'vault-only-fixture'; }
seen_file=$(mktemp)
trap 'rm -f "$seen_file"' EXIT
check_netrc() {
  local netrc="$1"
  printf '%s %s\n' "$(stat -c '%a' "$netrc")" "$netrc" >"$seen_file"
  grep -Fq 'machine 192.168.122.39 login aap-demo password vault-only-fixture' "$netrc"
}
aap_demo_rhis_gitea_with_netrc check_netrc
read -r mode netrc_path <"$seen_file"
test "$mode" = 600
test ! -e "$netrc_path"
printf '%s\n' 'PASS: RHIS Gitea credentials are retrieved through the Vault and passed only via a temporary netrc'
