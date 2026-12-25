#!/usr/bin/env bash
# Export the reviewed automation asset library to the managed local Gitea VM.

if [ -n "${_AAP_DEMO_GITEA_ASSETS_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_GITEA_ASSETS_LOADED=1

_AAP_DEMO_GITEA_ASSETS_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
_AAP_DEMO_GITEA_ASSETS_REPOSITORY="${AAP_DEMO_GITEA_ASSETS_REPOSITORY:-aap-demo-automation}"

aap_demo_gitea_assets_sync() (
  local source_root="${1:-$_AAP_DEMO_GITEA_ASSETS_ROOT}" repository="${2:-$_AAP_DEMO_GITEA_ASSETS_REPOSITORY}"
  local staging revision path
  local -a candidates export_paths
  candidates=(aap-demo.sh install.sh addons config fleet-reporting includes playbooks powershell satellite-lab scripts src tenancy requirements.txt requirements.yml)

  [ -f "$source_root/aap-demo.sh" ] || {
    _err "Automation asset source is not an aap-demo checkout: $source_root"
    return 1
  }
  git -C "$source_root" rev-parse --is-inside-work-tree >/dev/null 2>&1 || {
    _err "Automation asset source must be a Git checkout: $source_root"
    return 1
  }
  revision=$(git -C "$source_root" rev-parse HEAD) || return 1
  for path in "${candidates[@]}"; do
    if git -C "$source_root" cat-file -e "HEAD:$path" 2>/dev/null; then
      export_paths+=("$path")
    fi
  done
  [ "${#export_paths[@]}" -gt 0 ] || {
    _err "No versioned automation assets were found in $source_root"
    return 1
  }

  staging=$(mktemp -d "${TMPDIR:-/tmp}/aap-demo-gitea-assets.XXXXXX") || return 1
  trap 'rm -rf -- "$staging"' EXIT
  git -C "$source_root" archive --format=tar HEAD -- "${export_paths[@]}" | tar -xf - -C "$staging" || {
    _err "Could not export the versioned automation assets"
    return 1
  }
  printf '%s\n' '# aap-demo automation assets' '' \
    'This private repository is generated from the committed aap-demo automation library.' \
    'It contains versioned scripts, shared helpers, playbooks, roles, add-on assets,' \
    'configuration, Satellite assets, and Python automation support code for AAP projects.' '' \
    'It intentionally excludes the source checkout history, uncommitted files, local state,' \
    'Vault files, credentials, pull secrets, and generated runtime data.' '' \
    "Source revision: \`$revision\`" >"$staging/README.md"
  git -C "$staging" init --quiet
  git -C "$staging" checkout --quiet -B main
  git -C "$staging" config user.name 'AAP Demo Automation Assets'
  git -C "$staging" config user.email 'aap-demo-assets@localhost'
  git -C "$staging" add --all
  git -C "$staging" commit --quiet --message "Export aap-demo automation assets at $revision"

  aap_demo_rhis_gitea_sync \
    --source "$staging" \
    --repo "$repository" \
    --branch main \
    --message "Synchronize committed aap-demo automation assets"
)
