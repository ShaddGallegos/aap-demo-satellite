#!/usr/bin/env bash
# Provider-neutral environment blueprints.  A blueprint is a non-secret,
# reviewable description of a demo/platform intent; it is never an imperative
# credential or provider configuration.

if [ -n "${_AAP_DEMO_ENVIRONMENT_BLUEPRINT_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_ENVIRONMENT_BLUEPRINT_LOADED=1

_aap_demo_environment_usage() {
  cat <<'EOF'
Usage:
  aap-demo environment profiles
  aap-demo environment init PROFILE FILE [--force]
  aap-demo environment validate FILE
  aap-demo environment plan FILE
  aap-demo environment verify FILE

Profiles: local-lightwell, governed-platform

Environment blueprints are local-only, reviewable JSON. They contain intent,
ownership, approval references, and Vault key references; they never contain
credential values. `plan` and `verify` do not contact a cluster, provider, or
external service, and `apply` is deliberately not implemented.

See: docs/environment-blueprints.md
EOF
}

_aap_demo_environment_public_addon() {
  local addon="$1"
  [[ " ${AVAILABLE_ADDONS:-} " == *" $addon "* ]]
}

_aap_demo_environment_template() {
  local profile="$1"
  case "$profile" in
    local-lightwell)
      jq -n '
        {
          schema_version: 1,
          name: "local-lightwell-sno",
          description: "Approved local Lightwell learning environment",
          provider: {kind: "local"},
          cluster: {preset: "openshift", ownership: "aap-demo"},
          intent: {
            create_profile: "lightwell",
            optional_addons: ["openshift-delivery", "openshift-security", "openshift-quay", "openshift-acm"]
          },
          ownership: {
            customer_id: "REPLACE_ME",
            operator: "REPLACE_ME",
            approval_contact: "REPLACE_ME",
            cost_center: "REPLACE_ME"
          },
          credential_refs: {
            redhat_pull_secret_ref: "aap_demo.redhat.pull_secret",
            redhat_account_ref: "aap_demo.redhat.account_number"
          },
          governance: {
            change_approval_required: true,
            external_actions_allowed: false,
            evidence_retention: "redacted-local"
          },
          lifecycle: {teardown: "operator-approved", data_classification: "disposable-lab"}
        }
      '
      ;;
    governed-platform)
      jq -n '
        {
          schema_version: 1,
          name: "governed-platform-sno",
          description: "Local platform foundation for supply-chain, observability, and self-service demonstrations",
          provider: {kind: "local"},
          cluster: {preset: "openshift", ownership: "aap-demo"},
          intent: {
            create_profile: "ansible",
            optional_addons: ["openshift-delivery", "openshift-security", "openshift-quay", "openshift-acm", "opa", "keycloak"]
          },
          ownership: {
            customer_id: "REPLACE_ME",
            operator: "REPLACE_ME",
            approval_contact: "REPLACE_ME",
            cost_center: "REPLACE_ME"
          },
          credential_refs: {redhat_pull_secret_ref: "aap_demo.redhat.pull_secret"},
          governance: {
            change_approval_required: true,
            external_actions_allowed: false,
            evidence_retention: "redacted-local"
          },
          lifecycle: {teardown: "operator-approved", data_classification: "disposable-lab"}
        }
      '
      ;;
    *)
      _err "Unknown environment profile: $profile"
      _aap_demo_environment_usage >&2
      return 2
      ;;
  esac
}

_aap_demo_environment_unresolved() {
  jq -r '
    def unresolved: . == null or . == "" or (type == "string" and test("REPLACE_(ME|WITH)"));
    [
      ["name"], ["description"], ["ownership", "customer_id"],
      ["ownership", "operator"], ["ownership", "approval_contact"],
      ["ownership", "cost_center"], ["lifecycle", "teardown"],
      ["lifecycle", "data_classification"]
    ][] as $path | getpath($path) as $value |
    if $value | unresolved then $path | join(".") else empty end
  ' "$1"
}

_aap_demo_environment_safe() {
  jq -e '
    def credential_key:
      test("(^|_)(password|secret|token|access_?key|private_?key)($|_)"; "i") and
      ((endswith("_ref") or endswith("_refs")) | not);
    type == "object" and .schema_version == 1 and
    (.name | type == "string" and length > 0) and
    (.description | type == "string" and length > 0) and
    (.provider.kind == "local") and
    (.cluster.preset == "openshift" or .cluster.preset == "microshift") and
    (.cluster.ownership == "aap-demo") and
    (.intent.create_profile | IN("ansible", "satellite", "lightspeed", "lightwell")) and
    (.intent.optional_addons | type == "array" and all(.[]; type == "string")) and
    (.ownership | type == "object") and
    (.credential_refs | type == "object" and all(.[]; type == "string" and test("^(aap_demo\\.|external:)"))) and
    (.governance.change_approval_required == true) and
    (.governance.external_actions_allowed == false) and
    (.governance.evidence_retention == "redacted-local") and
    (.lifecycle | type == "object") and
    ([paths(scalars) as $path | $path[-1] | tostring | select(credential_key)] | length == 0)
  ' "$1" >/dev/null
}

_aap_demo_environment_validate() {
  local file="$1" problems addon
  [ -f "$file" ] || {
    _err "Environment blueprint does not exist: $file"
    return 1
  }
  if ! _aap_demo_environment_safe "$file"; then
    _err "Environment blueprint has an invalid schema, unsafe provider/action setting, plaintext secret-like field, or invalid credential reference"
    return 1
  fi
  problems=$(_aap_demo_environment_unresolved "$file") || return 1
  if [ -n "$problems" ]; then
    _err "Environment blueprint is incomplete; resolve these fields before planning:"
    sed 's/^/  - /' <<<"$problems" >&2
    return 1
  fi
  while IFS= read -r addon; do
    _aap_demo_environment_public_addon "$addon" || {
      _err "Environment blueprint references an unavailable public addon: $addon"
      return 1
    }
  done < <(jq -r '.intent.optional_addons[]' "$file")
  printf 'PASS: environment blueprint is complete, local-only, and contains only credential references: %s\n' "$file"
}

_aap_demo_environment_plan() {
  local file="$1" profile preset addon
  _aap_demo_environment_validate "$file" || return 1
  profile=$(jq -r '.intent.create_profile' "$file")
  preset=$(jq -r '.cluster.preset' "$file")
  printf 'ENVIRONMENT PLAN ONLY: no cluster, provider, credential, vendor, or ticket action was run.\n\n'
  printf 'Name:             %s\n' "$(jq -r '.name' "$file")"
  printf 'Owner:            %s\n' "$(jq -r '.ownership.operator' "$file")"
  printf 'Approval contact: %s\n' "$(jq -r '.ownership.approval_contact' "$file")"
  printf 'Target:           local %s\n' "$preset"
  printf 'Foundation:       aap-demo create --%s --%s\n' "$profile" "$([ "$preset" = openshift ] && printf sno || printf microshift)"
  printf 'Governance:       human approval required; external actions disabled; redacted-local evidence\n'
  printf 'Optional add-ons:\n'
  while IFS= read -r addon; do
    printf '  - aap-demo enable %s\n' "$addon"
  done < <(jq -r '.intent.optional_addons[]' "$file")
  printf '\nRun each optional add-on only after reviewing its documented prerequisites and ownership boundary.\n'
}

_aap_demo_environment_verify() {
  local file="$1"
  _aap_demo_environment_validate "$file" || return 1
  printf 'PASS: blueprint verification completed without contacting live infrastructure.\n'
  printf 'NEXT: run `aap-demo environment plan %s`, review it with the named approver, then use the listed commands in an interactive terminal.\n' "$file"
}

cmd_environment() {
  local action="${1:-profiles}" profile file force
  case "$action" in
    help | --help | -h) _aap_demo_environment_usage ;;
    profiles) printf '%s\n' 'local-lightwell' 'governed-platform' ;;
    init)
      profile="${2:-}"
      file="${3:-}"
      force="${4:-}"
      [ -n "$profile" ] && [ -n "$file" ] || {
        _aap_demo_environment_usage >&2
        return 2
      }
      if [ -e "$file" ] && [ "$force" != "--force" ]; then
        _err "Refusing to overwrite environment blueprint: $file (use --force after review)"
        return 1
      fi
      mkdir -p "$(dirname "$file")" || return 1
      umask 077
      _aap_demo_environment_template "$profile" >"$file" || return 1
      chmod 600 "$file"
      printf 'Created local-only %s environment blueprint: %s\n' "$profile" "$file"
      printf 'Fill only non-secret ownership values, then run: aap-demo environment validate %s\n' "$file"
      ;;
    validate)
      [ -n "${2:-}" ] || {
        _aap_demo_environment_usage >&2
        return 2
      }
      _aap_demo_environment_validate "$2"
      ;;
    plan)
      [ -n "${2:-}" ] || {
        _aap_demo_environment_usage >&2
        return 2
      }
      _aap_demo_environment_plan "$2"
      ;;
    verify)
      [ -n "${2:-}" ] || {
        _aap_demo_environment_usage >&2
        return 2
      }
      _aap_demo_environment_verify "$2"
      ;;
    *)
      _aap_demo_environment_usage >&2
      return 2
      ;;
  esac
}
