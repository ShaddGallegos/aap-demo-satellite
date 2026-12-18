#!/usr/bin/env bash
# Optional local reporting. Delivery defaults to a local capture mailbox; it
# never installs a mail relay or sends to the network by default.

if [ -n "${_AAP_DEMO_REPORTS_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_REPORTS_LOADED=1

_reports_dir() { printf '%s/reports' "${AAP_DEMO_DIR:-$HOME/.aap-demo}"; }

_reports_prepare_dir() {
  local directory
  directory=$(_reports_dir)
  (umask 077 && mkdir -p "$directory/outbox") || return 1
  chmod 700 "$directory" "$directory/outbox" || return 1
}

_reports_config() { printf '%s/config.json' "$(_reports_dir)"; }

_reports_html_url() {
  local path="$1"
  python3 - "$path" <<'PY'
from pathlib import Path
import sys
from urllib.parse import quote

print("file://" + quote(str(Path(sys.argv[1]).resolve())))
PY
}

_reports_print_html_link() {
  local path="$1" url
  url=$(_reports_html_url "$path") || {
    echo "  Open HTML report: $path"
    return 0
  }
  # OSC 8 makes the visible file URI clickable in supporting terminals. The
  # URI itself remains a usable copy-and-paste fallback everywhere else.
  printf '  Open HTML report: \033]8;;%s\a%s\033]8;;\a\n' "$url" "$url"
}

_reports_atomic_write() {
  local destination="$1" temporary
  temporary=$(umask 077 && mktemp "${destination}.tmp.XXXXXX") || return 1
  if ! cat >"$temporary" || ! chmod 600 "$temporary" || ! mv -f "$temporary" "$destination"; then
    rm -f "$temporary"
    return 1
  fi
}

_reports_generate() {
  local timestamp report_dir tracking html text enabled
  command -v python3 >/dev/null 2>&1 || {
    echo "ERROR: reports requires python3" >&2
    return 1
  }
  _reports_prepare_dir || return 1
  timestamp=$(date -u +%Y%m%dT%H%M%SZ)
  report_dir="$(_reports_dir)/$timestamp"
  (umask 077 && mkdir -p "$report_dir") || return 1
  chmod 700 "$report_dir"
  tracking="$report_dir/FIX_TRACKING.md"
  AAP_DEMO_STEWARD_TRACKING_FILE="$tracking" cmd_steward scan >&2 || return 1
  html="$report_dir/weekly-health-report.html"
  text="$report_dir/weekly-health-report.txt"
  enabled=$(_addons_list 2>/dev/null || true)
  if ! python3 "$SCRIPT_DIR/scripts/render-weekly-report.py" \
    --state "$(_steward_state_file)" --html "$html" --text "$text" \
    --enabled "$enabled" --available "${AVAILABLE_ADDONS:-}" --version "$(aap_demo_version_short)"; then
    rm -f "$report_dir/FIX_TRACKING.md" "$report_dir/weekly-health-report.html" \
      "$report_dir/weekly-health-report.txt"
    rmdir "$report_dir" 2>/dev/null || true
    return 1
  fi
  chmod 600 "$tracking" "$html" "$text"
  printf '%s\n' "$report_dir"
}

_reports_capture_email() {
  local report_dir="$1" outbox eml timestamp preferences
  preferences="$(_reports_dir)/preferences.json"
  if [ -f "$preferences" ] && ! jq -e '.capture_enabled == true' "$preferences" >/dev/null 2>&1; then
    echo "ERROR: Local report capture was declined during dashboard setup; reconfigure or zero-reset before enabling it." >&2
    return 1
  fi
  outbox="$(_reports_dir)/outbox"
  timestamp=$(basename "$report_dir")
  eml="$outbox/${timestamp}.eml"
  {
    printf 'From: aap-demo local reports <reports@localhost>\n'
    printf 'To: Local Capture Mailbox\n'
    printf 'Subject: AAP Demo weekly health report\n'
    printf 'MIME-Version: 1.0\n'
    printf 'Content-Type: multipart/alternative; boundary="aap-demo-report"\n\n'
    printf '%s\nContent-Type: text/plain; charset=UTF-8\n\n' '--aap-demo-report'
    cat "$report_dir/weekly-health-report.txt"
    printf '%s\nContent-Type: text/html; charset=UTF-8\n\n' '--aap-demo-report'
    cat "$report_dir/weekly-health-report.html"
    printf '%s--\n' '--aap-demo-report'
  } | _reports_atomic_write "$eml" || return 1
  printf '%s\n' "$eml"
}

_reports_capture_notification() {
  # Internal project notices are captured locally instead of being sent through
  # a desktop notifier or a network mail relay. Callers provide safe status
  # text only; credentials and other secret material never belong in a notice.
  local subject="$1" body="$2" outbox eml message_id
  case "$subject" in
    *$'\r'* | *$'\n'*)
      echo "ERROR: notification contains unsafe mail-header content" >&2
      return 2
      ;;
  esac
  _reports_prepare_dir || return 1
  outbox="$(_reports_dir)/outbox"
  message_id="$(date -u +%Y%m%dT%H%M%SZ)-$(printf '%04x%04x' "$RANDOM" "$RANDOM")"
  eml="$outbox/${message_id}.eml"
  {
    printf 'From: aap-demo notifications <notifications@localhost>\n'
    printf 'To: Local Capture Mailbox\n'
    printf 'Subject: %s\n' "$subject"
    printf 'MIME-Version: 1.0\n'
    printf 'Content-Type: text/plain; charset=UTF-8\n\n'
    printf '%s\n' "$body"
  } | _reports_atomic_write "$eml" || return 1
  printf '%s\n' "$eml"
}

_reports_send() {
  local report_dir html eml
  report_dir=$(_reports_generate) || return 1
  html="$report_dir/weekly-health-report.html"
  eml=$(_reports_capture_email "$report_dir") || return 1
  echo "✓ Report routed to Local Capture Mailbox: $eml"
  _reports_print_html_link "$html"
  echo "  No network email was sent. Configure an approved SMTP relay in a future delivery phase."
}

cmd_reports() {
  local action="${1:-generate}" report_dir
  if [ "${MAINTENANCE_RECONFIGURE:-false}" = true ]; then
    action=reconfigure
  fi
  case "$action" in
    generate)
      report_dir=$(_reports_generate) || return 1
      echo "✓ HTML report: $report_dir/weekly-health-report.html"
      echo "✓ Plain-text report: $report_dir/weekly-health-report.txt"
      _reports_print_html_link "$report_dir/weekly-health-report.html"
      echo "  Use the HTML report in a browser and print it to PDF when needed."
      ;;
    send) _reports_send ;;
    reconfigure)
      _reports_prepare_dir || return 1
      rm -f -- "$(_reports_dir)/preferences.json" || return 1
      echo "✓ Local capture mailbox preferences cleared; the dashboard will ask once on its next visit."
      ;;
    help | --help | -h)
      cat <<'EOF'
Usage: aap-demo reports [generate|send] [--reconfigure]

generate  Run sanitized, read-only health collection and create HTML/text reports.
send      Generate the report and route its RFC 5322 .eml message to Local Capture Mailbox.
--reconfigure  Clear only the one-time local-capture preference; preserve captured reports.

No SMTP relay, recipient, schedule, LLM, MCP tool, repair, or vendor ticket is
configured by this command. It cannot send mail off the local machine.
EOF
      ;;
    *)
      echo "ERROR: Unknown reports action: $action (use generate or send)" >&2
      return 2
      ;;
  esac
}
