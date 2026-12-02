#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
manifest="$(cat "${repo_root}/config/manifests/nfs-server.yaml")"
create_script="$(cat "${repo_root}/includes/crc-create.sh")"

if ! grep -q '__NFS_BACKING_STORAGE_SIZE__' <<<"$manifest"; then
  echo '✗ NFS manifest must expose its backing PVC size' >&2
  exit 1
fi
if ! grep -q 'NFS_BACKING_STORAGE_SIZE.*50Gi' <<<"$create_script"; then
  echo '✗ create flow must default the NFS backing PVC to 50Gi' >&2
  exit 1
fi

for cr in aap-minimal.yaml aap-minimal-rwx.yaml aap-minimal-noingress.yaml; do
  if ! grep -q 'file_storage_size: 30Gi' "${repo_root}/config/crs/${cr}"; then
    echo "✗ ${cr} must reserve 30Gi for Automation Hub content" >&2
    exit 1
  fi
done

if ! grep -q 'Existing NFS backing PVC.*required for Automation Hub content sync' <<<"$create_script"; then
  echo '✗ existing undersized NFS backing PVCs must fail before a PAH sync starts' >&2
  exit 1
fi
if ! grep -q '__NFS_BACKING_STORAGE_SIZE__' <<<"$create_script"; then
  echo '✗ create flow must render the configured NFS backing size' >&2
  exit 1
fi

full_demo_script="${repo_root}/aap-demo.sh"
full_demo_storage_check=$(sed -n '/^_full_demo_verify_existing_pah_storage()/,/^}$/p' "$full_demo_script")
setup_kubeconfig() { :; }
kubectl() {
  case "$*" in
    *nfs-backing-storage*) printf '%s' "${TEST_NFS_BACKING:-}" ;;
    *aap-hub-file-storage*) printf '%s' "${TEST_HUB_STORAGE:-}" ;;
  esac
}
eval "$full_demo_storage_check"

TEST_NFS_BACKING=5Gi
TEST_HUB_STORAGE=5Gi
if _full_demo_verify_existing_pah_storage >/dev/null 2>&1; then
  echo '✗ full-demo must refuse stale undersized PAH storage before syncing content' >&2
  exit 1
fi

TEST_NFS_BACKING=50Gi
TEST_HUB_STORAGE=30Gi
_full_demo_verify_existing_pah_storage >/dev/null

echo 'NFS storage size checks passed'
