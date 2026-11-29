#!/usr/bin/env bash
# Version inspection must not expose credential-bearing checkout remotes.

set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$root/includes/aap-demo-version.sh"

AAP_DEMO_VERSION='9.9.9-test'
AAP_DEMO_GIT_SHA_FULL='0123456789abcdef'
AAP_DEMO_GIT_BRANCH='test-branch'
AAP_DEMO_GIT_DATE='2026-11-29T00:00:00Z'
AAP_DEMO_REPO_ROOT='/safe/local/source'
AAP_DEMO_GIT_REMOTE='https://remote-marker.example.invalid/aap-demo.git'

human="$(aap_demo_print_version)"
if grep -Fq 'remote-marker' <<<"$human"; then
  echo 'FAIL: human version output exposed a Git remote' >&2
  exit 1
fi
grep -Fq 'aap-demo 9.9.9-test' <<<"$human"

json="$(aap_demo_print_version_json)"
if grep -Fq 'remote-marker' <<<"$json"; then
  echo 'FAIL: JSON version output exposed a Git remote' >&2
  exit 1
fi
jq -e '.schema_version == 1 and .version == "9.9.9-test" and (has("repo") | not) and (has("source") | not)' \
  <<<"$json" >/dev/null

echo 'PASS: version output excludes checkout remote credentials'
