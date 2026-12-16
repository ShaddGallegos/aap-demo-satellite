#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$REPO_ROOT/addons/product-demo-satellite/lib.sh"

install_playbook="$REPO_ROOT/addons/product-demo-satellite/playbooks/install-satellite-lab.yml"
for variable in controller_credentials controller_inventories controller_inventory_sources controller_workflows; do
  if ! grep -Fq "$variable:" "$install_playbook"; then
    echo "FAIL: local Satellite installer does not reconcile $variable" >&2
    exit 1
  fi
done
for variable in credentials inventories inventory_sources workflows; do
  if ! grep -Fq "satellite_lab_controller_${variable}" "$install_playbook"; then
    echo "FAIL: local Satellite installer does not snapshot controller_${variable}" >&2
    exit 1
  fi
done
if grep -Eq '^[[:space:]]*controller_credentials: "\{\{ controller_credentials \| default\(\[\]\) \}\}"' "$install_playbook"; then
  echo "FAIL: local Satellite installer recursively templates controller credentials" >&2
  exit 1
fi
if ! grep -Fq 'controller_inventory_source_update' "$install_playbook"; then
  echo "FAIL: local Satellite installer can sync placeholder credentials" >&2
  exit 1
fi
echo "PASS: local Satellite installer creates APD resources before wiring credentials"

satellite_lib="$REPO_ROOT/addons/product-demo-satellite/lib.sh"
satellite_deploy="$REPO_ROOT/addons/product-demo-satellite/deploy.sh"
if grep -Fq 'apd_configure_satellite_canary_patch_workflow' "$satellite_lib" \
  && grep -Fq 'LINUX | Patching (DEV Canary Apply)' "$satellite_lib" \
  && grep -Fq 'aap-fleet-node-1' "$satellite_lib" \
  && grep -Fq 'DEV Canary Apply Target' "$satellite_lib" \
  && grep -Fq 'identifier == "Check for Updates"' "$satellite_lib" \
  && grep -Fq 'workflow approval node' "$satellite_lib"; then
  echo "PASS: Satellite Patch Dev is configured as a surveyed one-host canary"
else
  echo "FAIL: Satellite Patch Dev lacks the surveyed one-host canary guard" >&2
  exit 1
fi

scap_request_playbook="$REPO_ROOT/addons/product-demo-satellite/playbooks/scap-profile-selection-request.yml"
if grep -Fq 'apd_configure_satellite_scap_profile_request' "$satellite_lib" \
  && grep -Fq 'apd_satellite_scap_profile_survey_choices' "$satellite_lib" \
  && grep -Fq 'scap-content-profile list --per-page all' "$satellite_lib" \
  && grep -Fq 'SATELLITE | SCAP Profile Selection Request' "$satellite_lib" \
  && grep -Fq 'No eligible RHEL 9 or RHEL 10 profile' "$satellite_lib" \
  && grep -Fq 'No Satellite policy was created or assigned' "$scap_request_playbook" \
  && ! grep -Eq '(^|[^[:alpha:]_])(redhat\.satellite|ansible\.builtin\.uri|ansible\.builtin\.command|ansible\.builtin\.dnf)([^[:alpha:]_]|$)' "$scap_request_playbook"; then
  echo "PASS: Satellite SCAP profile selection is surveyed and non-deploying"
else
  echo "FAIL: Satellite SCAP profile selection must be surveyed, discovered, and non-deploying" >&2
  exit 1
fi

satellite_request_playbook="$REPO_ROOT/addons/product-demo-satellite/playbooks/satellite-nondeploying-request.yml"
bootc_preflight_playbook="$REPO_ROOT/addons/product-demo-satellite/playbooks/bootc-read-only-preflight.yml"
bootc_ao_workflow="$REPO_ROOT/addons/product-demo-satellite/ao/bootc-lifecycle-intake.json"
bootc_preflight_ao_workflow="$REPO_ROOT/addons/product-demo-satellite/ao/bootc-read-only-preflight.json"
bootc_build_design_ao_workflow="$REPO_ROOT/addons/product-demo-satellite/ao/bootc-build-design.json"
bootc_build_design_playbook="$REPO_ROOT/addons/product-demo-satellite/playbooks/bootc-build-design-request.yml"
if grep -Fq 'apd_configure_satellite_next_stage_requests' "$satellite_lib" \
  && grep -Fq 'compute-resource images --name "KVM-Host"' "$satellite_lib" \
  && grep -Fq 'PXE fallback is prohibited' "$satellite_lib" \
  && grep -Fq 'SATELLITE | General Node Provisioning Request' "$satellite_lib" \
  && grep -Fq 'SATELLITE | Bootc Image Mode Request' "$satellite_lib" \
  && grep -Fq 'SATELLITE | Custom Content Catalog Request' "$satellite_lib" \
  && grep -Fq 'Insights readiness remains automatic' "$satellite_lib" \
  && grep -Fq 'No Satellite resource, repository, image' "$satellite_request_playbook" \
  && ! grep -Eq '(^|[^[:alpha:]_])(redhat\.satellite|ansible\.builtin\.uri|ansible\.builtin\.command|ansible\.builtin\.dnf)([^[:alpha:]_]|$)' "$satellite_request_playbook"; then
  echo "PASS: remaining Satellite selections are bounded non-deploying surveys"
else
  echo "FAIL: remaining Satellite selection blockers need bounded non-deploying surveys" >&2
  exit 1
fi

if jq -e '
  .name == "Satellite Bootc Build Design Review"
  and ([.triggers[].type] | index("manual_trigger"))
  and ([.nodes[] | select(.type == "aap_job_template") | .parameters.job_template_name]
       == ["SATELLITE | Bootc Build Design Request"])
  and ([.nodes[].type] | index("approval"))
  and (.description | test("never resolves a credential"))
' "$bootc_build_design_ao_workflow" >/dev/null \
  && grep -Fq 'satellite_bootc_build_registry_credential_reference' "$bootc_build_design_playbook" \
  && grep -Fq 'no_log: true' "$bootc_build_design_playbook"; then
  echo "PASS: Bootc build design is manual, approval-gated, and credential-reference-only"
else
  echo "FAIL: Bootc build design must remain manual, approval-gated, and credential-safe" >&2
  exit 1
fi

if jq -e '
  .name == "Satellite Bootc Lifecycle Intake"
  and ([.triggers[].type] | index("manual_trigger"))
  and ([.nodes[] | select(.type == "aap_job_template") | .parameters.job_template_name]
       == ["SATELLITE | Bootc Image Mode Request"])
  and ([.nodes[].type] | index("approval"))
  and (.description | test("never builds, publishes, provisions, switches, or rolls back"))
' "$bootc_ao_workflow" >/dev/null \
  && grep -Fq -- '--local-source-dir' "$REPO_ROOT/addons/ao/deploy.sh" \
  && grep -Fq 'aap-demo/product-demo-satellite' "$REPO_ROOT/addons/ao/playbooks/sync-ao-demos.yml"; then
  echo "PASS: bootc intake is a manually triggered AO workflow with an AAP survey and approval boundary"
else
  echo "FAIL: bootc AO intake must remain survey-driven, approval-gated, and non-deploying" >&2
  exit 1
fi

if jq -e '
  .name == "Satellite Bootc Read-Only Preflight Review"
  and ([.triggers[].type] | index("manual_trigger"))
  and ([.nodes[] | select(.type == "aap_job_template") | .parameters.job_template_name]
       == ["SATELLITE | Bootc Read-Only Preflight"])
  and ([.nodes[].type] | index("approval"))
  and (.description | test("never contacts external systems"))
  and (.description | test("or builds, publishes, provisions, switches, or rolls back"))
' "$bootc_preflight_ao_workflow" >/dev/null; then
  echo "PASS: Bootc read-only preflight is a separately approval-gated AO workflow"
else
  echo "FAIL: Bootc preflight must remain manual, approval-gated, and non-deploying" >&2
  exit 1
fi

if grep -Fq 'APD_SATELLITE_LAB_PLAYBOOKS_STAGED=false' "$satellite_lib" \
  && grep -Fq 'APD_SATELLITE_LAB_PLAYBOOKS_STAGED=true' "$satellite_lib" \
  && [ "$(grep -Fc 'credentials were not changed' "$satellite_deploy")" -ge 2 ]; then
  echo "PASS: staging and installer failures stop before Satellite credential wiring"
else
  echo "FAIL: staging and installer failures must stop before Satellite credential wiring" >&2
  exit 1
fi

if grep -Fq 'apd_ensure_satellite_installer_project' "$satellite_lib" \
  && grep -Fq 'AAP Demo Satellite Installer Overlay' "$satellite_lib" \
  && grep -Fq 'addons/product-demo-satellite/playbooks/install-satellite-lab.yml' "$satellite_lib" \
  && grep -Fq 'apd_satellite_template "$setup_name" "$APD_SATELLITE_OVERLAY_PROJECT_ID" "$APD_SATELLITE_PROJECT_ID"' "$satellite_deploy"; then
  echo "PASS: Satellite installer and setup template stay in their matching Controller organizations"
else
  echo "FAIL: Satellite installer must use a Default-org checkout and rerun setup from the APD overlay" >&2
  exit 1
fi

# The managed Satellite overlay project may be momentarily unavailable while
# AAP reconciles its SCM task. Staging retries that handoff and uses EX_TEMPFAIL
# only after its bounded attempts are exhausted.
stage_calls=0
AAP_USERNAME="admin"
AAP_PASSWORD="unused"
AAP_API="https://example.invalid/api/controller/v2"
apd_apd_org_id() { printf '2'; }
curl() { printf '%s' '{"count":1,"results":[{"id":29}]}'; }
apd_ensure_satellite_overlay_project() {
  stage_calls=$((stage_calls + 1))
  [ "$stage_calls" -ge 2 ] && return 0
  return 75
}
sleep() { :; }
APD_SATELLITE_STAGE_ATTEMPTS=3 APD_SATELLITE_STAGE_RETRY_SECONDS=0 apd_stage_satellite_lab_playbooks
if [ "$APD_SATELLITE_PROJECT_ID" = 29 ] \
  && [ "$stage_calls" -eq 2 ]; then
  echo "PASS: managed Satellite overlay staging retries a transient AAP handoff"
else
  echo "FAIL: Satellite overlay staging did not retry and resolve the managed project" >&2
  exit 1
fi
stage_calls=0
apd_ensure_satellite_overlay_project() {
  stage_calls=$((stage_calls + 1))
  return 75
}
if APD_SATELLITE_STAGE_ATTEMPTS=3 APD_SATELLITE_STAGE_RETRY_SECONDS=0 apd_stage_satellite_lab_playbooks; then
  echo "FAIL: Satellite overlay staging accepted exhausted retries" >&2
  exit 1
else
  [ "$?" -eq 75 ] || {
    echo "FAIL: Satellite overlay staging did not return its temporary-unavailable status" >&2
    exit 1
  }
fi
unset -f apd_apd_org_id apd_ensure_satellite_overlay_project sleep
source "$satellite_lib"

# A missing overlay project is the normal first-run state. jq's -e mode treats
# an empty stream as an error, so the reconciler must use an explicit empty
# value and create the owned project rather than deferring forever.
apd_apd_org_id() { printf '2'; }
apd_satellite_overlay_repository() { printf 'https://example.invalid/aap-demo-satellite.git'; }
apd_satellite_overlay_ref() { printf 'main'; }
overlay_create_calls=0
curl() {
  local url="" argument
  for argument in "$@"; do
    case "$argument" in https://*) url="$argument" ;; esac
  done
  case "$url" in
    *'/projects/?name=AAP%20Demo%20Satellite%20Overlay'*) printf '%s' '{"count":0,"results":[]}' ;;
    *'/projects/73/update/'*) printf '%s' '{"id":73}' ;;
    *'/projects/'*)
      overlay_create_calls=$((overlay_create_calls + 1))
      printf '%s' '{"id":73}'
      ;;
    *'/project_updates/73/'*) printf '%s' '{"status":"successful"}' ;;
    *)
      echo "Unexpected overlay project API call: $url" >&2
      return 1
      ;;
  esac
}
apd_ensure_satellite_overlay_project >/dev/null
if [ "$APD_SATELLITE_OVERLAY_PROJECT_ID" = 73 ]; then
  echo "PASS: missing managed Satellite overlay project is created on the first run"
else
  echo "FAIL: missing managed Satellite overlay project was not created" >&2
  exit 1
fi
unset -f apd_apd_org_id apd_satellite_overlay_repository apd_satellite_overlay_ref curl

# A project update can fail while OpenShift DNS is still recovering after a
# restart. Its owned SCM project may safely retry, while other failures remain
# terminal and preserve the managed credentials.
curl() {
  case "${*: -1}" in
    *'/project_updates/73/stdout/?format=json') printf '%s\n' '{"content":"fatal: Could not resolve host: github.com"}' ;;
    *'/project_updates/73/') printf '%s\n' '{"status":"failed"}' ;;
    *)
      echo "Unexpected transient-sync API call: ${*: -1}" >&2
      return 1
      ;;
  esac
}
if apd_wait_for_project_update 73 >/dev/null 2>&1; then
  echo "FAIL: transient Satellite overlay DNS failure was accepted as success" >&2
  exit 1
else
  [ "$?" -eq 75 ] || {
    echo "FAIL: transient Satellite overlay DNS failure did not request a safe retry" >&2
    exit 1
  }
fi
unset -f curl
echo "PASS: transient Satellite overlay DNS failures request a bounded retry"

# An interrupted invocation can leave the owned SCM update running. A retry
# must wait for it, not patch the project or start a competing update.
source "$satellite_lib"
apd_apd_org_id() { printf '2'; }
apd_satellite_overlay_repository() { printf 'https://example.invalid/aap-demo-satellite.git'; }
apd_satellite_overlay_ref() { printf 'main'; }
curl() {
  local url="" argument
  for argument in "$@"; do
    case "$argument" in https://*) url="$argument" ;; esac
  done
  case "$url" in
    *'/projects/?name=AAP%20Demo%20Satellite%20Overlay'*) printf '%s' '{"count":1,"results":[{"id":73}]}' ;;
    *'/project_updates/?project=73'*) printf '%s' '{"results":[{"id":88,"status":"running"}]}' ;;
    *'/project_updates/88/'*) printf '%s' '{"status":"successful"}' ;;
    *)
      echo "FAIL: retry issued a competing overlay request: $url" >&2
      return 1
      ;;
  esac
}
apd_ensure_satellite_overlay_project >/dev/null
if [ "$APD_SATELLITE_OVERLAY_PROJECT_ID" = 73 ]; then
  echo "PASS: active managed Satellite overlay sync is reused after an interrupted run"
else
  echo "FAIL: active managed Satellite overlay sync was not reused" >&2
  exit 1
fi
unset -f apd_apd_org_id apd_satellite_overlay_repository apd_satellite_overlay_ref curl

resolver_response=''
curl() {
  case "${*: -1}" in
    *'project=29'*) printf '%s\n' '{"count":0,"results":[]}' ;;
    *'project=27'*) printf '%s\n' '{"count":1,"results":[{"id":160}]}' ;;
    *) printf '%s\n' "$resolver_response" ;;
  esac
}
resolved=$(apd_satellite_template 'SETUP | Satellite' 29 27)
if [ "$(jq -r '.id' <<<"$resolved")" = 160 ]; then
  echo "PASS: Satellite templates fall back only to their known overlay project"
else
  echo "FAIL: Satellite template resolver did not use the known overlay fallback" >&2
  exit 1
fi
resolver_response='{"count":2,"results":[]}'
if apd_satellite_template 'SETUP | Satellite' >/dev/null 2>&1; then
  echo "FAIL: ambiguous Satellite template resolution was accepted" >&2
  exit 1
fi
echo "PASS: Satellite template resolver rejects ambiguous matches"

wire_block=$(sed -n '/^wire_apd_satellite()/,/^wire_apd_openshift()/p' "$REPO_ROOT/includes/addon-wire.sh")
if grep -Fq 'apd_resolve_domain_install_ids || return 1' <<<"$wire_block" \
  && grep -Fq 'apd_stage_satellite_lab_playbooks || return 1' <<<"$wire_block" \
  && grep -Fq 'apd_satellite_template "SETUP | Satellite" "$APD_SATELLITE_OVERLAY_PROJECT_ID" "$APD_SATELLITE_PROJECT_ID"' <<<"$wire_block"; then
  echo "PASS: post-install Satellite wiring resolves its canonical and overlay projects"
else
  echo "FAIL: post-install Satellite wiring must not use an unscoped template lookup" >&2
  exit 1
fi

configure_block=$(sed -n '/^apd_configure_satellite_lab_templates()/,/^apd_sync_satellite_lab_inventory()/p' "$satellite_lib")
if grep -Fq -- '--argjson bootstrap "$APD_SATELLITE_OVERLAY_PROJECT_ID"' <<<"$configure_block" \
  && grep -Fq 'playbook: "addons/product-demo-satellite/playbooks/setup-satellite-lab.yml"' <<<"$configure_block" \
  && grep -Fq 'playbook: "addons/product-demo-satellite/playbooks/register-satellite-lab.yml"' <<<"$configure_block" \
  && grep -Fq '"SETUP | Satellite" | "LINUX | Register with Satellite")' <<<"$configure_block" \
  && grep -Fq 'apd_satellite_template "$name" "$APD_SATELLITE_OVERLAY_PROJECT_ID" "$APD_SATELLITE_PROJECT_ID"' <<<"$configure_block"; then
  echo "PASS: local Satellite templates use the managed overlay project"
else
  echo "FAIL: local Satellite templates must use the managed overlay project" >&2
  exit 1
fi

register_block=$(sed -n '/^apd_register_satellite_lab_fleet()/,/^apd_complete_satellite_install()/p' "$satellite_lib")
if grep -Fq 'AAP_DEMO_FLEET_REGISTER_IN_PROGRESS=true' <<<"$register_block"; then
  echo "PASS: Satellite Fleet registration suppresses recursive wiring"
else
  echo "FAIL: Satellite Fleet registration must suppress recursive wiring" >&2
  exit 1
fi

enable_block=$(sed -n '/^cmd_enable()/,/^cmd_wire()/p' "$REPO_ROOT/aap-demo.sh")
if grep -Fq 'if [ "$addon" = "product-demo-satellite" ]; then' <<<"$enable_block" \
  && grep -Fq 'AAP_DEMO_FLEET_REGISTER_IN_PROGRESS=true _aap_demo_run_addon_wire false' <<<"$enable_block"; then
  echo "PASS: Satellite post-enable wiring does not duplicate Fleet registration"
else
  echo "FAIL: Satellite post-enable wiring must not duplicate Fleet registration" >&2
  exit 1
fi

installer_playbook="$REPO_ROOT/addons/product-demo-satellite/playbooks/install-satellite-lab.yml"
if grep -Fq "'organization': 'Ansible Product Demos (APD)'" "$installer_playbook"; then
  echo "PASS: local Satellite templates are created in the APD organization"
else
  echo "FAIL: local Satellite templates must not fall back to the Default organization" >&2
  exit 1
fi

AAP_USERNAME="admin"
AAP_PASSWORD="unused"
AAP_API="https://example.invalid/api/controller/v2"
SATELLITE_URL=https://external.example.test
RETRY_RESULT=0
TEMPLATE_RESPONSE='{"count":2}'
CURL_RESULT=0
RETRIES=0

apd_rerun_satellite_setup() {
  RETRIES=$((RETRIES + 1))
  return "$RETRY_RESULT"
}

curl() {
  [ "$CURL_RESULT" -eq 0 ] || return "$CURL_RESULT"
  printf '%s\n' "$TEMPLATE_RESPONSE"
}

apd_complete_satellite_install 0 >/dev/null
[ "$RETRIES" -eq 0 ] || {
  echo "FAIL: successful install was retried" >&2
  exit 1
}

RETRY_RESULT=1
if apd_complete_satellite_install 1 >/dev/null 2>&1; then
  echo "FAIL: failed Satellite setup retry was reported as success" >&2
  exit 1
fi

RETRY_RESULT=0
apd_complete_satellite_install 1 >/dev/null
for TEMPLATE_RESPONSE in '{"count":0}' '{"count":"2"}' invalid; do
  if apd_complete_satellite_install 1 >/dev/null 2>&1; then
    echo "FAIL: missing or invalid Satellite template count was accepted" >&2
    exit 1
  fi
done

TEMPLATE_RESPONSE='{"count":2}'
CURL_RESULT=22
if apd_complete_satellite_install 1 >/dev/null 2>&1; then
  echo "FAIL: Satellite template API failure was reported as success" >&2
  exit 1
fi
echo "PASS: Satellite install retry and template verification propagate failures"

unset SATELLITE_URL
apd_satellite_is_lab
SATELLITE_LAB_MODE=true
PROFILE_RESPONSE='{"subtotal":2,"results":[
  {"name":"RHEL9","repository_ids":[1,2],"version_count":1,"latest_version":"1.0","organization_id":1,
    "organization":{"id":1,"name":"Demo Org","label":"Demo_Org"}},
  {"name":"RHEL10","repository_ids":[3,4],"version_count":1,"latest_version":"2.0","organization_id":1,
    "organization":{"id":1,"name":"Demo Org","label":"Demo_Org"}}]}'
apd_satellite_api() { printf '%s' "$PROFILE_RESPONSE"; }
apd_discover_satellite_lab
jq -e '.organization.name == "Demo Org" and .environments == ["DEV","TEST","PROD"]
  and [.content_views[].name] == ["RHEL9","RHEL10"]' <<<"$APD_SATELLITE_LAB" >/dev/null
PROFILE_RESPONSE=$(jq '.results += [.results[0] | .organization_id = 3
  | .organization = {id:3,name:"Default Organization",label:"Default_Organization"}]
  | .subtotal = 3' <<<"$PROFILE_RESPONSE")
apd_discover_satellite_lab
jq -e '.organization.name == "Default Organization"' <<<"$APD_SATELLITE_LAB" >/dev/null
echo "PASS: local Satellite discovery prefers the owned Default Organization when stale published views remain"
PROFILE_RESPONSE=$(jq '.results |= map(select(.organization.name != "Default Organization"))
  | .results += [.results[0] | .organization_id = 4
  | .organization = {id:4,name:"Other Org",label:"Other_Org"}]
  | .subtotal = (.results | length)' <<<"$PROFILE_RESPONSE")
if apd_discover_satellite_lab >/dev/null 2>&1; then
  echo "FAIL: multiple non-owned content organizations were accepted" >&2
  exit 1
fi
SAT_ORG="Demo Org" apd_discover_satellite_lab
PROFILE_RESPONSE='{"subtotal":1,"results":[{"name":"RHEL7","repository_ids":[1],"version_count":1}]}'
if apd_discover_satellite_lab >/dev/null 2>&1; then
  echo "FAIL: legacy-only content accepted for the local RHEL9 Fleet" >&2
  exit 1
fi
PROFILE_RESPONSE='{"subtotal":2,"results":[{"name":"RHEL9","repository_ids":[1],"version_count":1}]}'
if apd_discover_satellite_lab >/dev/null 2>&1; then
  echo "FAIL: incomplete content discovery accepted" >&2
  exit 1
fi

CONFIGURED=0
REGISTERED=0
SYNCED=0
apd_configure_satellite_lab_templates() { CONFIGURED=$((CONFIGURED + 1)); }
apd_register_satellite_lab_fleet() { REGISTERED=$((REGISTERED + 1)); }
apd_sync_satellite_lab_inventory() { SYNCED=$((SYNCED + 1)); }
CURL_RESULT=0
RETRY_RESULT=0
apd_complete_satellite_install 0 >/dev/null
[ "$CONFIGURED" -eq 1 ] && [ "$REGISTERED" -eq 1 ] && [ "$SYNCED" -eq 1 ]
RETRY_RESULT=1
if apd_complete_satellite_install 0 >/dev/null 2>&1; then
  echo "FAIL: local setup failure accepted" >&2
  exit 1
fi
[ "$REGISTERED" -eq 1 ] && [ "$SYNCED" -eq 1 ]
if apd_complete_satellite_install 1 >/dev/null 2>&1; then
  echo "FAIL: local installer failure accepted" >&2
  exit 1
fi
echo "PASS: lab discovery is unambiguous and setup gates Fleet registration and inventory synchronization"

source "$REPO_ROOT/addons/product-demo-satellite/lib.sh"
TEST_DIR=$(mktemp -d)
trap 'rm -rf "$TEST_DIR"' EXIT
DEFAULT_ORG_ID=1
apd_apd_org_id() { printf '2'; }
CANARY_CONFIGURED=0
apd_configure_satellite_canary_patch_workflow() { CANARY_CONFIGURED=$((CANARY_CONFIGURED + 1)); }
curl() {
  local url="" payload="" previous="" argument
  for argument in "$@"; do
    [ "$previous" != -d ] || payload="$argument"
    case "$argument" in
      https://*) url="$argument" ;;
    esac
    previous="$argument"
  done
  case "$url" in
    *'/inventory_sources/?'*)
      printf '%s' '{"count":1,"results":[{"id":129,"inventory":3,"source_vars":"{}"}]}'
      ;;
    *'/inventories/?'*) printf '%s' '{"count":1,"results":[{"id":2}]}' ;;
    *'/inventories/2/hosts/?'*)
      printf '%s' '{"count":1,"results":[{"id":9,"name":"aap-fleet-node-1"}]}'
      ;;
    *'/hosts/9/variable_data/'*)
      printf '%s' '{"ansible_host":"192.0.2.1","ansible_port":2201,"ansible_password":"must-not-copy"}'
      ;;
    *'/inventory_sources/129/update/'*) printf '%s' '{"id":79}' ;;
    *'/inventory_sources/129/'*)
      printf '%s' "$payload" >"$TEST_DIR/source.json"
      printf '{}'
      ;;
    *'/inventory_updates/79/'*) printf '%s' '{"status":"successful"}' ;;
    *'/workflow_job_templates/?'*) printf '%s' '{"count":1,"results":[{"id":135}]}' ;;
    *'/workflow_job_templates/135/workflow_nodes/?'*)
      printf '%s' '{"count":2,"results":[{"id":68,"extra_data":{"_hosts":"env_RHEL8_Dev"}},
        {"id":67,"extra_data":{"content_view":"RHEL8"}}]}'
      ;;
    *'/workflow_job_template_nodes/68/'*)
      printf '%s' "$payload" >"$TEST_DIR/hosts.json"
      printf '{}'
      ;;
    *'/workflow_job_template_nodes/67/'*)
      printf '%s' "$payload" >"$TEST_DIR/view.json"
      printf '{}'
      ;;
    *)
      echo "Unexpected API call: $url" >&2
      return 1
      ;;
  esac
}
apd_sync_satellite_lab_inventory >/dev/null
[ "$CANARY_CONFIGURED" -eq 1 ] || {
  echo "FAIL: Satellite inventory sync did not restore the canary workflow guard" >&2
  exit 1
}
jq -e '.update_on_launch == true and
  (.source_vars | fromjson | .compose.ansible_host | contains("192.0.2.1")) and
  (.source_vars | fromjson | .compose.ansible_port | contains("2201"))' "$TEST_DIR/source.json" >/dev/null
if grep -q 'must-not-copy\|ansible_password' "$TEST_DIR/source.json"; then
  echo "FAIL: host secrets copied to inventory source composition" >&2
  exit 1
fi
jq -e '.extra_data._hosts == "env_DEV"' "$TEST_DIR/hosts.json" >/dev/null
jq -e '.extra_data.content_view == "RHEL9"' "$TEST_DIR/view.json" >/dev/null
if command -v ansible-inventory >/dev/null 2>&1; then
  printf '%s' '{"all":{"hosts":{"aap-fleet-node-1":{"foreman_ipv4":"10.0.2.15"}}}}' >"$TEST_DIR/hosts.yml"
  jq '.source_vars | fromjson | {plugin:"ansible.builtin.constructed",strict:true,compose}' \
    "$TEST_DIR/source.json" >"$TEST_DIR/compose.yml"
  ansible-inventory -i "$TEST_DIR/hosts.yml" -i "$TEST_DIR/compose.yml" --list \
    >"$TEST_DIR/inventory.json"
  if ! jq -e 'def plain: if type == "object" and has("__ansible_unsafe")
      then .__ansible_unsafe else . end;
    ._meta.hostvars["aap-fleet-node-1"]
    | (.ansible_host | plain) == "192.0.2.1" and .ansible_port == 2201
      and (.ansible_user | plain) == "ansible"' \
    "$TEST_DIR/inventory.json" >/dev/null; then
    echo "FAIL: Constructed inventory did not retain the QEMU SSH forwarding targets" >&2
    cat "$TEST_DIR/inventory.json" >&2
    exit 1
  fi
else
  echo "SKIP: Ansible inventory composition runtime check (ansible-inventory is not installed)"
fi
echo "PASS: Satellite inventory preserves QEMU SSH forwarding without copying secrets and updates workflow targets"

# A missing compute image is a normal blocking prerequisite. It must render as
# a bounded image-import request in the survey flow, never turn into a PXE
# fallback or an arbitrary image prompt.
source "$satellite_lib"
REQUEST_LOG="$TEST_DIR/requests.log"
lab_ssh_satellite() { printf '%s' '[]'; }
apd_configure_satellite_nondeploying_request() {
  printf '%s|%s|%s|%s\n' "$1" "$2" "$3" "$4" >>"$REQUEST_LOG"
}
apd_configure_satellite_next_stage_requests >/dev/null
if [ "$(wc -l <"$REQUEST_LOG")" -eq 5 ] \
  && grep -Fq 'General Node Provisioning Request|general-node image provisioning' "$REQUEST_LOG" \
  && grep -Fq 'No image is registered on KVM-Host' "$REQUEST_LOG" \
  && grep -Fq 'Bootc Image Mode Request|bootc image-mode onboarding' "$REQUEST_LOG" \
  && grep -Fq 'Bootc Read-Only Preflight|bootc read-only preflight' "$REQUEST_LOG" \
  && grep -Fq 'Bootc Build Design Request|bootc build design' "$REQUEST_LOG" \
  && grep -Fq 'Custom Content Catalog Request|custom content catalog onboarding' "$REQUEST_LOG"; then
  echo "PASS: missing Satellite images become a bounded survey request, not a PXE fallback"
else
  echo "FAIL: next-stage Satellite request surveys did not preserve their safe choices" >&2
  exit 1
fi

# The Bootc request has a dedicated implementation-contract survey.  It must
# collect each RM-BOOTC-01 decision as safe approval metadata, not accept a
# registry endpoint or secret, and leave the template in check mode.
source "$satellite_lib"
apd_apd_org_id() { printf '%s' '2'; }
apd_satellite_template() {
  printf '%s' '{"organization":2,"inventory":3,"project":4}'
}
curl() {
  local url="" payload="" previous="" argument
  for argument in "$@"; do
    [ "$previous" != -d ] || payload="$argument"
    case "$argument" in
      https://*) url="$argument" ;;
    esac
    previous="$argument"
  done
  case "$url" in
    *'/job_templates/?'*)
      printf '%s' '{"count":1,"results":[{"id":42}]}'
      ;;
    *'/job_templates/42/survey_spec/'*)
      if jq -e '.name | test("Read-Only Preflight")' <<<"$payload" >/dev/null; then
        printf '%s' "$payload" >"$TEST_DIR/bootc-preflight-survey.json"
      else
        printf '%s' "$payload" >"$TEST_DIR/bootc-survey.json"
      fi
      printf '%s' '{}'
      ;;
    *'/job_templates/42/'*)
      printf '%s' '{}'
      ;;
    *)
      echo "Unexpected Bootc survey API call: $url" >&2
      return 1
      ;;
  esac
}
AAP_API='https://controller.example/api/v2'
AAP_USERNAME='admin'
AAP_PASSWORD='unused'
APD_SATELLITE_PROJECT_ID=4
APD_PROJECT_ID=5
APD_SATELLITE_OVERLAY_PROJECT_ID=6
APD_EE_ID=7
apd_configure_satellite_nondeploying_request \
  'SATELLITE | Bootc Image Mode Request' 'bootc image-mode onboarding' \
  'Approved RHEL image source' \
  'rhel10-demo — RHEL 10, sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef' \
  bootc_implementation_contract >/dev/null
if jq -e '
  .name == "SATELLITE | Bootc Image Mode Request implementation contract"
  and (.description | test("does not build, publish, provision, switch, roll back"))
  and ([.spec[] | select(.required != true)] | length == 0)
  and ([.spec[].variable] | sort == [
    "satellite_bootc_builder_approval_reference",
    "satellite_bootc_registry_approval_reference",
    "satellite_bootc_retention_approval_reference",
    "satellite_bootc_rollback_window_reference",
    "satellite_bootc_signing_approval_reference",
    "satellite_request_acknowledged",
    "satellite_request_change_id",
    "satellite_request_maintenance_window",
    "satellite_request_selection"
  ])
  and ([.spec[].question_name] | index("Approved RHEL image source"))
  and ([.spec[].question_name] | index("Dedicated builder approval reference"))
  and ([.spec[].question_name] | index("Destination registry / repository approval reference"))
  and ([.spec[].question_name] | index("Signing / verification authority approval reference"))
  and ([.spec[].question_name] | index("Retention approval reference"))
  and ([.spec[].question_name] | index("Rollback window / recovery approval reference"))
  and (.spec[] | select(.variable == "satellite_request_selection") | .type == "multiplechoice")
' "$TEST_DIR/bootc-survey.json" >/dev/null \
  && grep -Fq 'no_log: true' "$satellite_request_playbook" \
  && grep -Fq 'satellite_bootc_disallowed_survey_pattern' "$satellite_request_playbook"; then
  echo "PASS: Bootc implementation contract surveys all six owner approvals without accepting secrets"
else
  echo "FAIL: Bootc implementation contract survey lost an approval or secret guard" >&2
  exit 1
fi

apd_configure_satellite_nondeploying_request \
  'SATELLITE | Bootc Read-Only Preflight' 'bootc read-only preflight' \
  'Approved immutable RHEL image source' \
  'rhel10-demo — RHEL 10, sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef' \
  bootc_read_only_preflight \
  'addons/product-demo-satellite/playbooks/bootc-read-only-preflight.yml' >/dev/null
if jq -e '
  .name == "SATELLITE | Bootc Read-Only Preflight controls"
  and (.description | test("does not contact a builder, registry, signing service, Satellite, or storage system"))
  and ([.spec[] | select(.required != true)] | length == 0)
  and ([.spec[].variable] | sort == [
    "satellite_bootc_preflight_acknowledged",
    "satellite_bootc_preflight_builder_reference",
    "satellite_bootc_preflight_change_id",
    "satellite_bootc_preflight_destination_reference",
    "satellite_bootc_preflight_manifest",
    "satellite_bootc_preflight_rollback_reference",
    "satellite_bootc_preflight_satellite_reference",
    "satellite_bootc_preflight_signature_reference",
    "satellite_bootc_preflight_storage_reference"
  ])
  and ([.spec[].question_name] | index("Approved immutable RHEL image source"))
  and ([.spec[].question_name] | index("Source signature / attestation evidence reference"))
  and ([.spec[].question_name] | index("Push-only destination repository verification reference"))
  and ([.spec[].question_name] | index("Satellite capability / version evidence reference"))
  and ([.spec[].question_name] | index("Builder connectivity design reference"))
  and ([.spec[].question_name] | index("Storage evidence reference"))
  and ([.spec[].question_name] | index("Rollback reference"))
  and (.spec[] | select(.variable == "satellite_bootc_preflight_manifest") | .type == "multiplechoice")
' "$TEST_DIR/bootc-preflight-survey.json" >/dev/null \
  && grep -Fq 'satellite_bootc_preflight_disallowed_pattern' "$bootc_preflight_playbook" \
  && grep -Fq 'No builder, registry, signing service' "$bootc_preflight_playbook"; then
  echo "PASS: Bootc preflight survey is bounded, evidence-only, and secret-safe"
else
  echo "FAIL: Bootc preflight survey lost an evidence requirement or secret guard" >&2
  exit 1
fi

if command -v ansible-playbook >/dev/null 2>&1; then
  if ansible-playbook -i localhost, -c local "$bootc_preflight_playbook" \
    -e '{"satellite_bootc_preflight_manifest":"rhel10-demo — RHEL 10, sha256:0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef","satellite_bootc_preflight_signature_reference":"SIG-100 attestation","satellite_bootc_preflight_destination_reference":"REP-101 push-only review","satellite_bootc_preflight_satellite_reference":"SAT-6.17-102","satellite_bootc_preflight_builder_reference":"token-value","satellite_bootc_preflight_storage_reference":"CAP-104","satellite_bootc_preflight_rollback_reference":"RB-105 sha256 record","satellite_bootc_preflight_change_id":"CHG-106","satellite_bootc_preflight_acknowledged":"yes — record this read-only preflight evidence only; do not change Satellite or a host"}' \
    >"$TEST_DIR/bootc-preflight-negative.out" 2>&1; then
    echo "FAIL: Bootc preflight accepted credential-like survey data" >&2
    exit 1
  fi
  if grep -qi 'token-value' "$TEST_DIR/bootc-preflight-negative.out"; then
    echo "FAIL: rejected Bootc preflight survey data was exposed in output" >&2
    exit 1
  fi
  echo "PASS: Bootc preflight rejects and redacts credential-like survey data"
else
  echo "SKIP: Bootc preflight negative runtime check (ansible-playbook is not installed)"
fi
