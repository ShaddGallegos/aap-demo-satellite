#!/usr/bin/env bash
# Run on an existing Satellite server; never apply initial-install settings.
set -euo pipefail

# The managed caller creates a libvirt checkpoint on the host before this
# script starts. Guest-side Pulp tar backups are intentionally disabled: they
# double the storage consumed by a large Satellite lab and can fill the VM.
SATELLITE_MAINTENANCE_CHECKPOINT="${SATELLITE_MAINTENANCE_CHECKPOINT:-}"

satellite_release() {
  local version
  version=$(rpm -q --qf '%{VERSION}' satellite) || return 1
  [[ "$version" =~ ^([0-9]+)\.([0-9]+)\.[0-9]+$ ]] || {
    echo "ERROR: Unrecognized Satellite RPM version: $version" >&2
    return 1
  }
  printf '%s.%s\n' "${BASH_REMATCH[1]}" "${BASH_REMATCH[2]}"
}

satellite_maintenance_target() {
  ruby -ryaml -e 'puts YAML.load_file(ARGV[0]).fetch("current_satellite_version")' \
    /usr/share/satellite-maintain/config.yml
}

# Satellite upgrades are only supported one release at a time. Determine the
# newest Satellite release actually entitled to this host before attempting an
# upgrade; repository availability is authoritative, whereas a newer release
# mentioned in generic documentation is not necessarily available to the lab.
satellite_latest_entitled_release() {
  subscription-manager repos --list \
    | awk '$1 == "Repo" && $2 == "ID:" {print $3}' \
    | sed -nE 's/^satellite-([0-9]+\.[0-9]+)-for-rhel-.*/\1/p' \
    | sort -Vu \
    | tail -n 1
}

satellite_version_at_or_newer() {
  local current="$1" candidate="$2"
  [ "$(printf '%s\n%s\n' "$current" "$candidate" | sort -V | tail -n 1)" = "$current" ]
}

satellite_backup() {
  # `satellite-maintain` can call this maintenance wrapper repeatedly while it
  # advances adjacent releases. One hypervisor checkpoint covers the whole
  # operation, so never create an in-guest Pulp archive here.
  if [ -n "$SATELLITE_MAINTENANCE_CHECKPOINT" ]; then
    echo "Using managed hypervisor checkpoint: $SATELLITE_MAINTENANCE_CHECKPOINT"
  else
    echo "WARNING: No managed hypervisor checkpoint was supplied; continuing without an in-guest backup." >&2
  fi
}

satellite_reboot_required() {
  local rc=0
  dnf needs-restarting --reboothint || rc=$?
  case "$rc" in
    0) return 0 ;;
    1) return 194 ;;
    *)
      echo "ERROR: Cannot determine whether Satellite needs a reboot." >&2
      return "$rc"
      ;;
  esac
}

satellite_repair_offline_upgrade_repositories() {
  local version="$1" os_major arch maintenance_repo enabled repo
  # Native RHSM's offline multi-enable path can retain only the last repository.
  test ! -s /etc/pki/consumer/cert.pem || return 1
  os_major=$(
    . /etc/os-release
    printf '%s' "${VERSION_ID%%.*}"
  )
  arch=$(rpm --eval '%{_arch}') || return 1
  maintenance_repo="satellite-maintenance-${version}-for-rhel-${os_major}-${arch}-rpms"
  enabled=$(LC_ALL=C subscription-manager repos --list-enabled) || return 1
  enabled=$(awk '$1 == "Repo" && $2 == "ID:" {print $3}' <<<"$enabled")
  [ "$enabled" = "$maintenance_repo" ] || return 1
  echo "WARNING: Native offline repository setup left only $maintenance_repo enabled; repairing repository selection before one native upgrade retry." >&2
  local required=(
    "rhel-${os_major}-for-${arch}-baseos-rpms"
    "rhel-${os_major}-for-${arch}-appstream-rpms"
    "satellite-${version}-for-rhel-${os_major}-${arch}-rpms"
    "$maintenance_repo"
  )
  for repo in "${required[@]}"; do
    subscription-manager repos --enable="$repo" || return 1
  done
  enabled=$(LC_ALL=C subscription-manager repos --list-enabled) || return 1
  enabled=$(awk '$1 == "Repo" && $2 == "ID:" {print $3}' <<<"$enabled")
  for repo in "${required[@]}"; do
    grep -Fxq "$repo" <<<"$enabled" || {
      echo "ERROR: Required upgrade repository $repo is still disabled; refusing to retry." >&2
      return 1
    }
  done
}

satellite_maintenance_package_retry_config() {
  local attempts="${SATELLITE_MAINTENANCE_PACKAGE_RETRY_ATTEMPTS:-2}"
  local delay="${SATELLITE_MAINTENANCE_PACKAGE_RETRY_SECONDS:-60}"
  case "$attempts" in '' | *[!0-9]* | 0 | [4-9] | [1-9][0-9]*)
    echo "ERROR: SATELLITE_MAINTENANCE_PACKAGE_RETRY_ATTEMPTS must be a whole number from 1 to 3." >&2
    return 1
    ;;
  esac
  case "$delay" in '' | *[!0-9]* | [1-9][0-9][0-9][0-9]*)
    echo "ERROR: SATELLITE_MAINTENANCE_PACKAGE_RETRY_SECONDS must be a whole number from 0 to 999 seconds." >&2
    return 1
    ;;
  esac
  printf '%s %s\n' "$attempts" "$delay"
}

satellite_refresh_package_metadata() {
  # The native maintenance preflight downloads its candidate transaction. CDN
  # publishing can briefly expose a dependent package before its matching
  # interpreter. Refresh only subscription metadata and DNF's disposable
  # cache before one bounded retry; never skip a package check or weaken DNF
  # dependency resolution with --whitelist, --nobest, or --skip-broken.
  echo "WARNING: Refreshing Satellite subscription metadata and DNF cache before a supported maintenance retry." >&2
  subscription-manager refresh || return 1
  dnf clean all || return 1
  dnf makecache --refresh || return 1
}

satellite_apply_update_with_retry() {
  local expected="$1" config attempts delay attempt actual rc=0
  config=$(satellite_maintenance_package_retry_config) || return 1
  read -r attempts delay <<<"$config"
  for attempt in $(seq 1 "$attempts"); do
    if satellite-maintain update check --assumeyes --disable-self-update \
      && satellite-maintain update run --assumeyes --disable-self-update; then
      actual=$(satellite_release) || return 1
      [ "$actual" = "$expected" ] || {
        echo "ERROR: Expected Satellite $expected after update, found $actual." >&2
        return 1
      }
      return 0
    else
      rc=$?
    fi
    [ "$attempt" -lt "$attempts" ] || break
    echo "WARNING: Satellite maintenance attempt ${attempt}/${attempts} failed; retrying after repository metadata refresh." >&2
    satellite_refresh_package_metadata || return "$rc"
    [ "$delay" -eq 0 ] || sleep "$delay"
  done
  echo "ERROR: Satellite maintenance failed after ${attempts} supported attempt(s). Package checks were not bypassed; resolve the repository dependency mismatch or contact Red Hat Technical Support." >&2
  return "$rc"
}

satellite_apply_maintenance() {
  local operation="$1" expected="$2" actual rc
  if [ "$operation" = upgrade ]; then
    satellite-maintain upgrade check --assumeyes --disable-self-upgrade || return 1
    if satellite-maintain upgrade run --assumeyes --disable-self-upgrade; then
      :
    else
      rc=$?
      satellite_repair_offline_upgrade_repositories "$expected" || return "$rc"
      satellite-maintain upgrade check --assumeyes --disable-self-upgrade || return 1
      satellite-maintain upgrade run --assumeyes --disable-self-upgrade || return 1
    fi
  else
    satellite_apply_update_with_retry "$expected" || return $?
    satellite-maintain health check --assumeyes || return 1
    satellite_reboot_required
    return $?
  fi
  actual=$(satellite_release) || return 1
  [ "$actual" = "$expected" ] || {
    echo "ERROR: Expected Satellite $expected after $operation, found $actual." >&2
    return 1
  }
  satellite-maintain health check --assumeyes || return 1
  satellite_reboot_required
}

satellite_maintenance_main() {
  local current target next latest repos repo maintenance_repo rc os_major arch
  local skip_version_upgrade=false
  rpm -q satellite >/dev/null || return 1
  test -s /etc/foreman-installer/scenarios.d/satellite-answers.yaml \
    && test -s /etc/foreman/settings.yaml || {
    echo "ERROR: Satellite packages exist but installation is incomplete. Repair the saved installer scenario before rerunning." >&2
    return 1
  }
  satellite-maintain service start || return 1
  satellite-maintain health check --assumeyes || return 1
  os_major=$(
    . /etc/os-release
    printf '%s' "${VERSION_ID%%.*}"
  )
  arch=$(rpm --eval '%{_arch}') || return 1
  current=$(satellite_release) || return 1
  latest=$(satellite_latest_entitled_release) || return 1
  if [ -n "$latest" ]; then
    if [ "$current" = "$latest" ]; then
      skip_version_upgrade=true
      echo "Satellite $current is already the latest entitled release; skipping version upgrade."
    elif satellite_version_at_or_newer "$current" "$latest"; then
      echo "ERROR: Installed Satellite $current is newer than the latest entitled release $latest; refusing a downgrade." >&2
      return 1
    fi
  else
    echo "WARNING: Could not determine the latest entitled Satellite release; upgrade eligibility will be checked one adjacent release at a time." >&2
  fi
  while :; do
    current=$(satellite_release) || return 1
    target=$(satellite_maintenance_target) || return 1
    next="${current%.*}.$((${current#*.} + 1))"
    case "$target" in
      "$next")
        # A previous invocation may already have staged the next maintenance tool.
        satellite_backup "$current" || return 1
        satellite_apply_maintenance upgrade "$next" || return $?
        continue
        ;;
      "$current") ;;
      *)
        echo "ERROR: Maintenance target $target is not a supported adjacent release of Satellite $current." >&2
        return 1
        ;;
    esac
    rc=0
    # Read-only: the protector otherwise hides updates to managed packages.
    dnf --disableplugin=foreman-protector check-update || rc=$?
    case "$rc" in
      0) echo "Satellite $current packages are current." ;;
      100)
        satellite_backup "$current" || return 1
        satellite-maintain self-upgrade || return 1
        target=$(satellite_maintenance_target) || return 1
        [ "$target" = "$current" ] || {
          echo "ERROR: Maintenance self-update changed its target to $target unexpectedly." >&2
          return 1
        }
        satellite_apply_maintenance update "$current" || return $?
        rc=0
        dnf --disableplugin=foreman-protector check-update || rc=$?
        [ "$rc" -eq 0 ] || {
          echo "ERROR: Package updates remain or discovery failed after maintenance; refusing to continue." >&2
          return 1
        }
        ;;
      *)
        echo "ERROR: Package update discovery failed." >&2
        return "$rc"
        ;;
    esac
    if [ "$skip_version_upgrade" = true ]; then
      satellite_reboot_required
      return $?
    fi
    repos=$(LC_ALL=C subscription-manager repos --list) || return 1
    repos=$(awk '$1 == "Repo" && $2 == "ID:" {print $3}' <<<"$repos")
    repo="satellite-${next}-for-rhel-${os_major}-${arch}-rpms"
    maintenance_repo="satellite-maintenance-${next}-for-rhel-${os_major}-${arch}-rpms"
    if ! grep -Fxq "$repo" <<<"$repos"; then
      echo "No adjacent entitled Satellite release after $current."
      satellite_reboot_required
      return $?
    fi
    grep -Fxq "$maintenance_repo" <<<"$repos" || {
      echo "ERROR: Satellite $next is available but its maintenance repository is missing." >&2
      return 1
    }
    satellite_backup "$current" || return 1
    # The protector also hides the wrapper containing the next release's target.
    # Only these maintenance packages are staged; the native tool upgrades Satellite.
    dnf -y --disableplugin=foreman-protector --enablerepo="$maintenance_repo" \
      upgrade satellite-maintain rubygem-foreman_maintain || return 1
    target=$(satellite_maintenance_target) || return 1
    [ "$target" = "$next" ] || {
      echo "ERROR: Maintenance repository did not provide the supported $current -> $next upgrade." >&2
      return 1
    }
    satellite_apply_maintenance upgrade "$next" || return $?
  done
}

satellite_maintenance_run() {
  local rc=0
  satellite_maintenance_main || rc=$?
  return "$rc"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  exec 9>/var/lock/aap-demo-satellite-maintenance.lock
  flock -n 9 || {
    echo "ERROR: Satellite maintenance is already running." >&2
    exit 1
  }
  satellite_maintenance_run
fi
