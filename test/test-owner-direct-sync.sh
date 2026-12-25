#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
work="$(mktemp -d "${TMPDIR:-/tmp}/aap-demo-owner-direct-sync.XXXXXX")"
trap 'rm -rf -- "$work"' EXIT

remote="$work/remote.git"
checkout="$work/checkout"
git init --bare "$remote" >/dev/null
git init "$checkout" >/dev/null
mkdir -p "$checkout/scripts"
cp "$ROOT/scripts/enable-owner-direct-sync.sh" "$checkout/scripts/"
cp "$ROOT/scripts/owner-direct-sync-post-commit.sh" "$checkout/scripts/"
cp "$ROOT/scripts/owner-direct-main-guard.sh" "$checkout/scripts/"
chmod +x "$checkout/scripts/enable-owner-direct-sync.sh"
chmod +x "$checkout/scripts/owner-direct-sync-post-commit.sh"
chmod +x "$checkout/scripts/owner-direct-main-guard.sh"
git -C "$checkout" config user.name "aap-demo test"
git -C "$checkout" config user.email "test@example.invalid"
git -C "$checkout" remote add origin "$remote"
printf 'first\n' >"$checkout/record.txt"
git -C "$checkout" add record.txt scripts
git -C "$checkout" -c commit.gpgSign=false commit -m 'test: initial owner sync fixture' >/dev/null

if (cd "$checkout" && ./scripts/owner-direct-main-guard.sh); then
  printf 'main branch guard unexpectedly allowed an unconfigured checkout\n' >&2
  exit 1
fi
(cd "$checkout" && ./scripts/enable-owner-direct-sync.sh)
(cd "$checkout" && ./scripts/owner-direct-main-guard.sh)
printf 'second\n' >>"$checkout/record.txt"
git -C "$checkout" add record.txt
git -C "$checkout" -c commit.gpgSign=false commit -m 'test: automatically push owner change' >/dev/null

branch="$(git -C "$checkout" branch --show-current)"
local_head="$(git -C "$checkout" rev-parse HEAD)"
remote_head="$(git --git-dir="$remote" rev-parse "refs/heads/$branch")"
[ "$local_head" = "$remote_head" ]

(cd "$checkout" && ./scripts/enable-owner-direct-sync.sh --disable)
[ "$(git -C "$checkout" config --bool --get aap-demo.owner-direct-sync 2>/dev/null || true)" != true ]
printf 'owner direct-sync hook test passed\n'
