#!/usr/bin/env bash
# Push the current branch after a successful owner-authorized local commit.
# This is a local Git hook target, not a replacement for server-side controls.
set -u

enabled="$(git config --bool --get aap-demo.owner-direct-sync 2>/dev/null || true)"
[ "$enabled" = true ] || exit 0

branch="$(git symbolic-ref --quiet --short HEAD 2>/dev/null || true)"
[ -n "$branch" ] || exit 0

remote="$(git config --get aap-demo.owner-direct-sync-remote 2>/dev/null || true)"
remote="${remote:-origin}"
if ! git remote get-url --push "$remote" >/dev/null 2>&1; then
  printf 'aap-demo owner direct-sync: remote %q is unavailable; local commit was retained.\n' "$remote" >&2
  exit 0
fi

log_file="$(git rev-parse --git-path aap-demo-owner-direct-sync.log)"
mkdir -p "$(dirname "$log_file")"
timestamp="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
if GIT_TERMINAL_PROMPT=0 git push --porcelain "$remote" "HEAD:refs/heads/$branch" >/dev/null 2>&1; then
  printf '%s pushed %s to %s\n' "$timestamp" "$branch" "$remote" >>"$log_file"
  printf 'aap-demo owner direct-sync: pushed %s to %s.\n' "$branch" "$remote"
else
  printf '%s failed to push %s to %s\n' "$timestamp" "$branch" "$remote" >>"$log_file"
  printf 'aap-demo owner direct-sync: push failed; local commit was retained. See %s.\n' \
    "$log_file" >&2
fi
