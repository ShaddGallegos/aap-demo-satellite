#!/usr/bin/env bash
# Shared aap-demo version metadata (semver + git build info). Metadata loading
# is deliberately lazy so sourcing this module never runs git or reads state.

if [ -n "${_AAP_DEMO_VERSION_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_VERSION_LOADED=1
_AAP_DEMO_VERSION_MODULE_PATH="${BASH_SOURCE[0]}"

_aap_demo_version_default_root() {
  local module_dir
  module_dir="$(cd "$(dirname "$_AAP_DEMO_VERSION_MODULE_PATH")" && pwd)"
  cd "$module_dir/.." && pwd
}

_aap_demo_version_load() {
  local _root="${1:-}"
  if [ -z "$_root" ] || [ ! -f "${_root}/VERSION" ]; then
    _root="$(_aap_demo_version_default_root)"
  fi

  AAP_DEMO_REPO_ROOT="$_root"
  AAP_DEMO_VERSION="$(
    tr -d '[:space:]' <"${AAP_DEMO_REPO_ROOT}/VERSION" 2>/dev/null || echo "0.0.0-dev"
  )"
  AAP_DEMO_GIT_SHA="$(git -C "$AAP_DEMO_REPO_ROOT" rev-parse --short HEAD 2>/dev/null || echo "unknown")"
  AAP_DEMO_GIT_SHA_FULL="$(git -C "$AAP_DEMO_REPO_ROOT" rev-parse HEAD 2>/dev/null || echo "unknown")"
  AAP_DEMO_GIT_BRANCH="$(git -C "$AAP_DEMO_REPO_ROOT" branch --show-current 2>/dev/null || echo "unknown")"
  AAP_DEMO_GIT_DATE="$(git -C "$AAP_DEMO_REPO_ROOT" log -1 --format=%cd --date=iso-strict 2>/dev/null || echo "unknown")"
  export AAP_DEMO_REPO_ROOT AAP_DEMO_VERSION AAP_DEMO_GIT_SHA AAP_DEMO_GIT_SHA_FULL
  export AAP_DEMO_GIT_BRANCH AAP_DEMO_GIT_DATE
  _AAP_DEMO_VERSION_READY=true
}

aap_demo_version_ensure_loaded() {
  if [ "${_AAP_DEMO_VERSION_READY:-false}" != true ]; then
    _aap_demo_version_load "${SCRIPT_DIR:-}"
  fi
}

aap_demo_reload_version() {
  _aap_demo_version_load "${SCRIPT_DIR:-}"
}

aap_demo_version_short() {
  aap_demo_version_ensure_loaded
  printf '%s (%s)' "$AAP_DEMO_VERSION" "$AAP_DEMO_GIT_SHA"
}

aap_demo_version_line() {
  aap_demo_version_ensure_loaded
  printf 'aap-demo %s | %s | %s | %s' \
    "$AAP_DEMO_VERSION" "$AAP_DEMO_GIT_SHA" "$AAP_DEMO_GIT_DATE" "$AAP_DEMO_GIT_BRANCH"
}

aap_demo_print_version() {
  aap_demo_version_ensure_loaded
  printf 'aap-demo %s\n' "$AAP_DEMO_VERSION"
  printf '  built:    %s\n' "$AAP_DEMO_GIT_DATE"
  printf '  commit:   %s\n' "$AAP_DEMO_GIT_SHA_FULL"
  printf '  branch:   %s\n' "$AAP_DEMO_GIT_BRANCH"
  printf '  source:   %s\n' "$AAP_DEMO_REPO_ROOT"
}

# Machine-readable version metadata intentionally excludes the git remote and
# checkout path: either can contain user-specific or credential-bearing text.
aap_demo_print_version_json() {
  aap_demo_version_ensure_loaded
  if ! command -v jq >/dev/null 2>&1; then
    printf 'ERROR: jq is required for version --json\n' >&2
    return 1
  fi
  jq -n \
    --arg version "$AAP_DEMO_VERSION" \
    --arg commit "$AAP_DEMO_GIT_SHA_FULL" \
    --arg branch "$AAP_DEMO_GIT_BRANCH" \
    --arg built_at "$AAP_DEMO_GIT_DATE" \
    '{
      schema_version: 1,
      tool: "aap-demo",
      version: $version,
      build: {
        commit: $commit,
        branch: $branch,
        built_at: $built_at
      }
    }'
}
