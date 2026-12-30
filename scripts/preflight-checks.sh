#!/usr/bin/env bash
set -euo pipefail

# Preflight dependency checks for AAP operator deployment
# Can be used for any deployment method (MINC, CRC, OpenShift, etc.)
#
# Usage:
#   ./preflight-checks.sh
#   SKIP_PREFLIGHT=true ./preflight-checks.sh  # Skip checks
#
# Exit codes:
#   0 - All dependencies satisfied
#   1 - Missing required dependencies

if [ "${SKIP_PREFLIGHT:-false}" = "true" ]; then
  echo "Skipping preflight checks (SKIP_PREFLIGHT=true)"
  exit 0
fi

echo "Running preflight checks..."
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
COLLECTION_LOCK="${SCRIPT_DIR}/../collections/requirements.lock.json"
COLLECTION_VERIFIER="${SCRIPT_DIR}/verify-collection-lock.py"

# Check for required command-line tools
MISSING_DEPS=""

if ! command -v kubectl &>/dev/null; then
  MISSING_DEPS="$MISSING_DEPS kubectl"
fi

if ! command -v ansible-playbook &>/dev/null; then
  MISSING_DEPS="$MISSING_DEPS ansible-playbook"
fi

if ! command -v jq &>/dev/null; then
  MISSING_DEPS="$MISSING_DEPS jq"
fi

if ! command -v pip3 &>/dev/null; then
  MISSING_DEPS="$MISSING_DEPS pip3(python3-pip)"
fi

# Check for operator-sdk (macOS only requirement for OLM)
if [[ "$(uname)" == "Darwin" ]] && ! command -v operator-sdk &>/dev/null; then
  MISSING_DEPS="$MISSING_DEPS operator-sdk"
fi

# Exit if any required tools are missing
if [ -n "$MISSING_DEPS" ]; then
  echo "ERROR: Missing required dependencies:$MISSING_DEPS"
  echo ""
  echo "Please install missing dependencies:"
  echo ""
  echo "  Fedora/RHEL:"
  echo "    sudo dnf install ansible-core jq python3-pip"
  echo "    # kubectl must be installed from kubernetes repo or directly:"
  echo "    curl -LO \"https://dl.k8s.io/release/\$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl\""
  echo "    chmod +x kubectl && sudo mv kubectl /usr/local/bin/"
  echo ""
  echo "  Ubuntu/Debian:"
  echo "    sudo apt install ansible jq python3-pip"
  echo "    # kubectl:"
  echo "    curl -LO \"https://dl.k8s.io/release/\$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl\""
  echo "    chmod +x kubectl && sudo mv kubectl /usr/local/bin/"
  echo ""
  echo "  macOS:"
  echo "    # Install Homebrew if not present:"
  echo "    /bin/bash -c \"\$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)\""
  echo ""
  echo "    # Install dependencies:"
  echo "    brew install kubectl ansible jq python3 operator-sdk"
  exit 1
fi

# Install Python kubernetes library if missing
if ! python3 -c "import kubernetes" &>/dev/null; then
  echo "Installing Python kubernetes library..."
  pip3 install --user kubernetes
else
  echo "  ✓ Python kubernetes library already installed"
fi

# Public Galaxy collection intake is intentionally disabled.  This preflight
# checks only the reviewed local baseline and never substitutes an automatic
# network download when content is absent or changed.
if ! ansible-galaxy collection verify kubernetes.core &>/dev/null; then
  echo "ERROR: kubernetes.core is missing from the approved local collection baseline" >&2
  echo "      Automatic public Galaxy downloads are disabled. Review and stage content through an approved Private Automation Hub or internal mirror." >&2
  exit 1
fi

if ! python3 "$COLLECTION_VERIFIER" --lock "$COLLECTION_LOCK" --collection kubernetes.core; then
  echo "      Do not replace or refresh the collection automatically. See docs/collection-supply-chain.md." >&2
  exit 1
fi

echo "  ✓ All required dependencies found"
echo ""
