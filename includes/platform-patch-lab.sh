#!/usr/bin/env bash
# Opt-in planning profiles for vendor-owned operating-system patch labs.
# This module deliberately does not contact a target, download vendor content,
# create a VM, or configure an update authority.

if [ -n "${_AAP_DEMO_PLATFORM_PATCH_LAB_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_PLATFORM_PATCH_LAB_LOADED=1
_AAP_DEMO_PATCH_LAB_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

_aap_demo_patch_lab_usage() {
  cat <<'EOF'
Usage:
  aap-demo patch-lab list
  aap-demo patch-lab requirements PLATFORM
  aap-demo patch-lab profile init PLATFORM FILE [--force]
  aap-demo patch-lab profile validate FILE
  aap-demo patch-lab plan PLATFORM
  aap-demo patch-lab prepare FILE --apply

Platforms: rhel-leapp, windows, oracle-linux, ubuntu, suse

All patch-lab commands are local-only planning commands. They never install a
WSUS server, create a VM, download vendor content, contact a target, or read a
credential. Profiles store encrypted-Vault credential references, never secret values.

prepare is the sole mutating action. It creates an explicitly enabled,
idempotent Satellite custom-product/repository catalog through Hammer. It never
synchronizes third-party content, installs an OS, changes a target, or reads a secret.

Guide: docs/platform-patch-labs.md
EOF
}

_aap_demo_patch_lab_platform_valid() {
  case "${1:-}" in rhel-leapp | windows | oracle-linux | ubuntu | suse) return 0 ;; *) return 1 ;; esac
}

_aap_demo_patch_lab_title() {
  case "$1" in
    rhel-leapp) printf '%s\n' 'Red Hat Enterprise Linux (Leapp)' ;;
    windows) printf '%s\n' 'Windows Server' ;;
    oracle-linux) printf '%s\n' 'Oracle Linux' ;;
    ubuntu) printf '%s\n' 'Ubuntu' ;;
    suse) printf '%s\n' 'SUSE Linux Enterprise' ;;
  esac
}

_aap_demo_patch_lab_template() {
  local platform="$1" authority connection leapp='null'
  case "$platform" in
    rhel-leapp)
      authority='{"kind":"rhel-satellite","repository_baseurl":""}'
      connection='{"transport":"ssh","ca_bundle_ref":""}'
      leapp='{"mode":"next-major","source_major":0,"target_major":0,"target_release":"","channel":"","preupgrade_report_reviewed":false,"inhibitors_resolved":false,"answerfile_reviewed":false,"backup_verified":false,"recovery_method":"","recovery_evidence_ref":"external:REPLACE_ME","recovery_restore_tested":false,"rollback_plan_ref":"external:REPLACE_ME","application_validation_plan_ref":"external:REPLACE_ME","compliance_baseline_ref":"external:REPLACE_ME","change_reference":"external:REPLACE_ME"}'
      ;;
    windows)
      authority='{"kind":"microsoft-update","wsus_url":""}'
      connection='{"transport":"psrp-over-tls","ca_bundle_ref":"aap_demo.patch_labs.windows.ca_bundle"}'
      ;;
    oracle-linux)
      authority='{"kind":"oracle-linux-yum","repository_baseurl":""}'
      connection='{"transport":"ssh","ca_bundle_ref":""}'
      ;;
    ubuntu)
      authority='{"kind":"apt","repository_baseurl":""}'
      connection='{"transport":"ssh","ca_bundle_ref":""}'
      ;;
    suse)
      authority='{"kind":"scc-rmt","repository_baseurl":""}'
      connection='{"transport":"ssh","ca_bundle_ref":""}'
      ;;
  esac
  jq -n --arg platform "$platform" --argjson authority "$authority" --argjson connection "$connection" --argjson leapp "$leapp" '
    {
      schema_version: 1,
      platform: $platform,
      name: "REPLACE_ME",
      inventory_ref: "external:REPLACE_ME",
      credential_ref: "aap_demo.patch_labs.REPLACE_ME",
      update_authority: $authority,
      connection: $connection,
      leapp: $leapp,
      satellite: {
        enabled: false,
        organization: "Demo Org",
        location: "Lab",
        product: ("AAP Demo " + $platform + " Content"),
        repository: ("aap-demo-" + $platform + "-catalog")
      },
      approvals: {content_source_reviewed: false, maintenance_window_approved: false}
    }
  '
}

_aap_demo_patch_lab_profile_safe() {
  local file="$1"
  jq -e '
    type == "object" and .schema_version == 1 and
    (.platform | type == "string") and
    ([paths(scalars) as $path |
      ($path[-1] | tostring) as $key |
      select(($key | test("(^|_)(password|secret|token|access_?key|private_?key)($|_)"; "i")) and
             ($key | endswith("_ref") | not))] | length == 0) and
    (.credential_ref | type == "string" and test("^(aap_demo\\.|external:)")) and
    (.inventory_ref | type == "string" and test("^(aap_demo\\.|external:)")) and
    (.connection.ca_bundle_ref | type == "string") and
    (.satellite | type == "object") and
    (.satellite.enabled | type == "boolean") and
    (.satellite.organization | type == "string") and
    (.satellite.location | type == "string") and
    (.satellite.product | type == "string") and
    (.satellite.repository | type == "string") and
    (.approvals.content_source_reviewed | type == "boolean") and
    (.approvals.maintenance_window_approved | type == "boolean")
  ' "$file" >/dev/null
}

_aap_demo_patch_lab_authority_valid() {
  local platform="$1" authority="$2"
  case "$platform:$authority" in
    rhel-leapp:rhel-satellite | rhel-leapp:rhsm-cdn | windows:microsoft-update | windows:wsus | oracle-linux:oracle-linux-yum | oracle-linux:satellite-custom-rpm | ubuntu:apt | ubuntu:landscape | suse:scc-rmt | suse:suse-manager | suse:satellite-custom-rpm) return 0 ;;
    *) return 1 ;;
  esac
}

_aap_demo_patch_lab_profile_validate() {
  local file="$1" platform authority problems wsus_url repository_baseurl leapp_problems
  [ -f "$file" ] || {
    _err "Patch-lab profile does not exist: $file"
    return 1
  }
  _aap_demo_patch_lab_profile_safe "$file" || {
    _err "Patch-lab profile has an invalid schema, a plaintext secret-like field, or an invalid Vault reference"
    return 1
  }
  platform=$(jq -r '.platform' "$file")
  _aap_demo_patch_lab_platform_valid "$platform" || {
    _err "Unsupported patch-lab platform: $platform"
    return 1
  }
  authority=$(jq -r '.update_authority.kind // empty' "$file")
  _aap_demo_patch_lab_authority_valid "$platform" "$authority" || {
    _err "Unsupported update authority '$authority' for $platform"
    return 1
  }
  problems=$(jq -r '
    def unresolved: . == null or . == "" or (type == "string" and test("REPLACE_(ME|WITH)"));
    [
      (if (.name | unresolved) then "name" else empty end),
      (if (.inventory_ref | unresolved) then "inventory_ref" else empty end),
      (if (.credential_ref | unresolved) then "credential_ref" else empty end),
      (if (.update_authority.kind | unresolved) then "update_authority.kind" else empty end),
      (if .approvals.content_source_reviewed != true then "approvals.content_source_reviewed" else empty end),
      (if .approvals.maintenance_window_approved != true then "approvals.maintenance_window_approved" else empty end)
    ] | .[]
  ' "$file") || return 1
  if [ "$platform" = windows ] && [ "$authority" = wsus ]; then
    wsus_url=$(jq -r '.update_authority.wsus_url // empty' "$file")
    case "$wsus_url" in
      https://*) ;;
      *)
        [ -z "$problems" ] || problems+=$'\n'
        problems+="update_authority.wsus_url (must use https://)"
        ;;
    esac
  fi
  if [ "$authority" = satellite-custom-rpm ]; then
    repository_baseurl=$(jq -r '.update_authority.repository_baseurl // empty' "$file")
    case "$repository_baseurl" in
      https://*) ;;
      *)
        [ -z "$problems" ] || problems+=$'\n'
        problems+="update_authority.repository_baseurl (must use https://)"
        ;;
    esac
  fi
  if [ "$platform" = rhel-leapp ]; then
    leapp_problems=$(jq -r '
      def major: type == "number" and floor == . and . >= 7 and . <= 10;
      def unresolved: . == null or . == "" or (type == "string" and test("REPLACE_(ME|WITH)"));
      [
        (if (.leapp | type) != "object" then "leapp" else empty end),
        (if (.leapp.mode != "next-major" and .leapp.mode != "latest-supported") then "leapp.mode (next-major or latest-supported)" else empty end),
        (if (.leapp.source_major | major | not) then "leapp.source_major (7 through 10)" else empty end),
        (if (.leapp.target_major | major | not) then "leapp.target_major (7 through 10)" else empty end),
        (if ((.leapp.target_major // 0) != ((.leapp.source_major // 0) + 1)) then "leapp.target_major must be exactly one major release after leapp.source_major" else empty end),
        (if (.leapp.target_release | type != "string" or test("^[0-9]+\\.[0-9]+$") | not) then "leapp.target_release (exact supported release, for example 9.10)" else empty end),
        (if .leapp.preupgrade_report_reviewed != true then "leapp.preupgrade_report_reviewed" else empty end),
        (if .leapp.inhibitors_resolved != true then "leapp.inhibitors_resolved" else empty end),
        (if .leapp.answerfile_reviewed != true then "leapp.answerfile_reviewed" else empty end),
        (if .leapp.backup_verified != true then "leapp.backup_verified" else empty end),
        (if (.leapp.recovery_method != "snapshot" and .leapp.recovery_method != "backup-restore" and .leapp.recovery_method != "bare-metal-recovery") then "leapp.recovery_method (snapshot, backup-restore, or bare-metal-recovery)" else empty end),
        (if (.leapp.recovery_evidence_ref | unresolved) then "leapp.recovery_evidence_ref" else empty end),
        (if .leapp.recovery_restore_tested != true then "leapp.recovery_restore_tested" else empty end),
        (if (.leapp.rollback_plan_ref | unresolved) then "leapp.rollback_plan_ref" else empty end),
        (if (.leapp.application_validation_plan_ref | unresolved) then "leapp.application_validation_plan_ref" else empty end),
        (if (.leapp.compliance_baseline_ref | unresolved) then "leapp.compliance_baseline_ref" else empty end),
        (if (.leapp.change_reference | unresolved) then "leapp.change_reference" else empty end)
      ] | .[]
    ' "$file") || return 1
    if [ -n "$leapp_problems" ]; then
      [ -z "$problems" ] || problems+=$'\n'
      problems+="$leapp_problems"
    fi
  fi
  if [ -n "$problems" ]; then
    _err "Patch-lab profile is incomplete; resolve these non-secret fields before an explicit prepare workflow:"
    while IFS= read -r problem; do
      printf '  - %s\n' "$problem" >&2
    done <<<"$problems"
    return 1
  fi
  printf 'PASS: %s patch-lab profile is complete and contains references only: %s\n' "$platform" "$file"
}

_aap_demo_patch_lab_requirements() {
  local platform="$1"
  _aap_demo_patch_lab_platform_valid "$platform" || {
    _err "Platform must be one of: rhel-leapp, windows, oracle-linux, ubuntu, suse"
    return 1
  }
  cat <<EOF
$(_aap_demo_patch_lab_title "$platform") patch-lab requirements

Common: a disposable or customer-approved inventory; a least-privilege AAP
credential referenced from the encrypted Vault; a maintenance window; an
approved rollback/reboot plan; and a vendor-supported content authority. Keep
the dashboard and management paths private. Do not put a secret in a profile,
survey, Git repository, or dashboard field.
EOF
  case "$platform" in
    rhel-leapp)
      cat <<'EOF'
RHEL Leapp: use only an entitled RHEL host on a currently supported consecutive
path (7→8, 8→9, or 9→10). Supply the exact target minor release confirmed by
the current Red Hat support matrix. Run and review `leapp preupgrade`; resolve
every inhibitor; review every answerfile response; verify a tested recovery
method (snapshot, backup/restore, or bare-metal recovery), rollback plan,
application-validation plan, and compliance baseline; then approve one host at
a time. A target such as RHEL 10 from RHEL 8 requires separately approved 8→9
and 9→10 hops.

For Satellite, use the supported Leapp plugin, lifecycle environments, content
views, activation keys, remote-execution SSH trust, and host prerequisites.
Do not create a custom RPM repository or bypass repository/signature policy.
EOF
      ;;
    windows)
      cat <<'EOF'
Windows: use AAP PSRP over TLS with a trusted CA. Microsoft Update is the
default content authority. An existing, customer-managed WSUS endpoint is an
optional policy-controlled authority; provide its HTTPS URL and trust chain.
Satellite can catalog approved Windows artifacts but is not a WSUS replacement.
EOF
      ;;
    oracle-linux)
      cat <<'EOF'
Oracle Linux: use an approved Oracle Linux Yum source, or opt into experimental
Satellite custom-RPM relay mode. Preserve GPG checking and pin the OS release.
EOF
      ;;
    ubuntu)
      cat <<'EOF'
Ubuntu: use an approved APT mirror or Canonical Landscape. Satellite may catalog
artifacts but is not an APT repository authority; preserve archive signing.
EOF
      ;;
    suse)
      cat <<'EOF'
SUSE: use SCC/RMT or SUSE Manager. Experimental Satellite custom-RPM relay mode
requires customer-provided repository metadata and signing; use zypper patch.
EOF
      ;;
  esac
}

_aap_demo_patch_lab_plan() {
  local platform="$1"
  _aap_demo_patch_lab_requirements "$platform" || return 1
  cat <<EOF

PLAN ONLY: no update authority, server, VM, AAP credential, inventory, or
target was changed. Create a 0600 reference-only plan with:
  aap-demo patch-lab profile init $platform ~/.aap-demo/patch-labs/$platform.json
Then review it and run:
  aap-demo patch-lab profile validate ~/.aap-demo/patch-labs/$platform.json
EOF
}

_aap_demo_patch_lab_satellite_ready() {
  local file="$1" problems
  problems=$(jq -r '
    def unresolved: . == null or . == "" or (type == "string" and test("REPLACE_(ME|WITH)"));
    [
      (if .satellite.enabled != true then "satellite.enabled (set true only after review)" else empty end),
      (if (.satellite.organization | unresolved) then "satellite.organization" else empty end),
      (if (.satellite.location | unresolved) then "satellite.location" else empty end),
      (if (.satellite.product | unresolved) then "satellite.product" else empty end),
      (if (.satellite.repository | unresolved) then "satellite.repository" else empty end)
    ] | .[]
  ' "$file") || return 1
  if [ -n "$problems" ]; then
    _err "Satellite catalog preparation is not enabled or complete:"
    while IFS= read -r problem; do
      printf '  - %s\n' "$problem" >&2
    done <<<"$problems"
    return 1
  fi
}

_aap_demo_patch_lab_prepare() {
  local file="$1" builder
  _aap_demo_patch_lab_profile_validate "$file" || return 1
  _aap_demo_patch_lab_satellite_ready "$file" || return 1
  [ "${PATCH_LAB_APPLY:-false}" = true ] || {
    _err "Refusing to change Satellite without --apply. Review the profile, then run: aap-demo patch-lab prepare $file --apply"
    return 2
  }
  builder="${AAP_DEMO_PATCH_LAB_BUILDER:-${_AAP_DEMO_PATCH_LAB_ROOT}/satellite-lab/build-and-configure.sh}"
  [ -x "$builder" ] || {
    _err "Satellite platform-content reconciler is not executable: $builder"
    return 1
  }
  "$builder" --platform-content "$file"
}

cmd_patch_lab() {
  local action="${1:-list}" platform="${2:-}" file="${3:-}" force="${4:-}"
  case "$action" in
    help | --help | -h) _aap_demo_patch_lab_usage ;;
    list)
      printf '%s\n' 'Available opt-in patch labs: rhel-leapp, windows, oracle-linux, ubuntu, suse'
      printf '%s\n' 'Use: aap-demo patch-lab plan PLATFORM'
      ;;
    requirements)
      [ -n "$platform" ] || {
        _aap_demo_patch_lab_usage >&2
        return 2
      }
      _aap_demo_patch_lab_requirements "$platform"
      ;;
    profile)
      case "$platform" in
        init)
          platform="$file"
          file="${4:-}"
          force="${5:-}"
          _aap_demo_patch_lab_platform_valid "$platform" && [ -n "$file" ] || {
            _aap_demo_patch_lab_usage >&2
            return 2
          }
          if [ -e "$file" ] && [ "$force" != --force ]; then
            _err "Refusing to overwrite patch-lab profile: $file (use --force after review)"
            return 1
          fi
          umask 077
          mkdir -p "$(dirname "$file")" || return 1
          _aap_demo_patch_lab_template "$platform" >"$file" || return 1
          chmod 600 "$file"
          printf 'Created local-only %s patch-lab profile: %s\n' "$platform" "$file"
          printf 'Fill only non-secret values, then run: aap-demo patch-lab profile validate %s\n' "$file"
          ;;
        validate)
          [ -n "$file" ] || {
            _aap_demo_patch_lab_usage >&2
            return 2
          }
          _aap_demo_patch_lab_profile_validate "$file"
          ;;
        *)
          _aap_demo_patch_lab_usage >&2
          return 2
          ;;
      esac
      ;;
    plan)
      [ -n "$platform" ] || {
        _aap_demo_patch_lab_usage >&2
        return 2
      }
      _aap_demo_patch_lab_plan "$platform"
      ;;
    prepare)
      file="$platform"
      [ -n "$file" ] || {
        _aap_demo_patch_lab_usage >&2
        return 2
      }
      _aap_demo_patch_lab_prepare "$file"
      ;;
    *)
      _aap_demo_patch_lab_usage >&2
      return 2
      ;;
  esac
}
