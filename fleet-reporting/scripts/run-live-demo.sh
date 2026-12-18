#!/usr/bin/env bash
# Publish only four synthetic, allow-listed events to a local advisory triage
# service. It does not attempt SSH logins, sudo, account changes, crypto-policy
# changes, patches, network isolation, container actions, or cloud API calls.
set -euo pipefail

script_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
triage_url="${FLEET_TRIAGE_URL:-http://127.0.0.1:8182}"
mode="preview"

usage() {
  printf '%s\n' "Usage: $0 [--apply | --restore] [--triage-url URL]"
  printf '%s\n' '  --apply    Publish four synthetic advisory events; no managed host is changed.'
  printf '%s\n' '  --restore  Remove synthetic evidence only when the local reset API was explicitly enabled.'
}

while (($#)); do
  case "$1" in
    --apply) mode="apply" ;;
    --restore) mode="restore" ;;
    --triage-url)
      shift
      triage_url="${1:?--triage-url requires a URL}"
      ;;
    --help | -h)
      usage
      exit 0
      ;;
    *)
      usage >&2
      exit 2
      ;;
  esac
  shift
done

case "$triage_url" in
  http://127.0.0.1:* | https://*) ;;
  *)
    printf '%s\n' 'Refusing an unencrypted non-loopback triage URL.' >&2
    exit 2
    ;;
esac

if [[ "$mode" == "preview" ]]; then
  usage
  printf '%s\n' 'Preview: would publish suspicious activity, resource degradation, PQC drift, and CVE advisory evidence.'
  exit 0
fi

if [[ "$mode" == "restore" ]]; then
  curl --fail --silent --show-error --request POST "$triage_url/v1/reset-demo" >/dev/null
  printf '%s\n' 'Synthetic demo evidence was removed. No host configuration was changed.'
  exit 0
fi

for event_file in "$script_root"/events/*.json; do
  observed_at="$(date --utc +%Y-%m-%dT%H:%M:%SZ)"
  sed "s/OBSERVED_AT/$observed_at/" "$event_file" \
    | curl --fail --silent --show-error --request POST --header 'Content-Type: application/json' \
      --data-binary @- "$triage_url/v1/triage" >/dev/null
  printf 'Published %s\n' "$(basename "$event_file" .json)"
done

printf '%s\n' 'Synthetic advisory evidence is visible in the portal. Every recommendation requires human approval; no remediation was launched.'
