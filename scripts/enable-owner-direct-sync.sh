#!/usr/bin/env bash
# Enable or disable direct owner synchronization for this checkout.
set -euo pipefail

usage() {
  printf 'Usage: %s [--remote NAME] [--disable]\n' "${0##*/}"
}

remote="origin"
disable=false
while [ "$#" -gt 0 ]; do
  case "$1" in
    --remote)
      [ "$#" -ge 2 ] || {
        usage >&2
        exit 2
      }
      remote="$2"
      shift 2
      ;;
    --disable)
      disable=true
      shift
      ;;
    --help | -h)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
done

repository_root="$(git rev-parse --show-toplevel)"
hook_source="$repository_root/scripts/owner-direct-sync-post-commit.sh"
hook_path="$(git rev-parse --git-path hooks/post-commit)"

if [ "$disable" = true ]; then
  git config --local --unset-all aap-demo.owner-direct-sync 2>/dev/null || true
  git config --local --unset-all aap-demo.owner-direct-sync-remote 2>/dev/null || true
  if [ -L "$hook_path" ] && [ "$(readlink -f "$hook_path")" = "$hook_source" ]; then
    rm -f -- "$hook_path"
  fi
  printf 'aap-demo owner direct-sync is disabled for %s.\n' "$repository_root"
  exit 0
fi

[ -x "$hook_source" ] || {
  printf 'ERROR: Missing executable owner direct-sync hook: %s\n' "$hook_source" >&2
  exit 1
}
git remote get-url --push "$remote" >/dev/null || {
  printf 'ERROR: Git remote %q has no push URL.\n' "$remote" >&2
  exit 1
}
if [ -e "$hook_path" ] || [ -L "$hook_path" ]; then
  [ -L "$hook_path" ] && [ "$(readlink -f "$hook_path")" = "$hook_source" ] || {
    printf 'ERROR: Existing post-commit hook is not owned by aap-demo: %s\n' "$hook_path" >&2
    exit 1
  }
fi
mkdir -p "$(dirname "$hook_path")"
ln -sfn "$hook_source" "$hook_path"
git config --local aap-demo.owner-direct-sync true
git config --local aap-demo.owner-direct-sync-remote "$remote"
printf 'aap-demo owner direct-sync enabled: commits push their current branch to %s.\n' "$remote"
