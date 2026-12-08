#!/usr/bin/env bash
# Shared helpers for product-demos addons.

APD_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=../../includes/secure-curl.sh
source "${APD_LIB_DIR}/../../includes/secure-curl.sh"
# shellcheck source=../../includes/credential-vault.sh
source "${APD_LIB_DIR}/../../includes/credential-vault.sh"

APD_AAP_VERSION="${APD_AAP_VERSION:-2.7}"
PRODUCT_DEMOS_EE="${PRODUCT_DEMOS_EE:-quay.io/ansible-product-demos/apd-ee-27:latest}"

# An APD install launches an AAP execution pod. Make an obvious lack of
# single-node scheduling capacity actionable before creating a job that would
# remain Pending until the controller's much longer worker timeout expires.
# The calculation uses declared CPU requests, the scheduler's admission input.
apd_execution_capacity_preflight() {
  local required="${APD_EXECUTION_CPU_REQUEST_MILLICORES:-250}"
  local nodes_file pods_file capacity best_node best_free jq_rc

  APD_EXECUTION_CAPACITY_NODE=""
  APD_EXECUTION_CAPACITY_FREE_M=""
  APD_EXECUTION_CAPACITY_REQUIRED_M="$required"
  APD_EXECUTION_CAPACITY_INSUFFICIENT=false

  if ! [[ "$required" =~ ^[1-9][0-9]*$ ]] || [ "$required" -gt 16000 ]; then
    echo "ERROR: APD_EXECUTION_CPU_REQUEST_MILLICORES must be an integer from 1 to 16000." >&2
    return 1
  fi

  if ! command -v kubectl >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
    echo "⚠ Skipping APD execution-capacity preflight: kubectl or jq is unavailable." >&2
    return 0
  fi

  nodes_file=$(mktemp "${TMPDIR:-/tmp}/aap-demo-apd-nodes.XXXXXX") || return 1
  pods_file=$(mktemp "${TMPDIR:-/tmp}/aap-demo-apd-pods.XXXXXX") || {
    rm -f -- "$nodes_file"
    return 1
  }

  if ! kubectl get nodes -o json >"$nodes_file" 2>/dev/null; then
    rm -f -- "$nodes_file" "$pods_file"
    echo "⚠ Skipping APD execution-capacity preflight: unable to inspect cluster nodes." >&2
    return 0
  fi
  if ! kubectl get pods --all-namespaces -o json >"$pods_file" 2>/dev/null; then
    rm -f -- "$nodes_file" "$pods_file"
    echo "⚠ Skipping APD execution-capacity preflight: unable to inspect scheduled pods." >&2
    return 0
  fi

  capacity=$(jq -cn --slurpfile nodes "$nodes_file" --slurpfile pods "$pods_file" '
    def millicpu:
      if . == null or . == "" then 0
      elif test("m$") then .[0:-1] | tonumber
      else (tonumber * 1000 | floor)
      end;
    ($pods[0].items
      | map(select((.spec.nodeName // "") != ""
                   and (.status.phase != "Succeeded")
                   and (.status.phase != "Failed"))
            | {node: .spec.nodeName,
               requested: (([.spec.containers[]?.resources.requests.cpu? | millicpu] | add // 0)
                           + (.spec.overhead.cpu? | millicpu))})) as $scheduled
    | ($nodes[0].items
      | map(. as $cluster_node
        | {node: $cluster_node.metadata.name,
           allocatable: ($cluster_node.status.allocatable.cpu | millicpu)}
        | . + {requested: ([$scheduled[] | select(.node == $cluster_node.metadata.name) | .requested] | add // 0)}
        | . + {free: (.allocatable - .requested)}))
    | if length == 0 then empty else max_by(.free) end
  ' 2>/dev/null)
  jq_rc=$?
  rm -f -- "$nodes_file" "$pods_file"
  if [ "$jq_rc" -ne 0 ]; then
    echo "⚠ Skipping APD execution-capacity preflight: cluster capacity response was invalid." >&2
    return 0
  fi

  best_node=$(jq -r '.node // empty' <<<"$capacity")
  best_free=$(jq -r '.free // empty' <<<"$capacity")
  if ! [[ "$best_free" =~ ^-?[0-9]+$ ]] || [ -z "$best_node" ]; then
    echo "⚠ Skipping APD execution-capacity preflight: no schedulable cluster node was found." >&2
    return 0
  fi
  APD_EXECUTION_CAPACITY_NODE="$best_node"
  APD_EXECUTION_CAPACITY_FREE_M="$best_free"

  if [ "$best_free" -lt "$required" ]; then
    APD_EXECUTION_CAPACITY_INSUFFICIENT=true
    echo "ERROR: Insufficient schedulable CPU for the Product Demos AAP execution job." >&2
    echo "  Best requested CPU capacity: ${best_free}m on node ${best_node}; APD needs ${required}m." >&2
    echo "  Run Product Demos before optional AI workloads, or increase the OpenShift Local CPU allocation, then retry." >&2
    echo "  This check uses declared pod CPU requests; it does not expose credentials or inspect workload data." >&2
    return 1
  fi

  echo "✓ APD execution-capacity preflight: ${best_free}m requested CPU available on ${best_node}"
}

# The new command records enabled addons in config.yaml and passes the names
# here. The bash command still records them in ~/.aap-demo/config.
apd_addon_enabled() {
  local name="$1"
  local recorded=" ${AAP_DEMO_ENABLED_ADDONS:-} "

  case "$recorded" in
    *" ${name} "*) return 0 ;;
  esac
  if [ -f "${HOME}/.aap-demo/config" ] && grep -q "$name" "${HOME}/.aap-demo/config" 2>/dev/null; then
    return 0
  fi
  return 1
}

apd_base_is_recorded() {
  # product-demos is the public aggregate addon and always provisions the
  # base resources. Its nested base deploy intentionally does not rewrite the
  # outer ADDONS setting, so accept either marker and avoid a redundant import
  # every time an individual domain addon is re-enabled.
  apd_addon_enabled product-demos-base || apd_addon_enabled product-demos
}

apd_common_extra_vars_yaml() {
  local ee_image="${1:-${PRODUCT_DEMOS_EE}}"
  jq -r -n \
    --arg version "$APD_AAP_VERSION" \
    --arg ee_image "$ee_image" \
    '{
      _aap_version: $version,
      apd_ee_image: $ee_image,
      aap_validate_certs: false,
      aap_configuration_async_retries: 50,
      gateway_configuration_async_retries: 50,
      controller_configuration_async_retries: 50
    } | to_entries | map("\(.key): \(.value)") | join("\n")'
}

apd_wait_for_controller_api() {
  local attempts="${APD_API_WAIT_ATTEMPTS:-60}"
  local delay="${APD_API_WAIT_DELAY:-5}"
  local i response preview

  echo "Waiting for AAP controller API at ${AAP_API}..."
  for i in $(seq 1 "$attempts"); do
    response=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      --connect-timeout 10 --max-time 30 \
      "${AAP_API}/organizations/?name=Default" 2>/dev/null || true)
    if echo "$response" | jq -e '.results[0].id' >/dev/null 2>&1; then
      echo "✓ AAP controller API is ready"
      return 0
    fi
    if [ "$i" -eq 1 ] || [ $((i % 6)) -eq 0 ]; then
      preview=$(printf '%s' "$response" | tr '\n' ' ' | cut -c1-120)
      echo "  Attempt ${i}/${attempts}: API not ready (${preview:-empty or non-JSON})"
    fi
    sleep "$delay"
  done

  echo "❌ ERROR: AAP controller API is not ready at ${AAP_API}" >&2
  echo "  AAP may still be deploying. Check: aap-demo status" >&2
  preview=$(printf '%s' "$response" | tr '\n' ' ' | cut -c1-300)
  echo "  Last response: ${preview:-<empty>}" >&2
  return 1
}

apd_default_org_id() {
  local response
  response=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    --connect-timeout 10 --max-time 30 \
    "${AAP_API}/organizations/?name=Default" 2>/dev/null || true)
  echo "$response" | jq -r '.results[0].id // empty' 2>/dev/null
}

apd_require_subscription() {
  local config valid_key license_type
  config=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    --connect-timeout 10 --max-time 30 \
    "${AAP_API}/config/" 2>/dev/null || true)
  valid_key=$(echo "$config" | jq -r '.license_info.valid_key // false' 2>/dev/null)
  license_type=$(echo "$config" | jq -r '.license_info.license_type // empty' 2>/dev/null)

  if [ "$valid_key" = "true" ] && [ "$license_type" != "UNLICENSED" ]; then
    return 0
  fi

  echo "❌ ERROR: AAP does not have a registered subscription."
  echo "  Product demos cannot launch jobs until a license is attached."
  echo "  Log into AAP at ${AAP_UI_URL:-the AAP UI} and register a subscription"
  echo "  (Settings → Subscription), then re-run:"
  echo "    aap-demo enable product-demos"
  return 1
}

apd_default_bootstrap_project_id() {
  local org_id="${DEFAULT_ORG_ID:-$(apd_default_org_id)}"
  curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/projects/?name=$(jq -rn --arg n "${APD_BOOTSTRAP_PROJECT_NAME:-APD Bootstrap Project}" '$n|@uri')" 2>&1 \
    | jq -r --argjson org "$org_id" \
      '[.results[] | select(.summary_fields.organization.id == $org)] | .[0].id // empty'
}

apd_default_inventory_id() {
  local org_id="${DEFAULT_ORG_ID:-$(apd_default_org_id)}"

  [ -n "$org_id" ] || return 1
  curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/inventories/?organization=${org_id}&page_size=200" 2>&1 \
    | jq -r --argjson org "$org_id" '
        [.results[] | select((.summary_fields.organization.id // -1) == $org)] as $inventories
        | (($inventories | map(select(.name == "Demo Inventory"))) + $inventories)
        | .[0].id // empty
      '
}

apd_cleanup_default_org_apd_projects() {
  local org_id="${DEFAULT_ORG_ID:-$(apd_default_org_id)}"
  local project_ids

  project_ids=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/projects/?name=Ansible+Product+Demos" 2>&1 \
    | jq -r --argjson org "$org_id" \
      '[.results[] | select(.summary_fields.organization.id == $org) | .id] | join(" ")')

  for project_id in $project_ids; do
    curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      -X DELETE \
      "${AAP_API}/projects/${project_id}/" >/dev/null 2>&1 || true
    echo "  ✓ Removed duplicate Default org project (ID: ${project_id})" >&2
  done
}

apd_cleanup_legacy_install_templates() {
  local org_id="${DEFAULT_ORG_ID:-$(apd_default_org_id)}"
  local template_ids

  template_ids=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/job_templates/?name=APD+%7C+Install+Domain+Demo" 2>&1 \
    | jq -r --argjson org "$org_id" \
      '[.results[] | select(.summary_fields.organization.id == $org) | .id] | join(" ")')

  for template_id in $template_ids; do
    curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      -X DELETE \
      "${AAP_API}/job_templates/${template_id}/" >/dev/null 2>&1 || true
    echo "  ✓ Removed legacy template APD | Install Domain Demo (ID: ${template_id})" >&2
  done
}

apd_dedupe_job_templates() {
  local template_name="$1"
  local keep_id="$2"
  local org_id="${DEFAULT_ORG_ID:-$(apd_default_org_id)}"
  local encoded_name duplicate_ids

  encoded_name=$(jq -rn --arg n "$template_name" '$n|@uri')
  duplicate_ids=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/job_templates/?name=${encoded_name}" 2>&1 \
    | jq -r --argjson org "$org_id" --argjson keep "$keep_id" \
      '[.results[] | select(.summary_fields.organization.id == $org and .id != $keep) | .id] | join(" ")')

  for template_id in $duplicate_ids; do
    curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      -X DELETE \
      "${AAP_API}/job_templates/${template_id}/" >/dev/null 2>&1 || true
    echo "  ✓ Removed duplicate template ${template_name} (ID: ${template_id})" >&2
  done
}

apd_dedupe_domain_job_templates() {
  apd_dedupe_job_templates "$(apd_domain_template_name "$1")" "$2"
}

apd_domain_template_name() {
  local demo="$1"
  case "$demo" in
    openshift) printf '%s\n' "APD | Install OpenShift Demos" ;;
    *)
      local label="${demo:0:1}"
      label="$(tr '[:lower:]' '[:upper:]' <<<"$label")${demo:1}"
      printf 'APD | Install %s Demos\n' "$label"
      ;;
  esac
}

apd_domain_extra_vars_yaml() {
  local demo="$1"
  local ee_image="${2:-${PRODUCT_DEMOS_EE}}"
  jq -r -n \
    --arg demo "$demo" \
    --arg version "$APD_AAP_VERSION" \
    --arg ee_image "$ee_image" \
    '{
      demo: $demo,
      _aap_version: $version,
      apd_ee_image: $ee_image,
      aap_validate_certs: false,
      aap_configuration_async_retries: 50,
      gateway_configuration_async_retries: 50,
      controller_configuration_async_retries: 50
    } | to_entries | map("\(.key): \(.value)") | join("\n")'
}

apd_ensure_domain_job_template() {
  local demo="$1"
  local project_id="$2"
  local ee_id="$3"
  local cred_id="$4"
  local playbook="${5:-setup_demo.yml}"

  local template_name extra_vars template_id encoded_name inventory_id
  case "$playbook" in
    '' | /* | *'..'* | *[!A-Za-z0-9._/-]*)
      echo "❌ ERROR: Installer playbook path is invalid" >&2
      return 2
      ;;
  esac
  template_name=$(apd_domain_template_name "$demo")
  extra_vars=$(apd_domain_extra_vars_yaml "$demo")
  inventory_id="${APD_INVENTORY_ID:-$(apd_default_inventory_id)}"
  if [ -z "$inventory_id" ]; then
    echo "❌ ERROR: Cannot resolve an inventory in the Default organization" >&2
    return 1
  fi

  local template_payload template_result
  template_payload=$(jq -n \
    --arg name "$template_name" \
    --arg desc "Install Ansible Product Demos ${demo} domain via ${playbook}" \
    --arg playbook "$playbook" \
    --arg extra_vars "$extra_vars" \
    --argjson project_id "$project_id" \
    --argjson inventory_id "$inventory_id" \
    --argjson ee_id "$ee_id" \
    --argjson org_id "${DEFAULT_ORG_ID}" \
    '{
      name: $name,
      description: $desc,
      job_type: "run",
      inventory: $inventory_id,
      project: $project_id,
      playbook: $playbook,
      ask_variables_on_launch: false,
      organization: $org_id,
      execution_environment: $ee_id,
      extra_vars: $extra_vars
    }')

  template_result=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    -X POST \
    -H "Content-Type: application/json" \
    -d "$template_payload" \
    "${AAP_API}/job_templates/" 2>&1)

  template_id=$(echo "$template_result" | jq -r '.id // empty' 2>/dev/null)

  if [ -z "$template_id" ]; then
    encoded_name=$(jq -rn --arg n "$template_name" '$n|@uri')
    template_id=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      "${AAP_API}/job_templates/?name=${encoded_name}" 2>&1 \
      | jq -r --argjson org "${DEFAULT_ORG_ID}" \
        '[.results[] | select(.summary_fields.organization.id == $org)] | .[0].id // empty' 2>/dev/null)

    if [ -z "$template_id" ]; then
      echo "❌ ERROR: Failed to create job template for ${demo}" >&2
      echo "$template_result" | jq '.' 2>/dev/null || echo "$template_result" >&2
      return 1
    fi

    curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      -X PATCH \
      -H "Content-Type: application/json" \
      -d "$(jq -n \
        --argjson ee_id "$ee_id" \
        --argjson project_id "$project_id" \
        --arg extra_vars "$extra_vars" \
        --arg playbook "$playbook" \
        '{execution_environment: $ee_id, project: $project_id, playbook: $playbook, extra_vars: $extra_vars, ask_variables_on_launch: false}')" \
      "${AAP_API}/job_templates/${template_id}/" >/dev/null 2>&1
    echo "✓ Job template already exists: ${template_name} (ID: ${template_id})" >&2
  else
    echo "✓ Job template created: ${template_name} (ID: ${template_id})" >&2
  fi

  curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    -X POST \
    -H "Content-Type: application/json" \
    -d "{\"id\": $cred_id}" \
    "${AAP_API}/job_templates/${template_id}/credentials/" >/dev/null 2>&1 || true

  apd_dedupe_domain_job_templates "$demo" "$template_id"

  printf '%s\n' "$template_id"
}

apd_apd_org_id() {
  curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/organizations/?name=$(jq -rn --arg n 'Ansible Product Demos (APD)' '$n|@uri')" 2>&1 \
    | jq -r '.results[0].id // empty'
}

apd_discover_openshift_connection() {
  # Job pods run inside the same cluster; use the in-cluster API endpoint by default.
  OPENSHIFT_API_HOST="${OPENSHIFT_API_HOST:-https://kubernetes.default.svc:443}"

  OPENSHIFT_BEARER_TOKEN="${OPENSHIFT_BEARER_TOKEN:-}"
  if [ -z "$OPENSHIFT_BEARER_TOKEN" ]; then
    OPENSHIFT_BEARER_TOKEN=$(apd_create_openshift_demo_token 2>/dev/null || true)
  fi
  if [ -z "$OPENSHIFT_BEARER_TOKEN" ]; then
    echo "❌ ERROR: Cannot obtain OpenShift bearer token" >&2
    echo "  Ensure kubectl can create the dedicated service account token, or set OPENSHIFT_BEARER_TOKEN explicitly" >&2
    return 1
  fi

  export OPENSHIFT_API_HOST OPENSHIFT_BEARER_TOKEN
}

apd_create_openshift_demo_token() {
  local ns="${NAMESPACE:-aap-operator}"
  local sa="apd-openshift-demo"
  local role="apd-openshift-demo-execution"
  local binding="apd-openshift-demo-execution"
  local legacy_binding="apd-openshift-demo-admin"
  local legacy

  # The credential is used by AAP's container group to create and monitor
  # execution pods in this namespace.  Do not grant cluster-admin (or create
  # a long-lived token) merely to make a local demo run.
  kubectl apply -f - >/dev/null <<EOF
apiVersion: v1
kind: ServiceAccount
metadata:
  name: ${sa}
  namespace: ${ns}
---
apiVersion: rbac.authorization.k8s.io/v1
kind: Role
metadata:
  name: ${role}
  namespace: ${ns}
rules:
  - apiGroups: [""]
    resources: ["pods", "pods/log", "pods/attach", "pods/exec", "pods/status"]
    verbs: ["get", "list", "watch", "create", "delete", "patch", "update"]
  - apiGroups: [""]
    resources: ["configmaps", "secrets"]
    verbs: ["get", "list", "watch", "create", "delete", "patch", "update"]
  - apiGroups: [""]
    resources: ["events"]
    verbs: ["get", "list", "watch", "create", "patch", "update"]
  - apiGroups: [""]
    resources: ["serviceaccounts", "resourcequotas"]
    verbs: ["get", "list", "watch"]
  - apiGroups: ["batch"]
    resources: ["jobs"]
    verbs: ["get", "list", "watch", "create", "delete", "patch", "update"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: RoleBinding
metadata:
  name: ${binding}
  namespace: ${ns}
subjects:
  - kind: ServiceAccount
    name: ${sa}
    namespace: ${ns}
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: Role
  name: ${role}
EOF

  # Clean up only the exact broad binding created by older aap-demo releases.
  # If an administrator repurposed it, leave it intact and report that fact.
  legacy=$(kubectl get clusterrolebinding "$legacy_binding" -o json 2>/dev/null || true)
  if [ -n "$legacy" ] && printf '%s' "$legacy" | jq -e \
    --arg sa "$sa" --arg ns "$ns" '
      .roleRef.kind == "ClusterRole"
      and .roleRef.name == "cluster-admin"
      and (.subjects | length == 1)
      and .subjects[0].kind == "ServiceAccount"
      and .subjects[0].name == $sa
      and .subjects[0].namespace == $ns
    ' >/dev/null 2>&1; then
    kubectl delete clusterrolebinding "$legacy_binding" >/dev/null
    echo "  ✓ Removed legacy cluster-admin binding for the demo execution identity" >&2
  elif [ -n "$legacy" ]; then
    echo "  ⚠ Legacy ${legacy_binding} was not changed because it is not the aap-demo-owned binding" >&2
  fi

  # Bound service-account tokens are renewable and deliberately short lived.
  kubectl create token "$sa" -n "$ns" --duration=1h
}

apd_default_execution_credential_id() {
  local org_id="$1"
  local credential_type_id="$2"

  curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/credentials/?name=$(jq -rn --arg n 'aap-demo Execution OpenShift' '$n|@uri')" 2>&1 \
    | jq -r --argjson org "$org_id" --argjson type "$credential_type_id" '
        [.results[]
          | select(.summary_fields.organization.id == $org)
          | select(.summary_fields.credential_type.id == $type)
          | .id]
        | .[0] // empty
      '
}

apd_reconcile_default_execution_credential() {
  # AAP reads a container group's Kubernetes credential before it creates an
  # execution pod.  Reconcile it immediately before every APD launch because
  # an APD configuration import can replace the credential inputs.
  local group credential_id credential_type_id org_id create_result patch_result group_id

  apd_discover_openshift_connection || return 1
  group=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/instance_groups/?name=default" 2>&1) || return 1
  if ! printf '%s' "$group" | jq -e '.results[0].is_container_group == true' >/dev/null 2>&1; then
    return 0
  fi

  credential_id=$(printf '%s' "$group" | jq -r '.results[0].credential // empty')
  if [ -z "$credential_id" ]; then
    credential_type_id=$(apd_controller_credential_type_id "OpenShift or Kubernetes API Bearer Token")
    [ -n "$credential_type_id" ] || {
      echo "❌ ERROR: OpenShift/Kubernetes bearer-token credential type is unavailable" >&2
      return 1
    }
    org_id="${DEFAULT_ORG_ID:-$(apd_default_org_id)}"
    [ -n "$org_id" ] || return 1
    credential_id=$(apd_default_execution_credential_id "$org_id" "$credential_type_id")
    if [ -n "$credential_id" ]; then
      echo "  ✓ Reusing the existing aap-demo execution credential" >&2
    else
      create_result=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
        -X POST -H "Content-Type: application/json" \
        -d "$(jq -n \
          --arg name "aap-demo Execution OpenShift" \
          --argjson org "$org_id" \
          --argjson type "$credential_type_id" \
          --arg host "$OPENSHIFT_API_HOST" --arg token "$OPENSHIFT_BEARER_TOKEN" \
          '{name: $name, organization: $org, credential_type: $type,
            inputs: {host: $host, bearer_token: $token, verify_ssl: false}}')" \
        "${AAP_API}/credentials/" 2>&1) || return 1
      credential_id=$(printf '%s' "$create_result" | jq -r '.id // empty')
      [ -n "$credential_id" ] || {
        echo "❌ ERROR: Could not create the default execution credential" >&2
        return 1
      }
      echo "  ✓ Created the aap-demo execution credential" >&2
    fi
    group_id=$(printf '%s' "$group" | jq -r '.results[0].id // empty')
    [ -n "$group_id" ] || return 1
    curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      -X PATCH -H "Content-Type: application/json" \
      -d "{\"credential\": ${credential_id}}" \
      "${AAP_API}/instance_groups/${group_id}/" >/dev/null || return 1
  fi

  patch_result=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    -X PATCH -H "Content-Type: application/json" \
    -d "$(jq -n --arg host "$OPENSHIFT_API_HOST" --arg token "$OPENSHIFT_BEARER_TOKEN" \
      '{inputs: {host: $host, bearer_token: $token, verify_ssl: false}}')" \
    "${AAP_API}/credentials/${credential_id}/" 2>&1) || return 1
  printf '%s' "$patch_result" | jq -e '.id' >/dev/null || {
    echo "❌ ERROR: Could not update the default execution credential" >&2
    return 1
  }
  echo "  ✓ Default container-group credential reconciled for ${OPENSHIFT_API_HOST}"
}

apd_find_apd_credential_by_name() {
  local name="$1"
  local org_id="${2:-$(apd_apd_org_id)}"
  curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/credentials/?name=$(jq -rn --arg n "$name" '$n|@uri')" 2>&1 \
    | jq -r --argjson org "$org_id" \
      '[.results[] | select(.summary_fields.organization.id == $org)] | .[0].id // empty'
}

apd_controller_credential_type_id() {
  local type_name="$1"
  curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/credential_types/?name=$(jq -rn --arg n "$type_name" '$n|@uri')" 2>&1 \
    | jq -r '.results[0].id // empty'
}

apd_aap_job_hostname() {
  local ns="${NAMESPACE:-aap-operator}"
  if ! kubectl get ingresses.config/cluster -o jsonpath='{.spec.domain}' --request-timeout=5s >/dev/null 2>&1; then
    printf 'http://aap.%s.svc.cluster.local' "$ns"
  elif [ -n "${AAP_JOB_HOSTNAME:-}" ]; then
    printf '%s' "$AAP_JOB_HOSTNAME"
  else
    printf '%s' "${AAP_UI_URL:-}"
  fi
}

apd_ensure_openshift_credential() {
  local apd_org_id cred_id type_id create_result patch_result

  if [ -z "${AAP_API:-}" ] || [ -z "${AAP_USERNAME:-}" ] || [ -z "${AAP_PASSWORD:-}" ]; then
    apd_init_aap_connection || return 1
  fi

  echo "Configuring OpenShift Credential for local MicroShift cluster..."
  apd_discover_openshift_connection || return 1

  apd_org_id=$(apd_apd_org_id)
  if [ -z "$apd_org_id" ]; then
    echo "  ⚠ APD organization not found; skipping OpenShift credential configuration" >&2
    return 1
  fi

  cred_id=$(apd_find_apd_credential_by_name "OpenShift Credential" "$apd_org_id")
  if [ -z "$cred_id" ]; then
    type_id=$(apd_controller_credential_type_id "OpenShift or Kubernetes API Bearer Token")
    if [ -z "$type_id" ]; then
      echo "  ⚠ OpenShift credential type not found; skipping" >&2
      return 1
    fi
    create_result=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      -X POST \
      -H "Content-Type: application/json" \
      -d "$(jq -n \
        --arg name "OpenShift Credential" \
        --argjson org "$apd_org_id" \
        --argjson type_id "$type_id" \
        --arg host "$OPENSHIFT_API_HOST" \
        --arg token "$OPENSHIFT_BEARER_TOKEN" \
        '{
          name: $name,
          organization: $org,
          credential_type: $type_id,
          inputs: {host: $host, bearer_token: $token, verify_ssl: false}
        }')" \
      "${AAP_API}/credentials/" 2>&1)
    cred_id=$(echo "$create_result" | jq -r '.id // empty' 2>/dev/null)
    if [ -z "$cred_id" ]; then
      echo "  ⚠ Failed to create OpenShift Credential" >&2
      echo "$create_result" | jq '.' 2>/dev/null || echo "$create_result" >&2
      return 1
    fi
    echo "  ✓ OpenShift Credential created (ID: ${cred_id})"
  else
    patch_result=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      -X PATCH \
      -H "Content-Type: application/json" \
      -d "$(jq -n \
        --arg host "$OPENSHIFT_API_HOST" \
        --arg token "$OPENSHIFT_BEARER_TOKEN" \
        '{inputs: {host: $host, bearer_token: $token, verify_ssl: false}}')" \
      "${AAP_API}/credentials/${cred_id}/" 2>&1)
    if ! echo "$patch_result" | jq -e '.id' >/dev/null 2>&1; then
      echo "  ⚠ Failed to update OpenShift Credential" >&2
      echo "$patch_result" | jq '.' 2>/dev/null || echo "$patch_result" >&2
      return 1
    fi
    echo "  ✓ OpenShift Credential configured"
  fi

  echo "    API host: ${OPENSHIFT_API_HOST}"
  echo "    verify_ssl: false"
  return 0
}

apd_configure_openshift_credential() {
  apd_ensure_openshift_credential
}

apd_ensure_aap_credential() {
  local apd_org_id cred_id type_id token create_result patch_result host

  if [ -z "${AAP_API:-}" ] || [ -z "${AAP_USERNAME:-}" ] || [ -z "${AAP_PASSWORD:-}" ]; then
    apd_init_aap_connection || return 1
  fi

  if ! kubectl get ingresses.config/cluster -o jsonpath='{.spec.domain}' --request-timeout=5s >/dev/null 2>&1; then
    IS_MICROSHIFT=true
  fi

  host=$(apd_aap_job_hostname)
  token=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    -X POST -H "Content-Type: application/json" \
    -d '{"description":"APD AAP callback (aap-demo)","scope":"write"}' \
    "${AAP_UI_URL}/api/gateway/v1/tokens/" 2>&1 \
    | jq -r '.token // empty' 2>/dev/null)
  if [ -z "$token" ]; then
    echo "  ⚠ Could not mint AAP OAuth token for APD AAP Credential" >&2
    return 1
  fi

  apd_org_id=$(apd_apd_org_id)
  if [ -z "$apd_org_id" ]; then
    echo "  ⚠ APD organization not found; skipping AAP credential configuration" >&2
    return 1
  fi

  cred_id=$(apd_find_apd_credential_by_name "AAP Credential" "$apd_org_id")
  type_id=$(apd_controller_credential_type_id "Red Hat Ansible Automation Platform")
  if [ -z "$type_id" ]; then
    echo "  ⚠ AAP credential type not found; skipping" >&2
    return 1
  fi

  if [ -z "$cred_id" ]; then
    create_result=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      -X POST \
      -H "Content-Type: application/json" \
      -d "$(jq -n \
        --arg name "AAP Credential" \
        --argjson org "$apd_org_id" \
        --argjson type_id "$type_id" \
        --arg host "$host" \
        --arg token "$token" \
        '{
          name: $name,
          organization: $org,
          credential_type: $type_id,
          inputs: {host: $host, oauth_token: $token, verify_ssl: false}
        }')" \
      "${AAP_API}/credentials/" 2>&1)
    cred_id=$(echo "$create_result" | jq -r '.id // empty' 2>/dev/null)
    if [ -z "$cred_id" ]; then
      echo "  ⚠ Failed to create AAP Credential" >&2
      echo "$create_result" | jq '.' 2>/dev/null || echo "$create_result" >&2
      return 1
    fi
    echo "  ✓ AAP Credential created (ID: ${cred_id})"
  else
    patch_result=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      -X PATCH \
      -H "Content-Type: application/json" \
      -d "$(jq -n \
        --arg host "$host" \
        --arg token "$token" \
        '{inputs: {host: $host, oauth_token: $token, verify_ssl: false}}')" \
      "${AAP_API}/credentials/${cred_id}/" 2>&1)
    if ! echo "$patch_result" | jq -e '.id' >/dev/null 2>&1; then
      echo "  ⚠ Failed to update AAP Credential" >&2
      echo "$patch_result" | jq '.' 2>/dev/null || echo "$patch_result" >&2
      return 1
    fi
    echo "  ✓ AAP Credential configured"
  fi

  echo "    AAP host: ${host}"
  return 0
}

apd_configure_galaxy_credentials() {
  local token_file="${1:-${GALAXY_TOKEN_FILE:-${AAP_DEMO_DIR:-$HOME/.aap-demo}/galaxy-token}}"
  local apd_org_id token cred_name cred_id patch_result
  local -a cred_names=("Automation Hub Certified Content" "Automation Hub Validated Content")

  token=$(aap_demo_vault_get "ah_offline_token" 2>/dev/null || true)
  if [ -z "$token" ] && [ -s "$token_file" ]; then
    token=$(tr -d '[:space:]' <"$token_file")
    if [ -n "$token" ] && aap_demo_vault_set "ah_offline_token" "$token"; then
      rm -f "$token_file"
    fi
  fi
  if [ -z "$token" ]; then
    return 0
  fi
  if [ -z "${AAP_API:-}" ] || [ -z "${AAP_USERNAME:-}" ] || [ -z "${AAP_PASSWORD:-}" ]; then
    apd_init_aap_connection || return 1
  fi

  apd_org_id=$(apd_apd_org_id)
  if [ -z "$apd_org_id" ]; then
    echo "  ⚠ APD organization not found; skipping Galaxy credential configuration" >&2
    return 1
  fi

  for cred_name in "${cred_names[@]}"; do
    cred_id=$(apd_find_apd_credential_by_name "$cred_name" "$apd_org_id")
    if [ -z "$cred_id" ]; then
      echo "  ⚠ ${cred_name} not found in APD org; skipping" >&2
      continue
    fi
    patch_result=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      -X PATCH \
      -H "Content-Type: application/json" \
      -d "$(jq -n --arg token "$token" '{inputs: {token: $token}}')" \
      "${AAP_API}/credentials/${cred_id}/" 2>&1)
    if echo "$patch_result" | jq -e '.id' >/dev/null 2>&1; then
      echo "  ✓ ${cred_name} token updated"
    else
      echo "  ⚠ Failed to update ${cred_name}" >&2
    fi
  done
}

apd_init_aap_connection() {
  NAMESPACE="${NAMESPACE:-aap-operator}"
  local aap_route

  aap_route=$(kubectl get route aap -n "$NAMESPACE" -o jsonpath='{.spec.host}' 2>/dev/null || echo "")
  if [ -z "$aap_route" ]; then
    aap_route=$(kubectl get route -n "$NAMESPACE" -o jsonpath='{.items[0].spec.host}' 2>/dev/null || echo "")
  fi
  if [ -z "$aap_route" ]; then
    echo "❌ ERROR: Cannot find AAP route" >&2
    return 1
  fi

  AAP_UI_URL="https://${aap_route}"
  AAP_API="${AAP_UI_URL}/api/controller/v2"
  AAP_USERNAME="${AAP_USERNAME:-admin}"
  AAP_PASSWORD=$(kubectl get secret aap-admin-password -n "$NAMESPACE" -o jsonpath='{.data.password}' 2>/dev/null | base64 -d || echo "")
  if [ -z "$AAP_PASSWORD" ]; then
    echo "❌ ERROR: Cannot retrieve AAP admin password" >&2
    return 1
  fi

  export AAP_UI_URL AAP_API AAP_USERNAME AAP_PASSWORD NAMESPACE
  apd_wait_for_controller_api || return 1
  apd_require_subscription || return 1
}

apd_resolve_domain_install_ids() {
  local ee_name="${1:-Product Demos EE}"

  DEFAULT_ORG_ID=$(apd_default_org_id)
  if [ -z "$DEFAULT_ORG_ID" ]; then
    echo "❌ ERROR: Cannot resolve Default organization ID" >&2
    return 1
  fi
  export DEFAULT_ORG_ID

  APD_INVENTORY_ID=$(apd_default_inventory_id)
  APD_PROJECT_ID=$(apd_default_bootstrap_project_id)
  if [ -z "$APD_PROJECT_ID" ]; then
    APD_PROJECT_ID=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      "${AAP_API}/projects/?name=Ansible+Product+Demos" 2>&1 \
      | jq -r --argjson org "$DEFAULT_ORG_ID" \
        '[.results[] | select(.summary_fields.organization.id == $org)] | .[0].id // empty')
  fi

  APD_EE_ID=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/execution_environments/?name=$(jq -rn --arg n "$ee_name" '$n|@uri')" 2>&1 \
    | jq -r '.results[0].id // empty')
  APD_CRED_ID=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/credentials/?name=$(jq -rn --arg n "APD Installer - AAP Admin" '$n|@uri')" 2>&1 \
    | jq -r '.results[0].id // empty')

  if [ -z "$APD_PROJECT_ID" ] || [ -z "$APD_INVENTORY_ID" ] || [ -z "$APD_EE_ID" ] || [ -z "$APD_CRED_ID" ]; then
    echo "❌ ERROR: Missing bootstrap project, Default-org inventory, execution environment, or installer credential" >&2
    echo "  project=${APD_PROJECT_ID:-missing} inventory=${APD_INVENTORY_ID:-missing} ee=${APD_EE_ID:-missing} credential=${APD_CRED_ID:-missing}" >&2
    return 1
  fi

  export APD_PROJECT_ID APD_INVENTORY_ID APD_EE_ID APD_CRED_ID
}

# The base installer is an asynchronous controller job.  A successful job can
# be visible a few seconds before all of the project, execution environment,
# and credential API records are returned by the controller.  Do not turn that
# normal propagation delay into a failed full-demo workflow.
apd_wait_for_domain_install_ids() {
  local ee_name="${1:-Product Demos EE}"
  local timeout="${APD_RESOURCE_READY_TIMEOUT_SECONDS:-90}"
  local delay="${APD_RESOURCE_READY_DELAY_SECONDS:-3}"
  local started elapsed

  if ! [[ "$timeout" =~ ^[1-9][0-9]*$ ]] || ! [[ "$delay" =~ ^[1-9][0-9]*$ ]]; then
    echo "❌ ERROR: APD resource readiness timeout and delay must be positive integers" >&2
    return 1
  fi

  started=$(date +%s)
  while true; do
    if apd_resolve_domain_install_ids "$ee_name" >/dev/null 2>&1; then
      echo "✓ Product Demos base resources are ready"
      return 0
    fi

    elapsed=$(($(date +%s) - started))
    if [ "$elapsed" -ge "$timeout" ]; then
      echo "❌ ERROR: Product Demos base resources were not ready after ${timeout}s" >&2
      # Run once without suppressing output so the user gets the precise
      # missing record rather than only a timeout message.
      apd_resolve_domain_install_ids "$ee_name"
      return 1
    fi

    echo "  Waiting for Product Demos base resources (${elapsed}s/${timeout}s)..."
    sleep "$delay"
  done
}

apd_install_domain_demo() {
  local demo="$1"
  local template_name template_id launch_result job_id monitor_rc

  template_name=$(apd_domain_template_name "$demo")
  echo "Installing ${demo} demos (${template_name})..."

  # Imports performed by a previous APD job can reset this credential.  It
  # must be valid before the controller attempts to schedule this job.
  apd_reconcile_default_execution_credential || return 1

  apd_cleanup_legacy_install_templates
  apd_cleanup_default_org_apd_projects

  template_id=$(apd_ensure_domain_job_template "$demo" "$APD_PROJECT_ID" "$APD_EE_ID" "$APD_CRED_ID") || return 1

  launch_result=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    -X POST \
    -H "Content-Type: application/json" \
    "${AAP_API}/job_templates/${template_id}/launch/" 2>&1)

  job_id=$(echo "$launch_result" | jq -r '.id // empty' 2>/dev/null)
  if [ -z "$job_id" ]; then
    echo "❌ ERROR: Failed to launch ${demo} install job"
    echo "$launch_result" | jq '.' 2>/dev/null || echo "$launch_result"
    return 1
  fi

  echo "✓ Job launched for ${demo} (ID: ${job_id})"
  echo "View in UI: ${AAP_UI_URL}/#/jobs/playbook/${job_id}/output"

  apd_monitor_job "$job_id" "${demo} demo install" 160
  monitor_rc=$?
  apd_cleanup_default_org_apd_projects

  if [ "$monitor_rc" -eq 0 ] && [ "$demo" = "openshift" ]; then
    echo ""
    apd_ensure_openshift_credential || {
      echo ""
      echo "  Configure manually in AAP UI: Credentials → OpenShift Credential"
      echo "  Use API host ${OPENSHIFT_API_HOST:-https://kubernetes.default.svc:443} and a cluster bearer token"
    }
  fi

  return "$monitor_rc"
}

apd_launch_extra_vars_json() {
  local demo="${1:-}"
  if [ -n "$demo" ]; then
    jq -n \
      --arg demo "$demo" \
      --arg version "$APD_AAP_VERSION" \
      '{
        demo: $demo,
        _aap_version: $version,
        aap_validate_certs: false,
        aap_configuration_async_retries: 50,
        gateway_configuration_async_retries: 50,
        controller_configuration_async_retries: 50
      }'
  else
    jq -n \
      --arg version "$APD_AAP_VERSION" \
      '{
        _aap_version: $version,
        aap_validate_certs: false,
        aap_configuration_async_retries: 50,
        gateway_configuration_async_retries: 50,
        controller_configuration_async_retries: 50
      }'
  fi
}

apd_find_controller_task_pod() {
  local pod selector
  for selector in \
    'app.kubernetes.io/name=aap-controller-task' \
    'app.kubernetes.io/component=task' \
    'app.kubernetes.io/name=controller-task'; do
    pod=$(kubectl get pods -n "$NAMESPACE" -l "$selector" \
      --field-selector=status.phase=Running \
      -o jsonpath='{.items[0].metadata.name}' 2>/dev/null || true)
    if [ -n "$pod" ]; then
      printf '%s\n' "$pod"
      return 0
    fi
  done

  pod=$(kubectl get pods -n "$NAMESPACE" --field-selector=status.phase=Running \
    -o jsonpath='{range .items[*]}{.metadata.name}{"\n"}{end}' 2>/dev/null \
    | grep -E 'controller.*task|aap-controller-task' | head -1 || true)
  if [ -n "$pod" ]; then
    printf '%s\n' "$pod"
    return 0
  fi

  return 1
}

apd_kubectl_remote() {
  local had_kubeconfig=false original_kubeconfig="${KUBECONFIG-}" rc
  local windows_kubeconfig
  if [ "${KUBECONFIG+x}" = x ]; then
    had_kubeconfig=true
  fi

  # MSYS_NO_PATHCONV keeps remote paths such as /var/lib/awx/... intact, but
  # that also prevents oc.exe from receiving KUBECONFIG as a Windows path.
  # Convert only the environment value before invoking the Windows client.
  case "$(uname -s)" in
    MINGW* | MSYS* | CYGWIN*)
      if [ -n "${KUBECONFIG:-}" ] && command -v cygpath >/dev/null 2>&1; then
        windows_kubeconfig=$(cygpath -w "$KUBECONFIG")
        export KUBECONFIG="$windows_kubeconfig"
      fi
      ;;
  esac

  MSYS2_ARG_CONV_EXCL='*' MSYS_NO_PATHCONV=1 kubectl "$@"
  rc=$?

  if [ "$had_kubeconfig" = true ]; then
    export KUBECONFIG="$original_kubeconfig"
  else
    unset KUBECONFIG
  fi
  return "$rc"
}

apd_overlay_project_playbook() {
  local project_id="$1"
  local src="$2"
  local dest_name="$3"
  local verify_pattern="${4:-}"

  if [ ! -f "$src" ]; then
    echo "  ⚠ Playbook overlay source not found: ${src}" >&2
    return 1
  fi

  echo "Overlaying ${dest_name} into bootstrap project (skip version ping)..."

  local project_dir task_pod attempt
  project_dir=""
  task_pod=""
  # A controller task pod can roll immediately after the base import. Retry
  # discovery rather than making a transient pod handoff look like a missing
  # project or playbook.
  for attempt in $(seq 1 5); do
    task_pod=$(apd_find_controller_task_pod || true)
    if [ -n "$task_pod" ]; then
      project_dir=$(kubectl exec -n "$NAMESPACE" "$task_pod" -- awx-manage shell -c "
from awx.main.models import Project
p = Project.objects.get(pk=${project_id})
print(p.get_project_path() or '')
" 2>/dev/null | grep '^/' | tail -1 | tr -d '\r')
      [ -n "$project_dir" ] && break
    fi
    if [ "$attempt" -lt 5 ]; then
      echo "  Waiting for controller task pod/project path (${attempt}/4)..." >&2
      sleep 2
    fi
  done

  if [ -z "$project_dir" ]; then
    echo "  ⚠ Could not resolve project directory on controller task pod" >&2
    return 1
  fi

  local dest_path="${project_dir}/${dest_name}"
  local copy_error
  # Git Bash rewrites Unix paths (e.g. /var/lib/awx/...) before kubectl sees them.
  if ! copy_error=$(apd_kubectl_remote exec -i -n "$NAMESPACE" "$task_pod" -- \
    tee "$dest_path" <"$src" 2>&1 >/dev/null); then
    echo "  ⚠ Direct overlay copy failed: ${copy_error:-unknown remote error}" >&2

    local python_error
    if ! python_error=$(apd_kubectl_remote exec -i -n "$NAMESPACE" "$task_pod" -- \
      awx-manage shell -c "import sys; open('${dest_path}', 'wb').write(sys.stdin.buffer.read())" \
      <"$src" 2>&1 >/dev/null); then
      echo "  ⚠ Controller Python overlay copy failed: ${python_error:-unknown remote error}" >&2

      # kubectl cp uses the same tar transport as AAP's normal project handling.
      # Convert the local source explicitly so disabling MSYS path conversion
      # only affects the remote project path.
      local local_src="$src" cp_error
      if command -v cygpath >/dev/null 2>&1; then
        local_src=$(cygpath -w "$src")
      fi
      if ! cp_error=$(apd_kubectl_remote cp \
        "$local_src" "${NAMESPACE}/${task_pod}:${dest_path}" 2>&1); then
        echo "  ⚠ kubectl cp fallback failed: ${cp_error:-unknown remote error}" >&2
        return 1
      fi
      echo "  ✓ Copied ${dest_name} with kubectl cp fallback"
    else
      echo "  ✓ Copied ${dest_name} with controller Python fallback"
    fi
  fi

  if [ -n "$verify_pattern" ] && ! apd_kubectl_remote exec -n "$NAMESPACE" "$task_pod" -- \
    grep -q "$verify_pattern" "$dest_path" 2>/dev/null; then
    echo "  ⚠ Overlay verification failed for ${dest_name} (missing: ${verify_pattern})" >&2
    return 1
  fi

  echo "  ✓ Applied ${dest_name} on task pod: ${project_dir}/${dest_name}"
}

apd_register_project_playbooks() {
  local project_id="$1"
  shift

  if [ $# -eq 0 ]; then
    return 0
  fi

  local task_pod names_json
  task_pod=$(apd_find_controller_task_pod || true)
  if [ -z "$task_pod" ]; then
    echo "  ⚠ Could not find controller task pod; cannot register overlay playbooks in AAP" >&2
    return 1
  fi

  names_json=$(printf '%s\n' "$@" | jq -R . | jq -sc .)

  local register_result
  register_result=$(kubectl exec -n "$NAMESPACE" "$task_pod" -- awx-manage shell -c "
import json
from awx.main.models import Project

names = json.loads('${names_json}')
p = Project.objects.get(pk=${project_id})
files = list(p.playbook_files or [])
added = [name for name in names if name not in files]
if added:
    p.playbook_files = files + added
    p.save(update_fields=['playbook_files'])
print(','.join(added) if added else '')
" 2>/dev/null | tail -1 | tr -d '\r')

  if [ -z "$register_result" ]; then
    echo "  ✓ Overlay playbooks already registered in project catalog"
  else
    echo "  ✓ Registered overlay playbooks in project catalog: ${register_result}"
  fi
}

apd_apply_bootstrap_playbook_overlays() {
  local project_id="$1"
  local addons_base_dir="$2"
  local install_playbook="${3:-install-apd-aap-demo.yml}"
  local rc=0

  if [ "$install_playbook" = "install-apd-aap-demo.yml" ]; then
    if ! apd_overlay_project_playbook "$project_id" \
      "${addons_base_dir}/playbooks/install-apd-aap-demo.yml" \
      "install-apd-aap-demo.yml" \
      'pinned for aap-demo'; then
      rc=1
    fi
  elif [ "$install_playbook" = "install-apd.yml" ]; then
    if ! apd_overlay_project_playbook "$project_id" \
      "${addons_base_dir}/patches/install-apd.yml" \
      "install-apd.yml" \
      'when: _aap_version is not defined'; then
      rc=1
    fi
  else
    if ! apd_overlay_project_playbook "$project_id" \
      "${addons_base_dir}/playbooks/${install_playbook}" \
      "$install_playbook"; then
      rc=1
    fi
  fi

  # Keep patched install-apd.yml for manual runs even when the job template uses install-apd-aap-demo.yml.
  if [ "$install_playbook" != "install-apd.yml" ]; then
    apd_overlay_project_playbook "$project_id" \
      "${addons_base_dir}/patches/install-apd.yml" \
      "install-apd.yml" \
      'when: _aap_version is not defined' >/dev/null 2>&1 || true
  fi

  # AAP 2.7 validates job template playbooks against project.playbook_files (SCM index).
  # Overlay playbooks exist on disk but are not in that index until we register them.
  local overlay_playbooks=()
  if [ "$install_playbook" = "install-apd-aap-demo.yml" ]; then
    overlay_playbooks+=("install-apd-aap-demo.yml")
  elif [ "$install_playbook" != "install-apd.yml" ]; then
    overlay_playbooks+=("$install_playbook")
  fi

  if [ ${#overlay_playbooks[@]} -gt 0 ]; then
    if ! apd_register_project_playbooks "$project_id" "${overlay_playbooks[@]}"; then
      rc=1
    fi
  fi

  return "$rc"
}

apd_overlay_install_playbook() {
  apd_overlay_project_playbook "$1" "$2" "install-apd.yml" 'when: _aap_version is not defined'
}

apd_monitor_job() {
  local job_id="$1"
  local label="${2:-Job}"
  local max_wait="${3:-60}"

  for i in $(seq 1 "$max_wait"); do
    local job_status status elapsed
    job_status=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
      "${AAP_API}/jobs/${job_id}/" 2>&1)

    status=$(echo "$job_status" | jq -r '.status // "unknown"' 2>/dev/null)
    elapsed=$(echo "$job_status" | jq -r '.elapsed // 0' 2>/dev/null)

    if [ "$status" = "successful" ]; then
      echo ""
      echo "✓ ${label} completed successfully (ID: ${job_id})"
      return 0
    elif [ "$status" = "failed" ] || [ "$status" = "error" ]; then
      echo ""
      echo "❌ ERROR: ${label} failed (ID: ${job_id})"
      echo "View job output: ${AAP_UI_URL}/#/jobs/playbook/${job_id}/output"
      apd_report_failed_job_summary "$job_id" || true
      if ! apd_report_failed_job_events "$job_id"; then
        # Older AAP builds can omit job events from the controller API. Keep
        # the in-pod fallback, but never make it the only diagnostic path.
        if kubectl get deployment aap-controller-web -n "$NAMESPACE" &>/dev/null; then
          echo ""
          echo "Last failed task(s) (controller fallback):"
          kubectl exec -n "$NAMESPACE" deploy/aap-controller-web -- bash -c "awx-manage shell -c \"
from awx.main.models import Job
j = Job.objects.get(id=${job_id})
for ev in j.job_events.filter(event='runner_on_failed').order_by('-id')[:3]:
    out = (ev.stdout or ev.msg or '').strip()
    if out:
        print(ev.task)
        for line in out.splitlines()[-6:]:
            print('  ', line)
\"" 2>/dev/null || true
        fi
      fi
      return 1
    fi

    printf "\r  Status: %-12s | Elapsed: %3ss | Waiting... %2d/%s" "$status" "$elapsed" "$i" "$max_wait"
    sleep 3
  done

  echo ""
  echo "⚠ ${label} is still running after $((max_wait * 3)) seconds"
  echo "View progress: ${AAP_UI_URL}/#/jobs/playbook/${job_id}/output"
  return 2
}

apd_report_failed_job_summary() {
  local job_id="$1" job details
  job=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/jobs/${job_id}/" 2>/dev/null) || return 1
  details=$(jq -r '
    [.explanation, .job_explanation, .result_traceback]
    | map(select(type == "string" and length > 0)) | unique | .[]
  ' <<<"$job" 2>/dev/null) || return 1
  [ -n "$details" ] || return 1
  echo ""
  echo "Controller failure detail:"
  while IFS= read -r detail; do
    printf '  %s\n' "$detail"
  done <<<"$(printf '%s\n' "$details" | tail -n 12)"
  return 0
}

apd_report_failed_job_events() {
  local job_id="$1" events count
  events=$(curl -sk -u "${AAP_USERNAME}:${AAP_PASSWORD}" \
    "${AAP_API}/jobs/${job_id}/job_events/?event=runner_on_failed&order_by=-id&page_size=3" 2>/dev/null) || return 1
  count=$(jq -r '.count // 0' <<<"$events" 2>/dev/null) || return 1
  [[ "$count" =~ ^[1-9][0-9]*$ ]] || return 1
  echo ""
  echo "Last failed task(s):"
  jq -r '.results[] |
    (.event_data.task // .task // "Unnamed task"),
    ((.stdout // .event_data.res.msg // .event_data.res.stderr // "") | split("\n") | .[-6:][] | "  " + .)' \
    <<<"$events" 2>/dev/null || return 1
  return 0
}
