#!/usr/bin/env bash
# Reconcile the opt-in cross-platform content catalog on a Satellite VM.
# This uses only Hammer's supported product/repository interface. It never
# imports a Foreman plugin, changes Satellite's installer configuration,
# synchronizes content, or provisions a target.

set -euo pipefail

profile="${1:-}"

_err() { printf 'ERROR: %s\n' "$*" >&2; }

[ -n "$profile" ] && [ -r "$profile" ] || {
  _err "Usage: 12-platform-content-catalog.sh PROFILE.json"
  exit 2
}

platform=$(jq -r '.platform // empty' "$profile")
authority=$(jq -r '.update_authority.kind // empty' "$profile")
enabled=$(jq -r '.satellite.enabled // false' "$profile")
organization=$(jq -r '.satellite.organization // empty' "$profile")
location=$(jq -r '.satellite.location // empty' "$profile")
product=$(jq -r '.satellite.product // empty' "$profile")
repository=$(jq -r '.satellite.repository // empty' "$profile")

case "$platform" in windows | oracle-linux | ubuntu | suse) ;; *)
  _err "Unsupported platform: $platform"
  exit 2
  ;;
esac
[ "$enabled" = true ] || {
  _err "Satellite catalog is not enabled in the profile"
  exit 2
}
for value in "$organization" "$location" "$product" "$repository"; do
  [[ "$value" =~ ^[[:print:]]+$ ]] && [[ "$value" != *$'\n'* ]] || {
    _err "Satellite catalog names must be non-empty single-line text"
    exit 2
  }
done

content_type="file"
upstream_url=""
case "$platform:$authority" in
  oracle-linux:satellite-custom-rpm | suse:satellite-custom-rpm)
    content_type="yum"
    upstream_url=$(jq -r '.update_authority.repository_baseurl // empty' "$profile")
    [[ "$upstream_url" =~ ^https://[^[:space:]]+$ ]] || {
      _err "A Satellite custom-RPM relay requires an HTTPS repository_baseurl"
      exit 2
    }
    ;;
  windows:microsoft-update | windows:wsus | oracle-linux:oracle-linux-yum | ubuntu:apt | ubuntu:landscape | suse:scc-rmt | suse:suse-manager)
    ;;
  *)
    _err "Unsupported authority '$authority' for $platform"
    exit 2
    ;;
esac

if hammer product info --organization "$organization" --name "$product" >/dev/null 2>&1; then
  printf '  ✓ Satellite product already exists: %s\n' "$product"
else
  hammer product create --organization "$organization" --name "$product" >/dev/null
  printf '  ✓ Created Satellite product: %s\n' "$product"
fi

products=$(hammer --output json product list --organization "$organization")
product_id=$(jq -er --arg name "$product" '
  .[] | select((.Name // .name) == $name) | (.Id // .ID // .id)
' <<<"$products" | head -n1) || {
  _err "Could not resolve the created Satellite product: $product"
  exit 1
}
repositories=$(hammer --output json repository list --product-id "$product_id")
repository_id=$(jq -er --arg name "$repository" '
  .[] | select((.Name // .name) == $name) | (.Id // .ID // .id)
' <<<"$repositories" | head -n1) || true

if [ -z "$repository_id" ]; then
  create_args=(repository create --organization "$organization" --product "$product" --name "$repository" --content-type "$content_type")
  [ -z "$upstream_url" ] || create_args+=(--url "$upstream_url")
  hammer "${create_args[@]}" >/dev/null
  printf '  ✓ Created %s repository: %s\n' "$content_type" "$repository"
else
  existing_type=$(jq -r --arg id "$repository_id" '
    .[] | select((.Id // .ID // .id | tostring) == $id) | (."Content Type" // .content_type // empty)
  ' <<<"$repositories" | head -n1)
  if [ -n "$existing_type" ] && [ "$existing_type" != "$content_type" ]; then
    _err "Existing repository '$repository' has content type '$existing_type', expected '$content_type'"
    exit 1
  fi
  if [ -n "$upstream_url" ]; then
    hammer repository update --id "$repository_id" --url "$upstream_url" >/dev/null
  fi
  printf '  ✓ Satellite repository already reconciled: %s\n' "$repository"
fi

printf '  ✓ Catalog is available in %s / %s (location: %s)\n' "$organization" "$product" "$location"
case "$content_type" in
  file)
    cat <<'EOF'
  Next: upload or synchronize customer-approved installation media, unattended
  configuration, drivers, and application artifacts into this file repository.
  A file repository is an artifact catalog; it does not emulate WSUS or APT.
EOF
    ;;
  yum)
    cat <<'EOF'
  Next: review the upstream certificate and GPG key in Satellite, then explicitly
  synchronize and publish this custom RPM repository through a Content View.
EOF
    ;;
esac
