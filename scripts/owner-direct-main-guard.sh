#!/usr/bin/env bash
# Keep the usual branch protection unless an owner explicitly enables direct sync.
set -euo pipefail

branch="$(git symbolic-ref --quiet --short HEAD 2>/dev/null || true)"
case "$branch" in
  main | master)
    enabled="$(git config --bool --get aap-demo.owner-direct-sync 2>/dev/null || true)"
    if [ "$enabled" != true ]; then
      printf 'Direct commits to %s are blocked. Use a branch, or the owner may enable local direct sync.\n' \
        "$branch" >&2
      exit 1
    fi
    ;;
esac
