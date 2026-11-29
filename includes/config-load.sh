#!/usr/bin/env bash
# Safe loading for the non-secret shared aap-demo configuration file.

if [ -n "${_AAP_DEMO_CONFIG_LOAD_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_CONFIG_LOAD_LOADED=1

# Values in the shared config are inherited by every addon. Keep credentials in
# dedicated files or one-shot process environment variables instead of making
# them persistent in this broadly readable settings file.
aap_demo_config_key_allowed() {
  case "$1" in
    *_FILE | *_PATH)
      return 0
      ;;
  esac
  local upper_key
  upper_key="$(printf '%s' "$1" | tr '[:lower:]' '[:upper:]')"
  case "$upper_key" in
    *API_KEY* | *ACCESS_KEY* | *PRIVATE_KEY* | *TOKEN* | *PASSWORD* | *SECRET* | *CREDENTIAL*)
      return 1
      ;;
    *)
      return 0
      ;;
  esac
}

aap_demo_load_config() {
  local key value
  [ -f "$AAP_DEMO_CONFIG" ] || return 0

  while IFS='=' read -r key value || [ -n "$key" ]; do
    # Skip comments, empty lines, invalid variable names, and inline secrets.
    [[ "$key" =~ ^#.*$ || -z "$key" ]] && continue
    [[ "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || continue
    aap_demo_config_key_allowed "$key" || continue
    # Command-line environment variables take precedence over saved settings.
    if [ -z "${!key+x}" ]; then
      export "$key=$value"
    fi
  done <"$AAP_DEMO_CONFIG"
}
