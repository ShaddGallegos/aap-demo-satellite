#!/usr/bin/env bash

APD_SATELLITE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../includes/fleet-access.sh
source "${APD_SATELLITE_DIR}/../../includes/fleet-access.sh"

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
    payload=$(jq -c '{extra_data: (.extra_data
      | if has("content_view") then .content_view = "RHEL9" else . end
      | if has("_hosts") then ._hosts = "env_DEV" else . end
      | if has("feedback") then .feedback |= gsub("RHEL8_Dev"; "DEV") else . end)}' <<<"$node") || return 1
    curl -fsSk -u "${AAP_USERNAME}:${AAP_PASSWORD}" -X PATCH \
      -H "Content-Type: application/json" -d "$payload" \
      "${AAP_API}/workflow_job_template_nodes/$(jq -r '.id' <<<"$node")/" >/dev/null || return 1
  done < <(jq -c '.results[]' <<<"$workflows")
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
