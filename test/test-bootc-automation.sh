#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
script="$ROOT/satellite-lab/05-bootc-image-mode.sh"
manifest="$ROOT/satellite-lab/bootc/manifest.example.json"
containerfile="$ROOT/satellite-lab/Containerfile.bootc"

bash -n "$script"
jq empty "$ROOT/satellite-lab/bootc/manifest.schema.json" "$manifest"

if "$script" --check "$manifest" >/dev/null 2>&1; then
  echo "FAIL: the intentionally invalid example bootc manifest was accepted" >&2
  exit 1
fi
if rg -n 'changeme|curl[[:space:]]+-k|curl[[:space:]]+-sk|no-signature-verification|:latest|activationkey=' \
  "$script" "$containerfile" "$ROOT/satellite-lab/bootc" >/dev/null; then
  echo "FAIL: bootc automation retains an insecure legacy shortcut" >&2
  exit 1
fi
if ! rg -Fq 'sha256' "$script" \
  || ! rg -Fq 'push-only repository' "$script" \
  || ! rg -Fq 'native approval' "$script" \
  || ! rg -Fq 'podman --password-stdin' "$ROOT/satellite-lab/bootc/README.md"; then
  echo "FAIL: bootc automation lost its immutable-manifest or approval boundary" >&2
  exit 1
fi
echo "PASS: bootc automation is manifest-bound, fail-closed, and free of legacy secret/TLS shortcuts"
