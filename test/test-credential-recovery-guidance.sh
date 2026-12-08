#!/usr/bin/env bash
# Keep credential-recovery documentation aligned with fail-closed implementation.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GUIDE="$REPO_ROOT/docs/credential-vault.md"
VAULT="$REPO_ROOT/includes/credential-vault.sh"
FLEET="$REPO_ROOT/includes/fleet-access.sh"
TRUST="$REPO_ROOT/includes/ssh-trust.sh"

for heading in \
  'Lost or unreadable Vault password file' \
  'Expired or rejected Red Hat token' \
  'Changed SSH host key' \
  'Missing Fleet private identity while Fleet nodes exist' \
  'Approved rotation plan'; do
  grep -Fq "$heading" "$GUIDE"
done

grep -Fq 'Do not overwrite the password file' "$GUIDE"
grep -Fq 'There is no generic unattended credential-rotation command' "$GUIDE"
grep -Fq 'Live rotation, external credential updates, and revocation are deliberately' "$GUIDE"
grep -Fq 'deferred until an authorized owner supplies the target environment' "$GUIDE"
grep -Fq 'Existing Vault password file is empty or unusable; it was not changed' "$VAULT"
grep -Fq 'Fleet nodes exist but their shared SSH key is missing; refusing to generate a replacement' "$FLEET"
grep -Fq 'managed SSH host key for ${host}:${port} does not match' "$TRUST"

echo "PASS: credential recovery guidance matches fail-closed Vault, Fleet, and SSH behavior"
