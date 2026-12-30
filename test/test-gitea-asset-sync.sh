#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
source_root="$test_dir/source"
captured="$test_dir/captured"
mkdir -p "$source_root" "$captured"

git -C "$source_root" init --quiet
git -C "$source_root" config user.name Test
git -C "$source_root" config user.email test@example.invalid
mkdir -p "$source_root/scripts" "$source_root/playbooks" \
  "$source_root/addons/example/playbooks/roles/example/tasks" \
  "$source_root/fleet-reporting/ansible/roles/example/tasks" \
  "$source_root/tenancy/ansible/roles/example/tasks" "$source_root/src/aap_demo"
printf '%s\n' '#!/usr/bin/env bash' >"$source_root/aap-demo.sh"
printf '%s\n' 'echo safe' >"$source_root/scripts/example.sh"
printf '%s\n' '---' >"$source_root/playbooks/example.yml"
printf '%s\n' '---' >"$source_root/addons/example/playbooks/example.yml"
printf '%s\n' '---' >"$source_root/addons/example/playbooks/roles/example/tasks/main.yml"
printf '%s\n' '---' >"$source_root/fleet-reporting/ansible/roles/example/tasks/main.yml"
printf '%s\n' '---' >"$source_root/tenancy/ansible/roles/example/tasks/main.yml"
printf '%s\n' 'VERSION = 1' >"$source_root/src/aap_demo/example.py"
printf '%s\n' 'not-a-real-secret' >"$source_root/local-untracked-secret.txt"
git -C "$source_root" add aap-demo.sh scripts playbooks addons fleet-reporting tenancy src
git -C "$source_root" commit --quiet --message initial

_err() { printf '%s\n' "$*" >&2; }
source "$repo_root/includes/gitea-assets.sh"
aap_demo_rhis_gitea_sync() {
  local source_path="" repository="" branch=""
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --source)
        source_path="$2"
        shift 2
        ;;
      --repo)
        repository="$2"
        shift 2
        ;;
      --branch)
        branch="$2"
        shift 2
        ;;
      *) shift ;;
    esac
  done
  [ "$repository" = 'aap-demo-automation' ]
  [ "$branch" = main ]
  cp -a "$source_path/." "$captured/"
}

aap_demo_gitea_assets_sync "$source_root"
test -f "$captured/aap-demo.sh"
test -f "$captured/scripts/example.sh"
test -f "$captured/playbooks/example.yml"
test -f "$captured/addons/example/playbooks/roles/example/tasks/main.yml"
test -f "$captured/fleet-reporting/ansible/roles/example/tasks/main.yml"
test -f "$captured/tenancy/ansible/roles/example/tasks/main.yml"
test -f "$captured/src/aap_demo/example.py"
test -f "$captured/README.md"
test ! -e "$captured/local-untracked-secret.txt"
test "$(git -C "$captured" rev-list --count HEAD)" = 1
grep -Fq 'uncommitted files, local state' "$captured/README.md"
printf '%s\n' 'PASS: Gitea asset export includes committed automation assets and excludes local files'
