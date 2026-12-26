#!/usr/bin/env bash
# Secret-safe local Gitea credentials for RHIS source mirroring/build staging.

if [ -n "${_AAP_DEMO_RHIS_GITEA_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_RHIS_GITEA_LOADED=1

_aap_demo_rhis_gitea_endpoint() {
  local state_root state_file base_url address_port address port octet value
  local -a octets
  state_root="${AAP_DEMO_GITEA_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/aap-demo/gitea}"
  state_file="$state_root/state.json"
  [ -r "$state_file" ] || {
    _err "Managed Gitea state is missing: $state_file"
    return 1
  }
  base_url=$(sed -nE 's/^[[:space:]]*"url"[[:space:]]*:[[:space:]]*"(https:\/\/[0-9.]+:[0-9]+)",?$/\1/p' "$state_file")
  case "$base_url" in
    https://*:[0-9]*) ;;
    *)
      _err "Managed Gitea state has no valid HTTPS endpoint"
      return 1
      ;;
  esac
  address_port="${base_url#https://}"
  address="${address_port%:*}"
  port="${address_port##*:}"
  case "$port" in
    '' | *[!0-9]*)
      _err "Managed Gitea state has an invalid HTTPS port"
      return 1
      ;;
  esac
  [ "$port" -ge 1 ] && [ "$port" -le 65535 ] || {
    _err "Managed Gitea state has an HTTPS port outside 1-65535"
    return 1
  }
  IFS=. read -r -a octets <<<"$address"
  [ "${#octets[@]}" -eq 4 ] || {
    _err "Managed Gitea state has an invalid IPv4 address"
    return 1
  }
  for octet in "${octets[@]}"; do
    case "$octet" in
      '' | *[!0-9]*)
        _err "Managed Gitea state has an invalid IPv4 address"
        return 1
        ;;
    esac
    value=$((10#$octet))
    [ "$value" -le 255 ] || {
      _err "Managed Gitea state has an IPv4 octet outside 0-255"
      return 1
    }
  done
  printf '%s\t%s\n' "$base_url" "$address"
}

aap_demo_rhis_gitea_with_netrc() (
  local callback="$1" netrc_dir netrc_file credential_file password endpoint base_url address
  shift
  endpoint=$(_aap_demo_rhis_gitea_endpoint) || return 1
  IFS=$'\t' read -r base_url address <<<"$endpoint"
  password=$(aap_demo_vault_get aap_demo.gitea.admin_password) || {
    _err "Cannot read the Gitea administrator password from encrypted Vault"
    return 1
  }
  netrc_dir=$(mktemp -d "${TMPDIR:-/tmp}/aap-demo-rhis-gitea.XXXXXX") || return 1
  netrc_file="$netrc_dir/.netrc"
  credential_file="$netrc_dir/git-credentials"
  trap 'unset password; shred -u "$netrc_file" "$credential_file" 2>/dev/null || true; rmdir "$netrc_dir" 2>/dev/null || true' EXIT
  umask 077
  printf 'machine %s login aap-demo password %s\n' "$address" "$password" >"$netrc_file"
  git -c "credential.helper=store --file=$credential_file" credential approve <<EOF
protocol=https
host=${base_url#https://}
username=aap-demo
password=$password

EOF
  unset password
  "$callback" "$netrc_file" "$credential_file" "$base_url" "$@"
)

_aap_demo_rhis_gitea_usage() {
  cat <<'EOF'
Usage: aap-demo rhis-sync --source DIRECTORY --repo NAME [options]

Create a private repository in the local Gitea service, then add, commit, and
push the selected local Git checkout. The Gitea password is read only from the
encrypted Ansible Vault and is passed to curl through a temporary mode-0600
netrc file.

Options:
  --source DIRECTORY   Existing local Git checkout to synchronize (required)
  --repo NAME          New or existing Gitea repository name (required)
  --branch NAME        Branch to push (default: current branch)
  --message TEXT       Commit message (default: Synchronize RHIS source)
  --ca-file FILE       Local Gitea CA certificate
                        (default: ~/.local/share/aap-demo/gitea/ca.crt)
EOF
}

_aap_demo_rhis_gitea_http_status() {
  local netrc_file="$1" ca_file="$2" method="$3" url="$4" payload="${5:-}"
  local -a request=(curl --silent --show-error --output /dev/null --write-out '%{http_code}'
    --netrc --netrc-file "$netrc_file" --cacert "$ca_file" --connect-timeout 5 --max-time 30)
  if [ "$method" = POST ]; then
    request+=(--request POST --header 'Content-Type: application/json' --data "$payload")
  fi
  "${request[@]}" "$url"
}

_aap_demo_rhis_gitea_sync_with_netrc() {
  local netrc_file="$1" credential_file="$2" base_url="$3" source_dir="$4" repository="$5" branch="$6" message="$7" ca_file="$8"
  local api_base="${base_url}/api/v1" git_base status payload remote_branch_status

  status=$(_aap_demo_rhis_gitea_http_status "$netrc_file" "$ca_file" GET \
    "$api_base/repos/aap-demo/$repository") || {
    _err "Unable to reach the local Gitea API using its configured CA certificate"
    return 1
  }
  case "$status" in
    200) ;;
    404)
      payload=$(printf '{"name":"%s","private":true}' "$repository")
      status=$(_aap_demo_rhis_gitea_http_status "$netrc_file" "$ca_file" POST \
        "$api_base/user/repos" "$payload") || {
        _err "Unable to create the private Gitea repository"
        return 1
      }
      case "$status" in
        201 | 409) ;;
        *)
          _err "Gitea did not create repository '$repository' (HTTP $status)"
          return 1
          ;;
      esac
      ;;
    *)
      _err "Gitea did not inspect repository '$repository' (HTTP $status)"
      return 1
      ;;
  esac

  if ! git -C "$source_dir" config user.name >/dev/null; then
    git -C "$source_dir" config user.name 'AAP Demo RHIS Sync'
  fi
  if ! git -C "$source_dir" config user.email >/dev/null; then
    git -C "$source_dir" config user.email 'aap-demo-rhis@localhost'
  fi
  git -C "$source_dir" add -A
  if ! git -C "$source_dir" diff --cached --quiet; then
    git -C "$source_dir" commit --message "$message"
  fi
  if git -C "$source_dir" remote get-url rhis-gitea >/dev/null 2>&1; then
    git_base="https://aap-demo@${base_url#https://}"
    git -C "$source_dir" remote set-url rhis-gitea "$git_base/aap-demo/$repository.git"
  else
    git_base="https://aap-demo@${base_url#https://}"
    git -C "$source_dir" remote add rhis-gitea "$git_base/aap-demo/$repository.git"
  fi

  if GIT_TERMINAL_PROMPT=0 git -C "$source_dir" \
    -c "http.sslCAInfo=$ca_file" \
    -c "credential.helper=store --file=$credential_file" \
    ls-remote --exit-code --heads rhis-gitea "refs/heads/$branch" >/dev/null; then
    GIT_TERMINAL_PROMPT=0 git -C "$source_dir" \
      -c "http.sslCAInfo=$ca_file" \
      -c "credential.helper=store --file=$credential_file" \
      fetch --no-tags rhis-gitea "refs/heads/$branch"
    if git -C "$source_dir" diff --quiet HEAD FETCH_HEAD; then
      printf '%s\n' "Local Gitea repository aap-demo/$repository is already synchronized on $branch."
      return 0
    fi
    git -C "$source_dir" merge --allow-unrelated-histories --strategy=ours --no-edit FETCH_HEAD || {
      _err "Could not reconcile the generated local Gitea repository history"
      return 1
    }
  else
    remote_branch_status=$?
    [ "$remote_branch_status" -eq 2 ] || {
      _err "Could not inspect the local Gitea branch before synchronization"
      return 1
    }
  fi
  GIT_TERMINAL_PROMPT=0 git -C "$source_dir" \
    -c "http.sslCAInfo=$ca_file" \
    -c "credential.helper=store --file=$credential_file" \
    push --set-upstream rhis-gitea "$branch"
  printf '%s\n' "Synchronized $source_dir to local Gitea repository aap-demo/$repository on $branch."
}

aap_demo_rhis_gitea_sync() {
  local source_dir="" repository="" branch="" message="Synchronize RHIS source"
  local ca_file="${AAP_DEMO_GITEA_CA_FILE:-$HOME/.local/share/aap-demo/gitea/ca.crt}"
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --source)
        [ "$#" -ge 2 ] || {
          _err "--source requires a directory"
          return 2
        }
        source_dir="$2"
        shift 2
        ;;
      --repo)
        [ "$#" -ge 2 ] || {
          _err "--repo requires a name"
          return 2
        }
        repository="$2"
        shift 2
        ;;
      --branch)
        [ "$#" -ge 2 ] || {
          _err "--branch requires a name"
          return 2
        }
        branch="$2"
        shift 2
        ;;
      --message)
        [ "$#" -ge 2 ] || {
          _err "--message requires text"
          return 2
        }
        message="$2"
        shift 2
        ;;
      --ca-file)
        [ "$#" -ge 2 ] || {
          _err "--ca-file requires a file"
          return 2
        }
        ca_file="$2"
        shift 2
        ;;
      --help | -h)
        _aap_demo_rhis_gitea_usage
        return 0
        ;;
      *)
        _err "Unknown rhis-sync option: $1"
        _aap_demo_rhis_gitea_usage >&2
        return 2
        ;;
    esac
  done

  [ -n "$source_dir" ] && [ -n "$repository" ] || {
    _err "rhis-sync requires both --source and --repo"
    _aap_demo_rhis_gitea_usage >&2
    return 2
  }
  case "$repository" in
    *[!A-Za-z0-9._-]* | .* | *.)
      _err "Repository name contains unsupported characters"
      return 2
      ;;
  esac
  if ! { [ -d "$source_dir" ] && git -C "$source_dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; }; then
    _err "--source must be an existing Git checkout"
    return 2
  fi
  source_dir=$(cd "$source_dir" && pwd -P) || return 1
  if [ -z "$branch" ]; then
    branch=$(git -C "$source_dir" symbolic-ref --quiet --short HEAD) || {
      _err "--branch is required when the source checkout is detached"
      return 2
    }
  fi
  git check-ref-format --branch "$branch" >/dev/null 2>&1 || {
    _err "Invalid Git branch: $branch"
    return 2
  }
  [ -f "$ca_file" ] || {
    _err "Local Gitea CA certificate is missing: $ca_file"
    return 1
  }
  command -v curl >/dev/null 2>&1 || {
    _err "curl is required for Gitea synchronization"
    return 1
  }
  command -v git >/dev/null 2>&1 || {
    _err "git is required for Gitea synchronization"
    return 1
  }
  aap_demo_rhis_gitea_with_netrc _aap_demo_rhis_gitea_sync_with_netrc \
    "$source_dir" "$repository" "$branch" "$message" "$ca_file"
}
