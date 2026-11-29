#!/usr/bin/env bash
# Local addon-selection state helpers. The CLI owns command dispatch; this
# module owns only the compatible ADDONS= representation in AAP_DEMO_CONFIG.

if [ -n "${_AAP_DEMO_ADDON_STATE_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_ADDON_STATE_LOADED=1

_normalize_addon_name() {
  case "$1" in
    ao-eap) echo "ao" ;;
    gittea) echo "gitea" ;;
    *) echo "$1" ;;
  esac
}

_addons_config_file() {
  echo "$AAP_DEMO_CONFIG"
}

_addons_list() {
  local config _raw _addon _normalized _result=""
  config="$(_addons_config_file)"
  if [ -f "$config" ]; then
    _raw=$(grep '^ADDONS=' "$config" 2>/dev/null | cut -d= -f2 | tr ',' ' ')
    for _addon in $_raw; do
      _normalized=$(_normalize_addon_name "$_addon")
      case " $_result " in
        *" $_normalized "*) ;;
        *)
          if [ -n "$_result" ]; then
            _result="$_result $_normalized"
          else
            _result="$_normalized"
          fi
          ;;
      esac
    done
  fi
  echo "$_result"
}

_addons_save() {
  local addons="$1"
  local config
  config="$(_addons_config_file)"
  mkdir -p "$(dirname "$config")"
  if [ -f "$config" ] && grep -q '^ADDONS=' "$config"; then
    sed -i.bak "s/^ADDONS=.*/ADDONS=${addons}/" "$config" && rm -f "${config}.bak"
  else
    echo "ADDONS=${addons}" >>"$config"
  fi
}

_addons_add() {
  local addon="$1"
  local current
  addon=$(_normalize_addon_name "$addon")
  current=$(_addons_list)
  if echo "$current" | grep -qw "$addon"; then
    return
  fi
  if [ -n "$current" ]; then
    _addons_save "$(echo "$current $addon" | tr ' ' ',')"
  else
    _addons_save "$addon"
  fi
}

_addons_remove() {
  local addon="$1"
  local current new
  addon=$(_normalize_addon_name "$addon")
  current=$(_addons_list)
  new=$(echo "$current" | tr ' ' '\n' | grep -v "^${addon}$" | tr '\n' ',' | sed 's/,$//')
  _addons_save "$new"
}
