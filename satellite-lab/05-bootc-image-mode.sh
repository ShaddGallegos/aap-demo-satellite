#!/usr/bin/env bash
# Validate a reviewed bootc image manifest on Satellite. This is deliberately
# non-mutating: AAP performs approved mirror/build/provision actions later.
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
Usage: 05-bootc-image-mode.sh --check MANIFEST.json
       05-bootc-image-mode.sh --plan MANIFEST.json
This command never creates a repository, pulls an image, builds a disk, creates
a VM, or invokes a bootc action.
EOF
}
error() { printf 'ERROR: %s\n' "$*" >&2; }

mode="${1:-}"
manifest="${2:-}"
case "$mode" in --check | --plan) ;; *)
  usage
  exit 2
  ;;
esac
[ -n "$manifest" ] && [ -r "$manifest" ] || {
  error 'Provide one readable bootc manifest.'
  exit 2
}
command -v jq >/dev/null || {
  error 'jq is required'
  exit 1
}
command -v hammer >/dev/null || {
  error 'Run this preflight on Satellite Server'
  exit 1
}

jq -e '
  type == "object" and .schema_version == 1
  and (.name | type == "string" and test("^[a-z][a-z0-9-]{2,48}$"))
  and (.rhel_major == 9 or .rhel_major == 10)
  and (.source_image | type == "string" and test("^registry\\.redhat\\.io/rhel(9|10)/rhel-bootc@sha256:[0-9a-f]{64}$"))
  and (.destination.product | type == "string" and test("^[A-Za-z0-9][A-Za-z0-9 ._-]{0,80}$"))
  and (.destination.repository | type == "string" and test("^[A-Za-z0-9][A-Za-z0-9 ._-]{0,80}$"))
  and (.lifecycle.content_view | type == "string" and test("^[A-Za-z0-9][A-Za-z0-9 ._-]{0,80}$"))
  and (.lifecycle.environment | IN("DEV"; "TEST"; "PROD"))
  and (.rollback.digest | type == "string" and test("^sha256:[0-9a-f]{64}$"))
' "$manifest" >/dev/null || {
  error 'Manifest is invalid or does not pin an immutable image digest.'
  exit 2
}

name=$(jq -r '.name' "$manifest")
product=$(jq -r '.destination.product' "$manifest")
repository=$(jq -r '.destination.repository' "$manifest")
organization="${SAT_ORG:-Default Organization}"
satellite_version=$(rpm -q --qf '%{VERSION}' satellite 2>/dev/null || true)
satellite_minor=$(sed -nE 's/^([0-9]+)\.([0-9]+).*/\1.\2/p' <<<"$satellite_version")
[[ "$satellite_minor" =~ ^6\.(1[7-9]|[2-9][0-9])$ ]] || {
  error "Satellite 6.17+ is required; found '${satellite_version:-not installed}'."
  exit 1
}
hammer --output json job-template list --search 'name ~ Bootc Action' | jq -e 'length > 0' >/dev/null || {
  error 'Satellite does not expose a Bootc Action remote-execution template.'
  exit 1
}

# Satellite advises against uploading to an upstream-synchronized repository.
if hammer repository info --organization "$organization" --product "$product" --name "$repository" >/dev/null 2>&1; then
  upstream=$(hammer --output json repository info --organization "$organization" --product "$product" --name "$repository" | jq -r '.url // .URL // empty')
  [ -z "$upstream" ] || {
    error "Destination '$repository' has an upstream URL; use a separate push-only repository."
    exit 1
  }
fi

printf '✓ Bootc manifest is valid for review: %s\n' "$name"
jq -r '"  Source: \(.source_image)\n  Destination: \(.destination.product) / \(.destination.repository)\n  Lifecycle: \(.lifecycle.content_view) → \(.lifecycle.environment)\n  Rollback digest: \(.rollback.digest)"' "$manifest"
printf '%s\n' '  Preconditions: Vault-backed registry credential, isolated builder, trusted Satellite CA, and approved AAP canary workflow.'
[ "$mode" != --plan ] || cat <<'EOF'
  Planned workflow (no action from this command): surveyed manifest selection,
  dedicated digest-verified build, native approval for one canary, then separate
  approved switch or rollback.
EOF
