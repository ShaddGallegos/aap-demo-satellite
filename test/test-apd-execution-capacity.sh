#!/usr/bin/env bash
# Regression tests for Product Demos execution-pod capacity preflight.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

# shellcheck source=addons/product-demos-base/lib.sh
source "${REPO_ROOT}/addons/product-demos-base/lib.sh"

if ! command -v jq >/dev/null 2>&1; then
  echo "jq is required for these tests" >&2
  exit 1
fi

MOCK_NODES='{"items":[{"metadata":{"name":"lab-node"},"status":{"allocatable":{"cpu":"7800m"}}}]}'
MOCK_PODS='{"items":[]}'

kubectl() {
  case "$*" in
    "get nodes -o json") printf '%s' "$MOCK_NODES" ;;
    "get pods --all-namespaces -o json") printf '%s' "$MOCK_PODS" ;;
    *)
      echo "unexpected kubectl invocation: $*" >&2
      return 1
      ;;
  esac
}

APD_EXECUTION_CPU_REQUEST_MILLICORES=250
MOCK_PODS='{"items":[{"spec":{"nodeName":"lab-node","containers":[{"resources":{"requests":{"cpu":"7500m"}}}]},"status":{"phase":"Running"}}]}'
if output=$(apd_execution_capacity_preflight 2>&1) \
  && [[ "$output" == *"300m requested CPU available on lab-node"* ]]; then
  echo "✓ apd_capacity_preflight_accepts_schedulable_execution_pod"
else
  echo "✗ apd_capacity_preflight_accepts_schedulable_execution_pod" >&2
  printf '%s\n' "$output" >&2
  exit 1
fi

MOCK_PODS='{"items":[{"spec":{"nodeName":"lab-node","containers":[{"resources":{"requests":{"cpu":"7741m"}}}]},"status":{"phase":"Running"}}]}'
if output=$(apd_execution_capacity_preflight 2>&1); then
  echo "✗ apd_capacity_preflight_rejects_insufficient_requested_cpu" >&2
  printf '%s\n' "$output" >&2
  exit 1
elif [[ "$output" == *"Insufficient schedulable CPU"* ]] \
  && [[ "$output" == *"59m on node lab-node; APD needs 250m"* ]]; then
  echo "✓ apd_capacity_preflight_rejects_insufficient_requested_cpu"
else
  echo "✗ apd_capacity_preflight_rejects_insufficient_requested_cpu" >&2
  printf '%s\n' "$output" >&2
  exit 1
fi

if apd_execution_capacity_preflight >/dev/null 2>&1; then
  echo "✗ apd_capacity_preflight_reports_shortfall_metadata" >&2
  exit 1
elif [ "$APD_EXECUTION_CAPACITY_NODE" = lab-node ] \
  && [ "$APD_EXECUTION_CAPACITY_FREE_M" = 59 ] \
  && [ "$APD_EXECUTION_CAPACITY_REQUIRED_M" = 250 ]; then
  echo "✓ apd_capacity_preflight_reports_shortfall_metadata"
else
  echo "✗ apd_capacity_preflight_reports_shortfall_metadata" >&2
  exit 1
fi

APD_EXECUTION_CPU_REQUEST_MILLICORES=invalid
if output=$(apd_execution_capacity_preflight 2>&1); then
  echo "✗ apd_capacity_preflight_rejects_invalid_override" >&2
  exit 1
elif [[ "$output" == *"must be an integer"* ]]; then
  echo "✓ apd_capacity_preflight_rejects_invalid_override"
else
  echo "✗ apd_capacity_preflight_rejects_invalid_override" >&2
  printf '%s\n' "$output" >&2
  exit 1
fi
