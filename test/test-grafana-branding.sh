#!/usr/bin/env bash
# Static regression checks for the self-contained Grafana visual baseline.
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
configure="$repo_root/addons/grafana/configure.sh"

grep -Fq 'default_theme = light' "$configure"
grep -Fq '"style":"light"' "$configure"
grep -Fq 'AAP Demo observability' "$configure"
grep -Fq 'aap-demo create --lightwell --sno' "$configure"
grep -Fq 'No telemetry data source is configured automatically' "$configure"
! grep -Eq 'https?://[^[:space:]]+\.(css|woff2?|ttf|png|jpg|svg)' "$configure"

printf '%s\n' 'PASS: Grafana starts with a self-contained, light local visual baseline'
