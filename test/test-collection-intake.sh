#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# The emergency path must never attempt a public-Galaxy install when the
# required collection is missing. All unrelated command checks are satisfied
# with harmless local stand-ins so the collection branch is reached.
mkdir -p "$TMP/bin"
for command in kubectl ansible-playbook jq pip3; do
  printf '#!/usr/bin/env bash\nexit 0\n' >"$TMP/bin/$command"
  chmod +x "$TMP/bin/$command"
done
cat >"$TMP/bin/ansible-galaxy" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"${GALAXY_CALL_LOG:?}"
exit 1
EOF
chmod +x "$TMP/bin/ansible-galaxy"

if PATH="$TMP/bin:$PATH" GALAXY_CALL_LOG="$TMP/galaxy-calls" bash "$ROOT/scripts/preflight-checks.sh" >"$TMP/output" 2>&1; then
  echo 'FAIL: preflight accepted a missing approved collection' >&2
  exit 1
fi
grep -Fq 'Automatic public Galaxy downloads are disabled' "$TMP/output"
grep -Fxq 'collection verify kubernetes.core' "$TMP/galaxy-calls"
if grep -q 'collection install' "$TMP/galaxy-calls"; then
  echo 'FAIL: preflight attempted to install from Galaxy' >&2
  exit 1
fi

if grep -q 'ansible-galaxy collection install' "$ROOT/addons/apme-eap/deploy.sh"; then
  echo 'FAIL: APME can still download collections automatically' >&2
  exit 1
fi
if rg -n --glob '*.sh' --glob '*.py' --glob '*.ps1' \
  'ansible-galaxy[[:space:]]+(collection|role)[[:space:]]+install|galaxy\.ansible\.com' \
  "$ROOT/scripts" "$ROOT/addons" "$ROOT/powershell" >/dev/null; then
  echo 'FAIL: executable project code still contains a public Galaxy intake path' >&2
  exit 1
fi
grep -Fq 'apme_pah_seed_apme_galaxy_servers: false' "$ROOT/addons/apme-eap/defaults.yml"
if grep -q 'galaxy\.ansible\.com' \
  "$ROOT/addons/apme-eap/playbooks/roles/apme_pah_integration/tasks/seed_apme_galaxy_servers.yml"; then
  echo 'FAIL: APME can still seed the public Galaxy endpoint' >&2
  exit 1
fi
for manifest in "$ROOT/requirements.yml" "$ROOT/addons/apme-eap/requirements.yml" \
  "$ROOT/fleet-reporting/ansible/requirements.yml"; do
  if grep -Eq "version:[[:space:]]*['\\\"]?[<>=~*]" "$manifest"; then
    echo "FAIL: mutable collection version in $manifest" >&2
    exit 1
  fi
done

echo 'PASS: public Galaxy intake is fail-closed and reviewed local baselines are required'
