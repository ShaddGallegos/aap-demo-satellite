#!/usr/bin/env bash

APD_SATELLITE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../includes/fleet-access.sh
source "${APD_SATELLITE_DIR}/../../includes/fleet-access.sh"
# shellcheck source=../../includes/lab-ssh.sh
source "${APD_SATELLITE_DIR}/../../includes/lab-ssh.sh"

apd_satellite_is_lab() {
  [ "${SATELLITE_URL:-https://${SATELLITE_LAB_HOST:-satellite.demo.lab}}" = \
    "https://${SATELLITE_LAB_HOST:-satellite.demo.lab}" ]
}

apd_satellite_api() {
  local password="${SATELLITE_PASSWORD:-}"
  if [ -z "$password" ]; then
    password=$(aap_demo_vault_get aap_demo.satellite.admin_password) || return 1
  fi
  [ -n "$password" ] || {
    echo "ERROR: Satellite password is missing" >&2
    return 1
  }
  curl -fsS --connect-timeout 10 --max-time 60 \
    -u "${SATELLITE_USERNAME:-admin}:${password}" \
    "${SATELLITE_URL:-https://${SATELLITE_LAB_HOST:-satellite.demo.lab}}$1"
}

apd_discover_satellite_lab() {
  local response
  response=$(apd_satellite_api "/katello/api/content_views?per_page=1000") || return 1
  APD_SATELLITE_LAB=$(jq -ce --arg org "${SAT_ORG:-}" '
    if .subtotal > (.results | length) then error("Satellite content-view discovery is incomplete") else . end
    | [.results[] | select((.name == "RHEL9" or .name == "RHEL10")
        and (.repository_ids | length > 0) and .version_count > 0)
        | select($org == "" or .organization.name == $org)]
    | group_by(.organization_id)
    | map(select(any(.[]; .name == "RHEL9")))
    # The local lab content reconciler owns Default Organization. Older lab
    # iterations may leave an additional published view behind, so prefer the
    # owned local profile rather than forcing an unattended full-demo to stop.
    # SAT_ORG remains an exact explicit override for a deliberately different
    # organization; two non-default candidates remain ambiguous and are never
    # chosen arbitrarily.
    | (map(select(.[0].organization.name == "Default Organization"))) as $local_lab
    | if length == 1 then .[0]
      elif $org == "" and ($local_lab | length) == 1 then $local_lab[0]
      else error("Expected one published RHEL9 content organization; set SAT_ORG to one of: "
        + (map(.[0].organization.name) | unique | join(", ")))
      end
    | if any(.[]; .name == "RHEL9") | not then error("Published RHEL9 content is required for Fleet") else . end
    | {organization: .[0].organization,
       content_views: map({name, latest_version}),
       environments: ["DEV", "TEST", "PROD"]}
  ' <<<"$response") || {
    echo "ERROR: Cannot select a unique published Satellite lab content profile; configure content or set SAT_ORG." >&2
    return 1
  }
}

apd_satellite_template() {
  local encoded org_id project_id="${2:-}" fallback_project_id="${3:-}" endpoint response count
  encoded=$(jq -rn --arg name "$1" '$name | @uri')
  if [ -n "$project_id" ]; then
    endpoint="${AAP_API}/job_templates/?name=${encoded}&project=${project_id}"
  else
    org_id=$(apd_apd_org_id) || return 1
    endpoint="${AAP_API}/job_templates/?name=${encoded}&organization=${org_id}"
  fi
  response=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" "$endpoint") || return 1
  count=$(jq -er 'if (.count | type) == "number" and .count >= 0 then .count
    else error("AAP returned an invalid template count") end' <<<"$response") || return 1

  # The APD import owns these templates in its SCM project.  Two templates
  # are deliberately redirected to the retained bootstrap project below so
  # their local overlay playbooks remain available after project sync.  On a
  # repeat run, look in the canonical project first and then that known local
  # home; never select an arbitrary template by name.
  if [ "$count" -eq 0 ] && [ -n "$project_id" ] \
    && [ -n "$fallback_project_id" ] && [ "$fallback_project_id" != "$project_id" ]; then
    project_id="$fallback_project_id"
    endpoint="${AAP_API}/job_templates/?name=${encoded}&project=${project_id}"
    response=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" "$endpoint") || return 1
  fi

  jq -ce --arg name "$1" --arg project "${project_id:-organization}" '
    if .count == 1 then .results[0]
    else error("Expected exactly one APD Satellite template: " + $name + " in " + $project)
    end
  ' <<<"$response"
}

apd_satellite_overlay_repository() {
  if [ -n "${APD_SATELLITE_OVERLAY_REPOSITORY:-}" ]; then
    printf '%s\n' "$APD_SATELLITE_OVERLAY_REPOSITORY"
    return 0
  fi
  git -C "${APD_SATELLITE_DIR}/../.." remote get-url origin 2>/dev/null
}

apd_satellite_overlay_ref() {
  if [ -n "${APD_SATELLITE_OVERLAY_REF:-}" ]; then
    printf '%s\n' "$APD_SATELLITE_OVERLAY_REF"
    return 0
  fi
  git -C "${APD_SATELLITE_DIR}/../.." branch --show-current 2>/dev/null
}

apd_satellite_controller_detail() {
  # Controller returns useful validation details in several shapes. Keep this
  # single-line and redact URL userinfo or obvious key/value credentials before
  # it reaches a terminal, journal, or the local notification capture.
  jq -r '
    def readable:
      if type == "string" then .
      elif type == "array" then map(readable) | join(", ")
      elif type == "object" then to_entries
        | map("\(.key): \(.value | readable)") | join("; ")
      else "" end;
    (.detail // .error // .errors // .non_field_errors // .message // "") | readable
  ' 2>/dev/null | tr '\n' ' ' \
    | sed -E 's#(https?://)[^/@[:space:]]+@#\1[redacted]@#g; s#([Pp]assword|[Tt]oken|[Ss]ecret)[^[:space:],;]*#\1=[redacted]#g' \
    | cut -c1-500
}

apd_satellite_active_overlay_update() {
  local project_id="$1" response
  response=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/project_updates/?project=${project_id}&order_by=-id&page_size=20") || return 75
  jq -er '[.results[]? | select(.status == "pending" or .status == "waiting" or .status == "running")
    | .id] | first // empty' <<<"$response"
}

apd_satellite_overlay_sync_is_transient_failure() {
  local update_id="$1" response content
  response=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/project_updates/${update_id}/stdout/?format=json" 2>/dev/null) || return 1
  content=$(jq -r '.content // empty' <<<"$response" 2>/dev/null) || return 1
  # A controller project update can fail while the cluster's upstream DNS is
  # still recovering after CRC/OpenShift starts. A fresh SCM update is safe:
  # this project is owned, clean-on-update, and contains no credentials.
  printf '%s' "$content" | grep -Eqi \
    'could not resolve host|temporary failure in name resolution|name or service not known|dns.*(fail|error)'
}

apd_wait_for_project_update() {
  local update_id="$1" attempt response status detail
  for attempt in $(seq 1 120); do
    response=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      "${AAP_API}/project_updates/${update_id}/") || {
      echo "WARNING: Controller was temporarily unavailable while checking Satellite overlay sync ${update_id}." >&2
      return 75
    }
    status=$(jq -er '.status // empty' <<<"$response") || {
      echo "ERROR: Controller returned an invalid status for Satellite overlay sync ${update_id}." >&2
      return 1
    }
    case "$status" in
      successful) return 0 ;;
      failed | error | canceled)
        echo "ERROR: Satellite overlay project sync ${update_id} ended as ${status}." >&2
        detail=$(apd_satellite_controller_detail <<<"$response")
        [ -z "$detail" ] || echo "  Controller detail: ${detail}" >&2
        if apd_satellite_overlay_sync_is_transient_failure "$update_id"; then
          echo "WARNING: Satellite overlay sync ${update_id} encountered a temporary DNS failure; a fresh owned sync will be retried." >&2
          return 75
        fi
        return 1
        ;;
    esac
    sleep 2
  done
  echo "ERROR: Timed out waiting for Satellite overlay project sync ${update_id}." >&2
  return 1
}

apd_ensure_satellite_overlay_project() {
  local requested_org_id="${1:-}" managed_project_name="${2:-AAP Demo Satellite Overlay}"
  local org_id repository ref response create_response project_id update_id payload detail active_update active_rc encoded_name
  if [ -n "$requested_org_id" ]; then
    org_id="$requested_org_id"
  else
    org_id=$(apd_apd_org_id) || return 1
  fi
  repository=$(apd_satellite_overlay_repository) || {
    echo "ERROR: Cannot determine a managed repository for Satellite overlay playbooks." >&2
    return 1
  }
  ref=$(apd_satellite_overlay_ref) || {
    echo "ERROR: Cannot determine the current Satellite overlay revision." >&2
    return 1
  }
  case "$repository" in
    https://*@*)
      echo "ERROR: Satellite overlay repository must not contain URL userinfo or credentials." >&2
      return 2
      ;;
    https://*) ;;
    *)
      echo "ERROR: Satellite overlay repository must be a verified HTTPS Git URL." >&2
      return 2
      ;;
  esac
  case "$ref" in
    '' | *[!A-Za-z0-9._/-]*)
      echo "ERROR: Satellite overlay ref contains unsupported characters." >&2
      return 2
      ;;
  esac

  encoded_name=$(jq -rn --arg name "$managed_project_name" '$name | @uri') || return 1
  response=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/projects/?name=${encoded_name}&organization=${org_id}") || {
    echo "WARNING: Controller was temporarily unavailable while locating the managed Satellite overlay project." >&2
    return 75
  }
  project_id=$(jq -er 'if .count == 1 then .results[0].id elif .count == 0 then "" else error("duplicate Satellite overlay projects") end' <<<"$response") || {
    echo "ERROR: Controller returned an invalid managed Satellite overlay project response." >&2
    return 1
  }
  payload=$(jq -cn --arg name "$managed_project_name" --arg repo "$repository" \
    --arg ref "$ref" --argjson organization "$org_id" '{name:$name, organization:$organization, scm_type:"git", scm_url:$repo, scm_branch:$ref, scm_clean:true, scm_update_on_launch:true, scm_delete_on_update:true}') || return 1

  # A prior invocation can have created the project and launched its SCM
  # update before the caller was interrupted. Wait for that owned update
  # instead of issuing a competing PATCH or update request.
  if [ -n "$project_id" ]; then
    if active_update=$(apd_satellite_active_overlay_update "$project_id"); then
      echo "  Reusing active managed Satellite overlay sync (id: ${active_update})"
      apd_wait_for_project_update "$active_update" || return $?
      APD_SATELLITE_OVERLAY_PROJECT_ID="$project_id"
      export APD_SATELLITE_OVERLAY_PROJECT_ID
      return 0
    else
      active_rc=$?
      [ "$active_rc" -eq 75 ] && return 75
    fi
  fi

  if [ -z "$project_id" ]; then
    create_response=$(curl -sSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
      -H 'Content-Type: application/json' -d "$payload" "${AAP_API}/projects/") || {
      echo "WARNING: Controller was temporarily unavailable while creating the managed Satellite overlay project." >&2
      return 75
    }
    project_id=$(jq -r '.id // empty' <<<"$create_response" 2>/dev/null || true)
    if [ -z "$project_id" ]; then
      # A competing retained run can win the create race. Re-read the exact
      # owned project once so a repeat invocation converges instead of failing.
      response=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
        "${AAP_API}/projects/?name=${encoded_name}&organization=${org_id}") || {
        echo "WARNING: Controller was temporarily unavailable while reconciling the managed Satellite overlay project." >&2
        return 75
      }
      project_id=$(jq -er 'if .count == 1 then .results[0].id elif .count == 0 then "" else error("duplicate Satellite overlay projects") end' <<<"$response") || {
        echo "ERROR: Controller returned an invalid managed Satellite overlay project response." >&2
        return 1
      }
      if [ -z "$project_id" ]; then
        detail=$(apd_satellite_controller_detail <<<"$create_response")
        echo "ERROR: Controller did not create the managed Satellite overlay project." >&2
        [ -z "$detail" ] || echo "  Controller detail: ${detail}" >&2
        return 1
      fi
      echo "  ✓ Reused concurrently created Satellite overlay project (id: ${project_id})"
    else
      echo "  ✓ Created managed Satellite overlay project (id: ${project_id})"
    fi
  else
    response=$(curl -sSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
      -H 'Content-Type: application/json' -d "$payload" "${AAP_API}/projects/${project_id}/") || {
      echo "WARNING: Controller was temporarily unavailable while reconciling the managed Satellite overlay project." >&2
      return 75
    }
    if ! jq -e '.id' >/dev/null <<<"$response"; then
      detail=$(apd_satellite_controller_detail <<<"$response")
      echo "ERROR: Controller rejected the managed Satellite overlay project update." >&2
      [ -z "$detail" ] || echo "  Controller detail: ${detail}" >&2
      return 1
    fi
    echo "  ✓ Reconciled managed Satellite overlay project (id: ${project_id})"
  fi

  response=$(curl -sSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
    "${AAP_API}/projects/${project_id}/update/") || {
    echo "WARNING: Controller was temporarily unavailable while starting Satellite overlay sync." >&2
    return 75
  }
  update_id=$(jq -r '.id // empty' <<<"$response" 2>/dev/null || true)
  if [ -z "$update_id" ]; then
    # Controller returns a validation response when an update was launched by
    # another caller between our active-update check and this request. Reuse it.
    if active_update=$(apd_satellite_active_overlay_update "$project_id"); then
      update_id="$active_update"
      echo "  Reusing active managed Satellite overlay sync (id: ${update_id})"
    else
      active_rc=$?
      [ "$active_rc" -eq 75 ] && return 75
      detail=$(apd_satellite_controller_detail <<<"$response")
      echo "ERROR: Controller did not start the managed Satellite overlay sync." >&2
      [ -z "$detail" ] || echo "  Controller detail: ${detail}" >&2
      return 1
    fi
  fi
  echo "  Synchronizing managed Satellite overlay project..."
  apd_wait_for_project_update "$update_id" || return $?
  APD_SATELLITE_OVERLAY_PROJECT_ID="$project_id"
  export APD_SATELLITE_OVERLAY_PROJECT_ID
}

apd_ensure_satellite_installer_project() {
  local overlay_project_id="${APD_SATELLITE_OVERLAY_PROJECT_ID:-}" installer_project_id
  [ -n "${DEFAULT_ORG_ID:-}" ] || {
    echo "ERROR: Cannot resolve the Default organization for the Satellite installer project." >&2
    return 1
  }
  apd_ensure_satellite_overlay_project "$DEFAULT_ORG_ID" "AAP Demo Satellite Installer Overlay" || return $?
  installer_project_id="$APD_SATELLITE_OVERLAY_PROJECT_ID"
  APD_SATELLITE_INSTALLER_PROJECT_ID="$installer_project_id"
  export APD_SATELLITE_INSTALLER_PROJECT_ID
  APD_SATELLITE_OVERLAY_PROJECT_ID="$overlay_project_id"
  export APD_SATELLITE_OVERLAY_PROJECT_ID
  echo "  ✓ Reconciled Default-org installer overlay project (id: ${installer_project_id})"
}

apd_stage_satellite_lab_playbooks() {
  local org_id attempt rc attempts="${APD_SATELLITE_STAGE_ATTEMPTS:-12}"
  local delay="${APD_SATELLITE_STAGE_RETRY_SECONDS:-10}"
  case "$attempts" in '' | *[!0-9]* | 0 | [1-9][0-9][0-9]*) return 1 ;; esac
  case "$delay" in '' | *[!0-9]*) return 1 ;; esac
  org_id=$(apd_apd_org_id) || return 1
  for attempt in $(seq 1 "$attempts"); do
    if APD_SATELLITE_PROJECT_ID=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      "${AAP_API}/projects/?name=Ansible%20Product%20Demos&organization=${org_id}" \
      | jq -er 'if .count == 1 then .results[0].id else error("Expected one APD project") end'); then
      rc=0
    else
      rc=$?
      echo "WARNING: Controller is still reconciling the Ansible Product Demos project." >&2
      rc=75
    fi
    if [ "$rc" -eq 0 ]; then
      if apd_ensure_satellite_overlay_project; then
        return 0
      else
        rc=$?
      fi
    fi
    # A validation, repository, or completed SCM failure will not resolve by
    # repeating the same request. Only the documented temporary handoff gets
    # the bounded retry behavior.
    [ "$rc" -eq 75 ] || return "$rc"
    if [ "$attempt" -lt "$attempts" ]; then
      echo "  Waiting for the managed Satellite overlay project (${attempt}/${attempts}); retrying in ${delay}s..." >&2
      sleep "$delay"
    fi
  done
  # EX_TEMPFAIL: the caller can retry staging without changing credentials.
  return 75
}

apd_install_satellite_lab() {
  local template_id job_id
  # This marker lets the caller distinguish a failure to stage the local
  # playbooks from a later AAP job failure.  Staging is a prerequisite for
  # the managed Satellite credentials, so credential wiring must never run
  # after a staging failure.
  APD_SATELLITE_LAB_PLAYBOOKS_STAGED=false
  if apd_stage_satellite_lab_playbooks; then
    :
  else
    return $?
  fi
  # AAP requires a job template, its inventory, credential, and project to
  # belong to one organization. The local overlay itself belongs to APD so its
  # Satellite templates can remain there; create a second owned checkout in
  # Default solely for the installer job and its Default-org credential.
  apd_ensure_satellite_installer_project || return $?
  APD_SATELLITE_LAB_PLAYBOOKS_STAGED=true
  template_id=$(apd_ensure_domain_job_template satellite "$APD_SATELLITE_INSTALLER_PROJECT_ID" "$APD_EE_ID" "$APD_CRED_ID" \
    "addons/product-demo-satellite/playbooks/install-satellite-lab.yml") || return 1
  curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
    -H "Content-Type: application/json" \
    -d '{"playbook":"addons/product-demo-satellite/playbooks/install-satellite-lab.yml"}' \
    "${AAP_API}/job_templates/${template_id}/" >/dev/null || return 1
  # The base APD import may have replaced the container-group credential.
  # Refresh it immediately before the controller schedules this lab job.
  apd_reconcile_default_execution_credential || return 1
  job_id=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
    "${AAP_API}/job_templates/${template_id}/launch/" | jq -er '.id') || return 1
  apd_monitor_job "$job_id" "Satellite lab demo install" 160
}

apd_configure_satellite_lab_templates() {
  local name template payload ca views
  views=$(jq -c '[.content_views[].name]' <<<"$APD_SATELLITE_LAB")
  ca=$(curl -fsS --connect-timeout 10 \
    "https://${SATELLITE_LAB_HOST:-satellite.demo.lab}/pub/katello-server-ca.crt") || return 1
  for name in "SETUP | Satellite" "SATELLITE | Publish Content View Version" \
    "SATELLITE | Promote Content View Version" "LINUX | Register with Satellite"; do
    # The two local-overlay templates live in the retained bootstrap project.
    # On a first run they exist only in the upstream APD project, so the
    # resolver falls back there and this PATCH moves them to the bootstrap
    # project. Later APD imports recreate their upstream counterparts. Resolve
    # the bootstrap copy first on those later runs; otherwise AAP attempts to
    # move the recreated upstream template into an organization that already
    # has a template with the same name and rejects the PATCH with HTTP 400.
    # The unmodified Satellite templates remain in their canonical APD project.
    case "$name" in
      "SETUP | Satellite" | "LINUX | Register with Satellite")
        template=$(apd_satellite_template "$name" "$APD_SATELLITE_OVERLAY_PROJECT_ID" "$APD_SATELLITE_PROJECT_ID") || return 1
        ;;
      *)
        template=$(apd_satellite_template "$name" "$APD_SATELLITE_PROJECT_ID" "$APD_PROJECT_ID") || return 1
        ;;
    esac
    payload=$(jq -cn --argjson template "$template" --argjson profile "$APD_SATELLITE_LAB" \
      --argjson project "$APD_SATELLITE_PROJECT_ID" --argjson bootstrap "$APD_SATELLITE_OVERLAY_PROJECT_ID" \
      --argjson ee "$APD_EE_ID" --arg ca "$ca" '
      ($template.extra_vars | if . == "" then {} else fromjson end) as $vars
      | {extra_vars: ($vars + {organization: $profile.organization.name})}
      | if $template.name == "SETUP | Satellite" then
          . + {project: $bootstrap, execution_environment: $ee,
            playbook: "addons/product-demo-satellite/playbooks/setup-satellite-lab.yml",
            extra_vars: {satellite_organization: $profile.organization.name,
              satellite_lab_content_views: $profile.content_views,
              satellite_lab_environments: $profile.environments}}
        elif $template.name == "LINUX | Register with Satellite" then
          . + {project: $bootstrap, execution_environment: $ee,
            playbook: "addons/product-demo-satellite/playbooks/register-satellite-lab.yml",
            extra_vars: ($vars + {org_id: $profile.organization.label, env: "DEV", satellite_lab_ca_pem: $ca})}
        elif $template.name == "SATELLITE | Publish Content View Version" then
          .extra_vars += {env: "DEV", lifecycle_environment: "DEV"}
        else . end
      | .extra_vars |= tojson
    ') || return 1
    curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
      -H "Content-Type: application/json" -d "$payload" \
      "${AAP_API}/job_templates/$(jq -r '.id' <<<"$template")/" >/dev/null || return 1
    if [ "$(jq -r '.survey_enabled' <<<"$template")" = true ]; then
      local survey
      survey=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
        "${AAP_API}/job_templates/$(jq -r '.id' <<<"$template")/survey_spec/") || return 1
      survey=$(jq -c --argjson views "$views" '
        .spec |= map(
          if .variable == "content_view" then .choices = ($views | join("\n"))
          elif (.variable == "env" or .variable == "lifecycle_environment"
            or .variable == "current_lifecycle_environment") then .choices = "DEV\nTEST\nPROD"
          else . end)
      ' <<<"$survey") || return 1
      curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
        -H "Content-Type: application/json" -d "$survey" \
        "${AAP_API}/job_templates/$(jq -r '.id' <<<"$template")/survey_spec/" >/dev/null || return 1
    fi
  done
  apd_configure_satellite_scap_profile_request
  apd_configure_satellite_next_stage_requests
}

# Satellite's default content is tied to the Satellite server minor version.
# Refresh choices from Satellite at wire time so an operator can select only a
# currently imported RHEL 9 or RHEL 10 profile.  This is intentionally a
# read-only Hammer call: importing content, creating a policy, deploying a
# client, and scanning hosts are all separate approved actions.
apd_satellite_scap_profile_survey_choices() {
  local profiles
  profiles=$(lab_ssh_satellite \
    'hammer --output json scap-content-profile list --per-page all') || return 1
  jq -er '
    if type != "array" then error("Satellite returned an invalid SCAP profile list") else . end
    | map(select((."Scap Content Title" // "") | test("rhel(9|10) default content$"; "i")))
    | map(select((."Profile Id" // "") | type == "string" and length > 0))
    | sort_by(."Scap Content Title", .Title, ."Profile Id")
    | .[]
    | "[\(."Scap Content Title" | gsub("[\\r\\n]"; " "))] "
      + "\(.Title | gsub("[\\r\\n]"; " ")) — \(."Profile Id")"
  ' <<<"$profiles"
}

# A survey records an affirmative, reviewable profile choice without turning
# profile discovery into an unattended compliance deployment.  The request
# playbook is a no-change artifact: it does not create a Satellite policy,
# assign it, install the SCAP client, or scan a host.
apd_configure_satellite_scap_profile_request() {
  local org_id source request request_id payload survey choices
  org_id=$(apd_apd_org_id) || return 1
  source=$(apd_satellite_template "LINUX | Compliance Scan with Satellite" \
    "$APD_SATELLITE_PROJECT_ID" "$APD_PROJECT_ID") || return 1
  choices=$(apd_satellite_scap_profile_survey_choices) || return 1
  if [ -z "$choices" ]; then
    choices='No eligible RHEL 9 or RHEL 10 profile is currently imported — refresh trusted SCAP content, run aap-demo wire, then relaunch.'
  fi

  request=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/job_templates/?name=SATELLITE%20%7C%20SCAP%20Profile%20Selection%20Request&organization=${org_id}") || return 1
  payload=$(jq -cn --argjson source "$source" --argjson project "$APD_SATELLITE_OVERLAY_PROJECT_ID" \
    --argjson ee "$APD_EE_ID" '
      {name: "SATELLITE | SCAP Profile Selection Request",
       description: "Managed by aap-demo: records an approved RHEL9/RHEL10 SCAP profile selection. It never creates or deploys a Satellite compliance policy.",
       organization: $source.organization,
       inventory: $source.inventory,
       project: $project,
       playbook: "addons/product-demo-satellite/playbooks/scap-profile-selection-request.yml",
       execution_environment: $ee,
       job_type: "check",
       survey_enabled: true,
       ask_variables_on_launch: true,
       ask_inventory_on_launch: false,
       ask_credential_on_launch: false,
       ask_limit_on_launch: false}') || return 1
  case "$(jq -r '.count' <<<"$request")" in
    0)
      request=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
        -H "Content-Type: application/json" -d "$payload" "${AAP_API}/job_templates/") || return 1
      request_id=$(jq -er '.id' <<<"$request") || return 1
      ;;
    1)
      request_id=$(jq -er '.results[0].id' <<<"$request") || return 1
      curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
        -H "Content-Type: application/json" -d "$payload" \
        "${AAP_API}/job_templates/${request_id}/" >/dev/null || return 1
      ;;
    *)
      echo "ERROR: Expected at most one managed SCAP profile selection request template" >&2
      return 1
      ;;
  esac

  survey=$(jq -cn --arg choices "$choices" '
    {name: "SCAP Profile Selection Request",
     description: "Choose an imported RHEL 9/10 profile and record approval metadata. This request creates no policy, host assignment, client configuration, or scan.",
     spec: [
       {question_name: "Imported RHEL 9/10 SCAP profile", question_description: "Choices are refreshed from Satellite during aap-demo wire. A profile is not a compliance decision until the owner approves its scope and any tailoring.", required: true, type: "multiplechoice", variable: "satellite_scap_profile_selection", choices: $choices},
       {question_name: "Change / approval ID", question_description: "Approved change or lab reference; never enter credentials.", required: true, type: "text", variable: "satellite_scap_change_id", min: 1, max: 128},
       {question_name: "Baseline / tailoring reference", question_description: "Reference the approved baseline, tailoring review, or documented decision. This request does not upload tailoring content.", required: true, type: "text", variable: "satellite_scap_baseline_reference", min: 1, max: 512},
       {question_name: "Requested next action", question_description: "This template only records a request. Policy creation and deployment require separately reviewed work.", required: true, type: "multiplechoice", variable: "satellite_scap_requested_action", choices: "prepare policy request only — no policy, deployment, or scan", default: "prepare policy request only — no policy, deployment, or scan"},
       {question_name: "Profile choice acknowledged", question_description: "Select only after reviewing target RHEL minor compatibility, expected impact, and any tailoring requirements.", required: true, type: "multiplechoice", variable: "satellite_scap_profile_acknowledged", choices: "yes — I reviewed the profile choice and accept this request is non-deploying"}
     ]}') || return 1
  curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
    -H "Content-Type: application/json" -d "$survey" \
    "${AAP_API}/job_templates/${request_id}/survey_spec/" >/dev/null || return 1
  printf '%s\n' '  ✓ SCAP profile choices are refreshed from Satellite and require an explicit non-deploying AAP survey acknowledgement'
}

# A request survey records an exact, non-secret operator choice. It is never a
# license to invent an image, registry location, repository URL, credential, or
# trust exception: the shared playbook only records the request as job evidence.
apd_configure_satellite_nondeploying_request() {
  local name="$1" category="$2" question="$3" choices="$4" survey_kind="${5:-standard}"
  local playbook="${6:-addons/product-demo-satellite/playbooks/satellite-nondeploying-request.yml}"
  local org_id source request request_id payload survey
  case "$survey_kind" in
    standard | bootc_implementation_contract | bootc_read_only_preflight | bootc_build_design) ;;
    *)
      echo "ERROR: Unknown Satellite request survey kind '$survey_kind'" >&2
      return 2
      ;;
  esac
  org_id=$(apd_apd_org_id) || return 1
  source=$(apd_satellite_template "LINUX | Compliance Scan with Satellite" \
    "$APD_SATELLITE_PROJECT_ID" "$APD_PROJECT_ID") || return 1
  request=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/job_templates/?name=$(jq -rn --arg name "$name" '$name | @uri')&organization=${org_id}") || return 1
  payload=$(jq -cn --argjson source "$source" --argjson project "$APD_SATELLITE_OVERLAY_PROJECT_ID" \
    --argjson ee "$APD_EE_ID" --arg name "$name" --arg category "$category" --arg playbook "$playbook" '
      {name: $name,
       description: ("Managed by aap-demo: records a reviewed " + $category + " request only; it does not change Satellite or a host."),
       organization: $source.organization,
       inventory: $source.inventory,
       project: $project,
       playbook: $playbook,
       execution_environment: $ee,
       extra_vars: {satellite_request_category: $category} | tojson,
       job_type: "check",
       survey_enabled: true,
       ask_variables_on_launch: true,
       ask_inventory_on_launch: false,
       ask_credential_on_launch: false,
       ask_limit_on_launch: false}') || return 1
  case "$(jq -r '.count' <<<"$request")" in
    0)
      request=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
        -H "Content-Type: application/json" -d "$payload" "${AAP_API}/job_templates/") || return 1
      request_id=$(jq -er '.id' <<<"$request") || return 1
      ;;
    1)
      request_id=$(jq -er '.results[0].id' <<<"$request") || return 1
      curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
        -H "Content-Type: application/json" -d "$payload" \
        "${AAP_API}/job_templates/${request_id}/" >/dev/null || return 1
      ;;
    *)
      echo "ERROR: Expected at most one managed Satellite request template named '$name'" >&2
      return 1
      ;;
  esac
  case "$survey_kind" in
    standard)
      survey=$(jq -cn --arg name "$name" --arg category "$category" --arg question "$question" --arg choices "$choices" '
        {name: ($name + " controls"),
         description: ("Record the approved " + $category + " decision. This is an evidence-only request: no resource, repository, image, policy, host, or credential is changed."),
         spec: [
           {question_name: $question, question_description: "Choose only a listed, reviewable option. Free-form endpoints, credentials, and trust exceptions are deliberately not accepted.", required: true, type: "multiplechoice", variable: "satellite_request_selection", choices: $choices},
           {question_name: "Change / approval ID", question_description: "Approved change or lab reference; never enter credentials.", required: true, type: "text", variable: "satellite_request_change_id", min: 1, max: 128},
           {question_name: "Maintenance window", question_description: "Include timezone and approved time range, even though this request makes no change.", required: true, type: "text", variable: "satellite_request_maintenance_window", min: 1, max: 256},
           {question_name: "Rollback / recovery reference", question_description: "Reference approved image cleanup, rebuild, or recovery evidence.", required: true, type: "text", variable: "satellite_request_rollback_reference", min: 1, max: 512},
           {question_name: "Request acknowledged", question_description: "Selecting this records that the request is non-deploying and requires a separately reviewed implementation.", required: true, type: "multiplechoice", variable: "satellite_request_acknowledged", choices: "yes — record this request only; do not change Satellite or a host"}
         ]}') || return 1
      ;;
    bootc_implementation_contract)
      survey=$(jq -cn --arg name "$name" --arg choices "$choices" '
        {name: ($name + " implementation contract"),
         description: "Record the six owner-approved bootc implementation decisions. This is evidence only: it does not build, publish, provision, switch, roll back, or grant registry, builder, signing, or Satellite access.",
         spec: [
           {question_name: "Approved RHEL image source", question_description: "Choose an immutable RHEL 9/10 source from the reviewed manifest catalog. Free-form image references, URLs, credentials, and trust exceptions are not accepted.", required: true, type: "multiplechoice", variable: "satellite_request_selection", choices: $choices},
           {question_name: "Dedicated builder approval reference", question_description: "Record the approved builder identity or architecture-review reference only; do not enter an endpoint, credential, token, key, or command.", required: true, type: "text", variable: "satellite_bootc_builder_approval_reference", min: 1, max: 256},
           {question_name: "Destination registry / repository approval reference", question_description: "Record the approved push-only registry/repository decision reference only; do not enter a registry URL, credential, token, or pull secret.", required: true, type: "text", variable: "satellite_bootc_registry_approval_reference", min: 1, max: 256},
           {question_name: "Signing / verification authority approval reference", question_description: "Record the approved signing and verification authority reference only; do not enter a signing key, certificate, token, or verification bypass.", required: true, type: "text", variable: "satellite_bootc_signing_approval_reference", min: 1, max: 256},
           {question_name: "Retention approval reference", question_description: "Record the approved retention policy and duration reference for the image, evidence, and recovery artifact; do not enter a credential.", required: true, type: "text", variable: "satellite_bootc_retention_approval_reference", min: 1, max: 256},
           {question_name: "Rollback window / recovery approval reference", question_description: "Record the approved rollback window and recovery evidence reference. This does not authorize a switch or rollback.", required: true, type: "text", variable: "satellite_bootc_rollback_window_reference", min: 1, max: 512},
           {question_name: "Change / approval ID", question_description: "Approved change or lab reference; never enter credentials.", required: true, type: "text", variable: "satellite_request_change_id", min: 1, max: 128},
           {question_name: "Maintenance window", question_description: "Include timezone and approved time range, even though this request makes no change.", required: true, type: "text", variable: "satellite_request_maintenance_window", min: 1, max: 256},
           {question_name: "Implementation contract acknowledged", question_description: "Selecting this records that the contract is non-deploying and that a separate native AO approval is required before each later implementation stage.", required: true, type: "multiplechoice", variable: "satellite_request_acknowledged", choices: "yes — record this bootc implementation contract only; do not change Satellite or a host"}
         ]}') || return 1
      ;;
    bootc_read_only_preflight)
      survey=$(jq -cn --arg name "$name" --arg choices "$choices" '
        {name: ($name + " controls"),
         description: "Record the read-only evidence required before a separately approved bootc build design. This stage validates only bounded survey data; it does not contact a builder, registry, signing service, Satellite, or storage system and cannot build, publish, provision, switch, or roll back an image.",
         spec: [
           {question_name: "Approved immutable RHEL image source", question_description: "Choose only a reviewed RHEL 9/10 manifest with a sha256 digest. A mutable tag, free-form image reference, URL, credential, or trust exception is not accepted.", required: true, type: "multiplechoice", variable: "satellite_bootc_preflight_manifest", choices: $choices},
           {question_name: "Source signature / attestation evidence reference", question_description: "Reference the approved source-signature or provenance evidence only; do not enter a signature, certificate, token, key, endpoint, or command.", required: true, type: "text", variable: "satellite_bootc_preflight_signature_reference", min: 1, max: 256},
           {question_name: "Push-only destination repository verification reference", question_description: "Reference the approved proof that the destination is a dedicated push-only repository; do not enter a registry URL, credential, token, or pull secret.", required: true, type: "text", variable: "satellite_bootc_preflight_destination_reference", min: 1, max: 256},
           {question_name: "Satellite capability / version evidence reference", question_description: "Reference the reviewed Satellite version and bootc-capability evidence; do not enter an endpoint or credential.", required: true, type: "text", variable: "satellite_bootc_preflight_satellite_reference", min: 1, max: 256},
           {question_name: "Builder connectivity design reference", question_description: "Reference the approved, least-privilege AAP-to-builder connectivity design; this stage never tests or creates a connection.", required: true, type: "text", variable: "satellite_bootc_preflight_builder_reference", min: 1, max: 256},
           {question_name: "Storage evidence reference", question_description: "Reference the reviewed builder, registry, and Satellite storage-capacity evidence; do not enter a credential or endpoint.", required: true, type: "text", variable: "satellite_bootc_preflight_storage_reference", min: 1, max: 256},
           {question_name: "Rollback reference", question_description: "Reference the approved immutable rollback digest or recovery record. This does not authorize a switch or rollback.", required: true, type: "text", variable: "satellite_bootc_preflight_rollback_reference", min: 1, max: 512},
           {question_name: "Change / approval ID", question_description: "Approved change or lab reference; never enter credentials.", required: true, type: "text", variable: "satellite_bootc_preflight_change_id", min: 1, max: 128},
           {question_name: "Read-only preflight acknowledged", question_description: "Selecting this records that all external verification remains separately authorized and no build, publication, provision, switch, or rollback will run.", required: true, type: "multiplechoice", variable: "satellite_bootc_preflight_acknowledged", choices: "yes — record this read-only preflight evidence only; do not change Satellite or a host"}
         ]}') || return 1
      ;;
    bootc_build_design)
      survey=$(jq -cn --arg name "$name" --arg choices "$choices" '
        {name: ($name + " controls"),
         description: "Record the separately reviewed Bootc build-design inputs. This stage validates only bounded non-secret references; it never resolves a credential, creates a builder, pulls or pushes an image, signs an artifact, scans content, or changes Satellite or a host.",
         spec: [
           {question_name: "Approved immutable RHEL image source", question_description: "Choose only a reviewed RHEL 9/10 manifest with a sha256 digest. Free-form image references, URLs, credentials, and trust exceptions are not accepted.", required: true, type: "multiplechoice", variable: "satellite_bootc_build_manifest", choices: $choices},
           {question_name: "Disposable builder approval reference", question_description: "Reference the approved disposable builder and execution boundary; do not enter a builder endpoint, credential, token, key, or command.", required: true, type: "text", variable: "satellite_bootc_build_builder_reference", min: 1, max: 256},
           {question_name: "Scoped AAP registry credential object reference", question_description: "Enter only the reviewed AAP credential object name or reference. Do not enter a registry URL, username, password, token, pull secret, or credential value.", required: true, type: "text", variable: "satellite_bootc_build_registry_credential_reference", min: 1, max: 128},
           {question_name: "Registry write-authority approval reference", question_description: "Reference the approved least-privilege destination write authority; do not enter an endpoint or credential.", required: true, type: "text", variable: "satellite_bootc_build_registry_authority_reference", min: 1, max: 256},
           {question_name: "Scoped AAP signing credential object reference", question_description: "Enter only the reviewed AAP credential object name or reference. Do not enter a signing key, certificate, token, or credential value.", required: true, type: "text", variable: "satellite_bootc_build_signing_credential_reference", min: 1, max: 128},
           {question_name: "SBOM / provenance publication reference", question_description: "Reference the approved SBOM and provenance format, storage, and retention decision; do not enter an endpoint or credential.", required: true, type: "text", variable: "satellite_bootc_build_provenance_reference", min: 1, max: 256},
           {question_name: "Image scan policy reference", question_description: "Reference the approved immutable-image scan policy and disposition owner; do not enter scanner credentials or an endpoint.", required: true, type: "text", variable: "satellite_bootc_build_scan_reference", min: 1, max: 256},
           {question_name: "Artifact cleanup / retention reference", question_description: "Reference the approved artifact cleanup and retention policy; do not enter a credential or a destructive command.", required: true, type: "text", variable: "satellite_bootc_build_retention_reference", min: 1, max: 256},
           {question_name: "Change / approval ID", question_description: "Approved change or lab reference; never enter credentials.", required: true, type: "text", variable: "satellite_bootc_build_change_id", min: 1, max: 128},
           {question_name: "Build design acknowledged", question_description: "Selecting this records that this is a design-only request. A separate native AO approval and an implementation adapter are required before any build action.", required: true, type: "multiplechoice", variable: "satellite_bootc_build_acknowledged", choices: "yes — record this Bootc build design only; do not resolve credentials or build an image"}
         ]}') || return 1
      ;;
  esac
  curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
    -H "Content-Type: application/json" -d "$survey" \
    "${AAP_API}/job_templates/${request_id}/survey_spec/" >/dev/null || return 1
}

apd_configure_satellite_next_stage_requests() {
  local images image_choices bootc_choices
  images=$(lab_ssh_satellite \
    'hammer --output json compute-resource images --name "KVM-Host"') || return 1
  jq -e 'type == "array"' <<<"$images" >/dev/null || {
    echo "ERROR: Satellite returned an invalid compute image list" >&2
    return 1
  }
  image_choices=$(jq -r '
    map(.Name // .name // empty | select(type == "string" and length > 0))
    | unique | sort | .[]?
  ' <<<"$images") || return 1
  [ -n "$image_choices" ] || image_choices='No image is registered on KVM-Host — request an approved image import; PXE fallback is prohibited.'
  apd_configure_satellite_nondeploying_request \
    'SATELLITE | General Node Provisioning Request' 'general-node image provisioning' \
    'Approved Satellite image or image-import request' "$image_choices" || return 1
  bootc_choices=$(apd_satellite_bootc_manifest_survey_choices) || return 1
  [ -n "$bootc_choices" ] || bootc_choices='No approved immutable bootc manifest is registered — add one to the reviewed manifest catalog, then run aap-demo wire.'
  apd_configure_satellite_nondeploying_request \
    'SATELLITE | Bootc Image Mode Request' 'bootc image-mode onboarding' \
    'Approved RHEL image source' "$bootc_choices" bootc_implementation_contract || return 1
  apd_configure_satellite_nondeploying_request \
    'SATELLITE | Bootc Read-Only Preflight' 'bootc read-only preflight' \
    'Approved immutable RHEL image source' "$bootc_choices" bootc_read_only_preflight \
    'addons/product-demo-satellite/playbooks/bootc-read-only-preflight.yml' || return 1
  apd_configure_satellite_nondeploying_request \
    'SATELLITE | Bootc Build Design Request' 'bootc build design' \
    'Approved immutable RHEL image source' "$bootc_choices" bootc_build_design \
    'addons/product-demo-satellite/playbooks/bootc-build-design-request.yml' || return 1
  apd_configure_satellite_nondeploying_request \
    'SATELLITE | Custom Content Catalog Request' 'custom content catalog onboarding' \
    'Approved catalog platform and authority pattern' \
    'Windows — Microsoft Update or WSUS evidence catalog\nOracle Linux or SUSE — reviewed custom RPM relay\nUbuntu — APT or Landscape artifact catalog\nSUSE — SCC/RMT or SUSE Manager artifact catalog' || return 1
  printf '%s\n' '  ✓ Provisioning, bootc, and catalog selections require explicit non-deploying AAP surveys; Insights readiness remains automatic'
}

apd_satellite_bootc_manifest_survey_choices() {
  local path
  while IFS= read -r -d '' path; do
    jq -er '
      select(.schema_version == 1)
      | select(.name | type == "string" and test("^[a-z][a-z0-9-]{2,48}$"))
      | select(.rhel_major == 9 or .rhel_major == 10)
      | select(.source_image | type == "string" and test("^registry\\.redhat\\.io/rhel(9|10)/rhel-bootc@sha256:[0-9a-f]{64}$"))
      | "\(.name) — RHEL \(.rhel_major), \(.source_image | split("@")[-1])"
    ' "$path"
  done < <(find "${APD_SATELLITE_DIR}/../../satellite-lab/bootc" -maxdepth 1 \
    -type f -name 'manifest-*.json' -print0 2>/dev/null | sort -z)
}

# Reconcile the existing APD Patch Dev workflow into a one-host lab canary.
# The upstream workflow targets env_DEV, which includes every retained Fleet
# record.  The local lab has exactly one approved disposable canary: node 1.
# Its survey contains approval metadata only—never a credential—and the
# workflow's native approval node remains the stop point before the run-mode
# apply template can change that node.
apd_configure_satellite_canary_patch_workflow() {
  local org_id workflow canonical canary nodes check_node apply_node payload survey
  local workflow_id canonical_id canary_id encoded
  org_id=$(apd_apd_org_id) || return 1

  workflow=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/workflow_job_templates/?name=Patch%20Dev&organization=${org_id}") || return 1
  workflow_id=$(jq -er 'if .count == 1 then .results[0].id
    else error("Expected one Patch Dev workflow") end' <<<"$workflow") || return 1

  canonical=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/job_templates/?name=LINUX%20%7C%20Patching&organization=${org_id}") || return 1
  canonical_id=$(jq -er 'if .count == 1 then .results[0].id
    else error("Expected one LINUX | Patching template") end' <<<"$canonical") || return 1
  canonical=$(jq -ce '.results[0]' <<<"$canonical") || return 1

  encoded=$(jq -rn --arg name 'LINUX | Patching (DEV Canary Apply)' '$name | @uri')
  canary=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/job_templates/?name=${encoded}&organization=${org_id}") || return 1
  payload=$(jq -cn --argjson source "$canonical" --arg name 'LINUX | Patching (DEV Canary Apply)' '
    {name: $name,
     description: "Managed by aap-demo: run-mode patching for the single approved DEV canary after workflow approval.",
     organization: $source.organization,
     inventory: $source.inventory,
     project: $source.project,
     playbook: $source.playbook,
     execution_environment: $source.execution_environment,
     job_type: "run",
     survey_enabled: true,
     ask_variables_on_launch: true,
     ask_inventory_on_launch: false,
     ask_credential_on_launch: false,
     ask_limit_on_launch: false}') || return 1
  case "$(jq -r '.count' <<<"$canary")" in
    0)
      canary=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
        -H "Content-Type: application/json" -d "$payload" "${AAP_API}/job_templates/") || return 1
      canary_id=$(jq -er '.id' <<<"$canary") || return 1
      while IFS= read -r credential_id; do
        curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
          -H "Content-Type: application/json" -d "$(jq -cn --argjson id "$credential_id" '{id:$id}')" \
          "${AAP_API}/job_templates/${canary_id}/credentials/" >/dev/null || return 1
      done < <(jq -r '.summary_fields.credentials[]?.id' <<<"$canonical")
      ;;
    1)
      canary_id=$(jq -er '.results[0].id' <<<"$canary") || return 1
      curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
        -H "Content-Type: application/json" -d "$payload" \
        "${AAP_API}/job_templates/${canary_id}/" >/dev/null || return 1
      ;;
    *)
      echo "ERROR: Expected at most one managed DEV canary patch template" >&2
      return 1
      ;;
  esac
  # The workflow must be allowed to provide _hosts, but a direct launch of the
  # run-mode template must still be constrained to this one disposable node.
  # A one-choice survey is stricter than an unrestricted extra-vars prompt.
  survey=$(jq -cn '
    {name: "DEV Canary Apply Target",
     description: "This managed run-mode template is limited to the approved disposable canary.",
     spec: [{question_name: "Canary target", required: true,
             type: "multiplechoice", variable: "_hosts",
             choices: "aap-fleet-node-1", default: "aap-fleet-node-1"}]}') || return 1
  curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
    -H "Content-Type: application/json" -d "$survey" \
    "${AAP_API}/job_templates/${canary_id}/survey_spec/" >/dev/null || return 1

  payload=$(jq -cn '
    {survey_enabled: true, ask_variables_on_launch: true,
     description: "Approval-gated single-host RHEL9 DEV canary patch workflow. The native workflow approval node must be approved before applying patches."}') || return 1
  curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
    -H "Content-Type: application/json" -d "$payload" \
    "${AAP_API}/workflow_job_templates/${workflow_id}/" >/dev/null || return 1
  survey=$(jq -cn '
    {name: "DEV Canary Patch Controls",
     description: "Required non-secret change metadata. Scope is permanently limited to aap-fleet-node-1; the workflow approval node is the final apply gate.",
     spec: [
       {question_name: "Change / approval ID", question_description: "Approved change or lab reference; never enter credentials.", required: true, type: "text", variable: "canary_change_id", min: 1, max: 128},
       {question_name: "Maintenance window", question_description: "Include timezone and the approved time range.", required: true, type: "text", variable: "canary_maintenance_window", min: 1, max: 256},
       {question_name: "Patch scope", question_description: "The managed run template applies the approved RHEL9 DEV content to the one canary only.", required: true, type: "multiplechoice", variable: "canary_patch_scope", choices: "all approved RHEL9 DEV content", default: "all approved RHEL9 DEV content"},
       {question_name: "Approved canary target", question_description: "The workflow is permanently limited to this disposable Fleet node.", required: true, type: "multiplechoice", variable: "canary_target", choices: "aap-fleet-node-1", default: "aap-fleet-node-1"},
       {question_name: "Canary acknowledged", question_description: "Selecting this records that node 1 is the approved canary. The native workflow approval still controls the apply step.", required: true, type: "multiplechoice", variable: "canary_acknowledged", choices: "yes - aap-fleet-node-1 is the approved canary"},
       {question_name: "Rollback / recovery reference", question_description: "Reference an approved snapshot, rebuild, or recovery runbook; do not enter a password or key.", required: true, type: "text", variable: "canary_rollback_reference", min: 1, max: 512},
       {question_name: "Post-patch validation reference", question_description: "Reference the expected health and compliance checks.", required: true, type: "text", variable: "canary_validation_reference", min: 1, max: 512}
     ]}') || return 1
  curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
    -H "Content-Type: application/json" -d "$survey" \
    "${AAP_API}/workflow_job_templates/${workflow_id}/survey_spec/" >/dev/null || return 1

  nodes=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/workflow_job_templates/${workflow_id}/workflow_nodes/?page_size=100") || return 1
  check_node=$(jq -er '[.results[] | select(.identifier == "Check for Updates") | .id]
    | if length == 1 then .[0] else error("Expected one check node") end' <<<"$nodes") || return 1
  apply_node=$(jq -er '[.results[] | select(.identifier == "Apply Patches") | .id]
    | if length == 1 then .[0] else error("Expected one apply node") end' <<<"$nodes") || return 1
  curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
    -H "Content-Type: application/json" \
    -d '{"extra_data":{"_hosts":"aap-fleet-node-1"}}' \
    "${AAP_API}/workflow_job_template_nodes/${check_node}/" >/dev/null || return 1
  payload=$(jq -cn --argjson template "$canary_id" \
    '{unified_job_template:$template, extra_data:{_hosts:"aap-fleet-node-1"}}') || return 1
  curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
    -H "Content-Type: application/json" -d "$payload" \
    "${AAP_API}/workflow_job_template_nodes/${apply_node}/" >/dev/null || return 1
  printf '%s\n' '  ✓ Patch Dev is limited to the approved aap-fleet-node-1 canary with a required survey and workflow approval gate'
}

apd_sync_satellite_lab_inventory() {
  local org_id sources source_id job_id workflows node payload mapping inventory hosts host fleet_inventory variables
  org_id=$(apd_apd_org_id) || return 1
  sources=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/inventory_sources/?name=Satellite%20Inventory&inventory__organization=${org_id}") || return 1
  source_id=$(jq -er 'if .count == 1 then .results[0].id else error("Expected one Satellite inventory source") end' \
    <<<"$sources") || return 1
  inventory=$(jq -r '.results[0].inventory' <<<"$sources")
  # Retain the AAP-reachable QEMU forwarding addresses, not each VM's private NAT IP.
  fleet_inventory=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/inventories/?name=Fleet&organization=${DEFAULT_ORG_ID}" \
    | jq -er 'if .count == 1 then .results[0].id else error("Expected one Fleet inventory") end') || return 1
  hosts=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/inventories/${fleet_inventory}/hosts/?page_size=200") || return 1
  jq -e '.count == (.results | length) and .count > 0' <<<"$hosts" >/dev/null || return 1
  mapping='{}'
  while IFS= read -r host; do
    variables=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      "${AAP_API}/hosts/$(jq -r '.id' <<<"$host")/variable_data/") || return 1
    mapping=$(jq -ce --arg name "$(jq -r '.name' <<<"$host")" --argjson vars "$variables" '
      if ($vars.ansible_host | type) != "string" or ($vars.ansible_port | type) != "number"
      then error("Fleet SSH forwarding variables are missing")
      else .[$name] = ($vars | {ansible_host, ansible_port}) end
    ' <<<"$mapping") || return 1
  done < <(jq -c '.results[]' <<<"$hosts")
  payload=$(jq -cn --argjson source "$(jq -c '.results[0]' <<<"$sources")" --argjson mapping "$mapping" '
    {update_on_launch: true, source_vars: (($source.source_vars | fromjson) + {
      compose: {
        ansible_host: ("(" + ($mapping | tojson) + ").get(inventory_hostname.split(\".\")[0], {}).get(\"ansible_host\", foreman_ipv4 | default(inventory_hostname))"),
        ansible_port: ("(" + ($mapping | tojson) + ").get(inventory_hostname.split(\".\")[0], {}).get(\"ansible_port\", 22)"),
        ansible_user: "\"ansible\""
      }
    } | tojson)}
  ') || return 1
  curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
    -H "Content-Type: application/json" -d "$payload" \
    "${AAP_API}/inventory_sources/${source_id}/" >/dev/null || return 1
  job_id=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X POST \
    "${AAP_API}/inventory_sources/${source_id}/update/" | jq -er '.id') || return 1
  apd_wait_satellite_inventory "$job_id" || return 1
  workflows=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/workflow_job_templates/?name=Patch%20Dev&organization=${org_id}") || return 1
  local workflow_id
  workflow_id=$(jq -er 'if .count == 1 then .results[0].id else error("Expected one Patch Dev workflow") end' \
    <<<"$workflows") || return 1
  workflows=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/workflow_job_templates/${workflow_id}/workflow_nodes/?page_size=100") || return 1
  jq -e '.count == (.results | length)' <<<"$workflows" >/dev/null || return 1
  while IFS= read -r node; do
    payload=$(jq -c '. as $node | {extra_data: (
      $node.extra_data
      | if has("content_view") then .content_view = "RHEL9" else . end
      | if ($node.identifier == "Check for Updates" or $node.identifier == "Apply Patches")
          then .
        elif has("_hosts") then ._hosts = "env_DEV"
        else . end
      | if has("feedback") then .feedback |= gsub("RHEL8_Dev"; "DEV") else . end)}' <<<"$node") || return 1
    curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
      -H "Content-Type: application/json" -d "$payload" \
      "${AAP_API}/workflow_job_template_nodes/$(jq -r '.id' <<<"$node")/" >/dev/null || return 1
  done < <(jq -c '.results[]' <<<"$workflows")
  apd_configure_satellite_canary_patch_workflow
}

apd_wire_satellite_credentials() {
  local sat_url="${SATELLITE_URL:-https://${SATELLITE_LAB_HOST:-satellite.demo.lab}}"
  local sat_user="${SATELLITE_USERNAME:-admin}" sat_pass="${SATELLITE_PASSWORD:-}"
  if [ -z "$sat_pass" ]; then
    sat_pass=$(aap_demo_vault_get aap_demo.satellite.admin_password) || return 1
  fi
  [ -n "$sat_pass" ] || {
    echo "ERROR: Satellite admin password is missing" >&2
    return 1
  }
  local org_id name credential_id
  org_id=$(apd_apd_org_id) || return 1
  [ -n "$org_id" ] || {
    echo "ERROR: APD organization is missing" >&2
    return 1
  }
  echo "Wiring Satellite credentials to ${sat_url}..."
  for name in "Satellite Credential" "Satellite Inventory"; do
    credential_id=$(apd_find_apd_credential_by_name "$name" "$org_id") || return 1
    [ -n "$credential_id" ] || {
      echo "ERROR: $name is missing" >&2
      return 1
    }
    curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
      -H "Content-Type: application/json" \
      -d "$(jq -cn --arg host "$sat_url" --arg username "$sat_user" --arg password "$sat_pass" \
        '{inputs: {host: $host, username: $username, password: $password}}')" \
      "${AAP_API}/credentials/${credential_id}/" >/dev/null || return 1
    echo "  ✓ $name -> $sat_url"
  done
}

apd_wait_satellite_inventory() {
  local job_id="$1" attempt response status
  for attempt in $(seq 1 160); do
    response=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      "${AAP_API}/inventory_updates/${job_id}/") || return 1
    status=$(jq -er '.status' <<<"$response") || return 1
    case "$status" in
      successful)
        echo "✓ Satellite inventory sync completed (ID: $job_id)"
        return 0
        ;;
      failed | error | canceled)
        echo "ERROR: Satellite inventory sync ${status} (ID: $job_id)" >&2
        return 1
        ;;
    esac
    sleep 3
  done
  echo "ERROR: Timed out waiting for Satellite inventory sync (ID: $job_id)" >&2
  return 1
}

apd_wire_satellite_lab_machine_credential() {
  fleet_ssh_key_ready || return 1
  local org_id
  org_id=$(apd_apd_org_id) || return 1
  aap_demo_vault_with_file "$FLEET_SSH_VAULT_KEY" \
    _apd_wire_satellite_lab_machine_credential_with_key "$org_id"
}

_apd_wire_satellite_lab_machine_credential_with_key() {
  local key_path="$1" org_id="$2" credential payload
  credential=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/credentials/?name=APD%20Machine%20Credential&organization=${org_id}" \
    | jq -ce 'if .count == 1 then .results[0] else error("Expected one APD machine credential") end') || return 1
  if jq -e '(.inputs.ssh_key_data // "") != ""
    and .description != "Managed by aap-demo Satellite lab"' <<<"$credential" >/dev/null; then
    echo "ERROR: APD Machine Credential has a custom SSH key; refusing to replace it automatically." >&2
    return 1
  fi
  payload=$(jq -cn --rawfile key "$key_path" '
    {description: "Managed by aap-demo Satellite lab",
      inputs: {username: "ansible", ssh_key_data: $key, become_method: "sudo"}}
  ') || return 1
  curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
    -H "Content-Type: application/json" -d "$payload" \
    "${AAP_API}/credentials/$(jq -r '.id' <<<"$credential")/" >/dev/null
}

apd_register_satellite_lab_fleet() {
  local SAT_ORG SAT_ORG_LABEL SAT_FLEET_LCE=DEV SAT_FLEET_CV=RHEL9
  SAT_ORG=$(jq -r '.organization.name' <<<"$APD_SATELLITE_LAB")
  SAT_ORG_LABEL=$(jq -r '.organization.label' <<<"$APD_SATELLITE_LAB")
  export SAT_ORG SAT_ORG_LABEL SAT_FLEET_LCE SAT_FLEET_CV
  apd_wire_satellite_lab_machine_credential || return 1
  # Registration already reconciles the Fleet inventory for this Satellite
  # install.  Keep any wiring performed during that command from recursively
  # launching another registration for the same running nodes.
  AAP_DEMO_FLEET_REGISTER_IN_PROGRESS=true \
    bash "$APD_SATELLITE_DIR/../../aap-demo.sh" fleet register || return 1
  bash "$APD_SATELLITE_DIR/../../aap-demo.sh" fleet satellite-register
}

apd_complete_satellite_install() {
  local install_rc="$1" template_count

  if [ "${SATELLITE_LAB_MODE:-false}" = true ]; then
    [ "$install_rc" -eq 0 ] || return "$install_rc"
    apd_configure_satellite_lab_templates || return 1
  else
    [ "$install_rc" -ne 0 ] || return 0
  fi

  echo "  Running Satellite setup with the wired credentials and content profile..."
  if ! apd_rerun_satellite_setup; then
    echo "  ERROR: Satellite setup failed after retry; the addon is not ready." >&2
    return 1
  fi

  if ! template_count=$(curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/job_templates/?name__startswith=SATELLITE" \
    | jq -er '.count | select(type == "number" and . > 0)'); then
    echo "  ERROR: Satellite setup succeeded but Satellite templates could not be verified." >&2
    return 1
  fi
  echo "  ✓ Satellite setup succeeded and ${template_count} Satellite template(s) are present"
  if [ "${SATELLITE_LAB_MODE:-false}" = true ]; then
    apd_register_satellite_lab_fleet || return 1
    apd_sync_satellite_lab_inventory || return 1
  fi
}
