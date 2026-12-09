#!/usr/bin/env bash
# Explicit operator acknowledgement for preview, experimental, and elevated-risk features.

if [ -n "${_AAP_DEMO_FEATURE_GATE_LOADED:-}" ]; then return 0; fi
_AAP_DEMO_FEATURE_GATE_LOADED=1
if ! declare -f _err >/dev/null 2>&1; then
  _err() { printf 'ERROR: %s\n' "$*" >&2; }
fi

_aap_demo_feature_consent_has() {
  local requested="$1" accepted="${AAP_DEMO_FEATURE_CONSENT:-}" item
  [ -n "$requested" ] || return 1
  IFS=',' read -r -a _aap_demo_feature_consent_items <<<"$accepted"
  for item in "${_aap_demo_feature_consent_items[@]}"; do
    [ "$item" = "$requested" ] && return 0
  done
  return 1
}

aap_demo_feature_gate() {
  local feature="$1" maturity="$2" notice="$3" answer

  case "$maturity" in
    experimental | preview | guarded) ;;
    *)
      _err "Unknown safety maturity for ${feature}: ${maturity}"
      return 2
      ;;
  esac

  echo ""
  printf 'SAFETY REVIEW — %s (%s)\n' "$feature" "${maturity^^}"
  printf '  %s\n' "$notice"
  echo "  This action is not a substitute for change approval, least-privilege access, or a tested rollback plan."

  if _aap_demo_feature_consent_has "$feature"; then
    echo "  ✓ Explicit non-interactive consent accepted for this feature."
    return 0
  fi

  if [ "${QUIET:-false}" = true ] || [ ! -t 0 ] || [ ! -r "${AAP_DEMO_SECRET_PROMPT_DEVICE:-/dev/tty}" ]; then
    _err "${feature} requires explicit operator consent"
    echo "  Re-run interactively and answer yes, or set AAP_DEMO_FEATURE_CONSENT=${feature}."
    echo "  Only name the reviewed feature; do not use a global bypass."
    return 1
  fi

  printf '  Continue with this reviewed feature? [y/N]: ' >"${AAP_DEMO_SECRET_PROMPT_OUTPUT:-/dev/tty}"
  IFS= read -r answer <"${AAP_DEMO_SECRET_PROMPT_DEVICE:-/dev/tty}" || answer=""
  case "$answer" in
    y | Y | yes | YES | Yes)
      echo "  ✓ Operator accepted the safety review."
      return 0
      ;;
    *)
      echo "  Declined. No changes were made."
      return 1
      ;;
  esac
}

aap_demo_addon_safety_gate() {
  local contract="$1" name maturity confirmation notice
  [ -r "$contract" ] || {
    _err "Addon safety contract is unreadable: $contract"
    return 1
  }
  name=$(jq -er '.name' "$contract") || return 1
  maturity=$(jq -er '.safety.maturity' "$contract") || return 1
  confirmation=$(jq -er '.safety.confirmation' "$contract") || return 1
  notice=$(jq -er '.safety.notice' "$contract") || return 1
  case "$confirmation" in
    none)
      [ "$maturity" = stable ] || printf 'SAFETY NOTICE — %s: %s\n' "$name" "$notice"
      ;;
    enable)
      aap_demo_feature_gate "$name" "$maturity" "$notice" || return 1
      ;;
    conditional)
      printf 'SAFETY NOTICE — %s: %s\n' "$name" "$notice"
      ;;
    *)
      _err "Unknown safety confirmation mode for ${name}: ${confirmation}"
      return 2
      ;;
  esac
}

# Review several profile-selected enablement contracts in one prompt. This is
# for a parent workflow before it switches to QUIET=true; standalone add-on
# commands continue to use aap_demo_addon_safety_gate above.
aap_demo_addon_safety_gate_batch() {
  local contract name maturity confirmation notice answer required
  local index
  local -a pending_names=() pending_maturities=() pending_notices=()

  for contract in "$@"; do
    [ -r "$contract" ] || {
      _err "Addon safety contract is unreadable: $contract"
      return 1
    }
    name=$(jq -er '.name' "$contract") || return 1
    maturity=$(jq -er '.safety.maturity' "$contract") || return 1
    confirmation=$(jq -er '.safety.confirmation' "$contract") || return 1
    notice=$(jq -er '.safety.notice' "$contract") || return 1
    case "$confirmation" in
      none)
        [ "$maturity" = stable ] || printf 'SAFETY NOTICE — %s: %s\n' "$name" "$notice"
        ;;
      enable)
        if ! _aap_demo_feature_consent_has "$name"; then
          pending_names+=("$name")
          pending_maturities+=("$maturity")
          pending_notices+=("$notice")
        fi
        ;;
      conditional)
        printf 'SAFETY NOTICE — %s: %s\n' "$name" "$notice"
        ;;
      *)
        _err "Unknown safety confirmation mode for ${name}: ${confirmation}"
        return 2
        ;;
    esac
  done

  [ "${#pending_names[@]}" -gt 0 ] || return 0
  echo ""
  for index in "${!pending_names[@]}"; do
    printf 'SAFETY REVIEW — %s (%s)\n' "${pending_names[$index]}" "${pending_maturities[$index]^^}"
    printf '  %s\n' "${pending_notices[$index]}"
  done
  echo "  These actions are not a substitute for change approval, least-privilege access, or a tested rollback plan."
  required=$(
    IFS=,
    echo "${pending_names[*]}"
  )

  if [ "${QUIET:-false}" = true ] || [ ! -t 0 ] || [ ! -r "${AAP_DEMO_SECRET_PROMPT_DEVICE:-/dev/tty}" ]; then
    _err "Explicit operator consent is required for: ${required}"
    echo "  Re-run interactively and answer yes, or set AAP_DEMO_FEATURE_CONSENT=${required}."
    echo "  Only name the reviewed features; do not use a global bypass."
    return 1
  fi

  printf '  Continue with all reviewed features? [y/N]: ' >"${AAP_DEMO_SECRET_PROMPT_OUTPUT:-/dev/tty}"
  IFS= read -r answer <"${AAP_DEMO_SECRET_PROMPT_DEVICE:-/dev/tty}" || answer=""
  case "$answer" in
    y | Y | yes | YES | Yes)
      echo "  ✓ Operator accepted all listed safety reviews."
      return 0
      ;;
    *)
      echo "  Declined. No changes were made."
      return 1
      ;;
  esac
}
