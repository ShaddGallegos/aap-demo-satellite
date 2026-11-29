#!/usr/bin/env bash
# Install the pinned non-Python validation binaries without sudo or a global
# package-manager mutation. Make targets put this directory first in PATH.

set -euo pipefail

SHFMT_VERSION="v3.13.1"
KUBECONFORM_VERSION="v0.8.0"
TOOLS_ROOT="${AAP_DEMO_VALIDATION_TOOLS_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/aap-demo/validation-tools}"
TOOLS_BIN="$TOOLS_ROOT/bin"

info() { printf 'validation-tools: %s\n' "$*"; }
fail() {
  printf 'validation-tools: ERROR: %s\n' "$*" >&2
  exit 1
}

sha256() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | awk '{print $1}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | awk '{print $1}'
  else
    fail "sha256sum or shasum is required to verify downloaded tools"
  fi
}

download_verified() {
  local url="$1" expected="$2" destination="$3" actual
  curl --fail --location --proto '=https' --tlsv1.2 --silent --show-error "$url" --output "$destination"
  actual=$(sha256 "$destination")
  [ "$actual" = "$expected" ] || fail "SHA-256 mismatch for $url"
}

platform() {
  case "$(uname -s):$(uname -m)" in
    Linux:x86_64) printf '%s\n' linux-amd64 ;;
    Linux:aarch64 | Linux:arm64) printf '%s\n' linux-arm64 ;;
    Darwin:x86_64) printf '%s\n' darwin-amd64 ;;
    Darwin:arm64 | Darwin:aarch64) printf '%s\n' darwin-arm64 ;;
    *) fail "no pinned validation-tool binaries for $(uname -s) $(uname -m)" ;;
  esac
}

shfmt_asset() {
  case "$1" in
    linux-amd64) printf '%s %s\n' "shfmt_${SHFMT_VERSION}_linux_amd64" 'fb096c5d1ac6beabbdbaa2874d025badb03ee07929f0c9ff67563ce8c75398b1' ;;
    linux-arm64) printf '%s %s\n' "shfmt_${SHFMT_VERSION}_linux_arm64" '32d92acaa5cd8abb29fc49dac123dc412442d5713967819d8af2c29f1b3857c7' ;;
    darwin-amd64) printf '%s %s\n' "shfmt_${SHFMT_VERSION}_darwin_amd64" '6feedafc72915794163114f512348e2437d080d0047ef8b8fa2ec63b575f12af' ;;
    darwin-arm64) printf '%s %s\n' "shfmt_${SHFMT_VERSION}_darwin_arm64" '9680526be4a66ea1ffe988ed08af58e1400fe1e4f4aef5bd88b20bb9b3da33f8' ;;
  esac
}

kubeconform_asset() {
  case "$1" in
    linux-amd64) printf '%s %s\n' 'kubeconform-linux-amd64.tar.gz' '9bc2bffbf71f261128533edaf912153948b7ff238f9a531ae6d34466ec287883' ;;
    linux-arm64) printf '%s %s\n' 'kubeconform-linux-arm64.tar.gz' '1f53fc8e81258197a35e8603054162a5af1de8c5af13746c71ab680d9534ed87' ;;
    darwin-amd64) printf '%s %s\n' 'kubeconform-darwin-amd64.tar.gz' '71dbc87ac9f24099a62b93570e65aa06312ba6ac8aea63b7f86e9d999edf5a92' ;;
    darwin-arm64) printf '%s %s\n' 'kubeconform-darwin-arm64.tar.gz' 'f84f4dfbebf4a6b0b230385fa065a39ea35e02608c2b50d025dcf64775a69d67' ;;
  esac
}

is_version() {
  local binary="$1" expected="$2" flag="$3" output
  [ -x "$binary" ] || return 1
  output=$("$binary" "$flag" 2>&1) || return 1
  [[ "$output" == *"$expected"* ]]
}

install_shfmt() {
  local target="$TOOLS_BIN/shfmt" platform_name asset checksum temporary
  is_version "$target" "$SHFMT_VERSION" -version && return 0
  platform_name=$(platform)
  read -r asset checksum < <(shfmt_asset "$platform_name")
  temporary=$(mktemp "${TMPDIR:-/tmp}/aap-demo-shfmt.XXXXXX")
  info "installing shfmt $SHFMT_VERSION in $TOOLS_BIN"
  if ! download_verified "https://github.com/mvdan/sh/releases/download/${SHFMT_VERSION}/${asset}" "$checksum" "$temporary"; then
    rm -f -- "$temporary"
    return 1
  fi
  if ! install -m 755 "$temporary" "$target"; then
    rm -f -- "$temporary"
    return 1
  fi
  rm -f -- "$temporary"
  is_version "$target" "$SHFMT_VERSION" -version || fail "installed shfmt does not report $SHFMT_VERSION"
}

install_kubeconform() {
  local target="$TOOLS_BIN/kubeconform" platform_name asset checksum archive temporary
  is_version "$target" "$KUBECONFORM_VERSION" -v && return 0
  platform_name=$(platform)
  read -r asset checksum < <(kubeconform_asset "$platform_name")
  archive=$(mktemp "${TMPDIR:-/tmp}/aap-demo-kubeconform.XXXXXX")
  temporary=$(mktemp -d "${TMPDIR:-/tmp}/aap-demo-kubeconform.XXXXXX")
  info "installing kubeconform $KUBECONFORM_VERSION in $TOOLS_BIN"
  if ! download_verified "https://github.com/yannh/kubeconform/releases/download/${KUBECONFORM_VERSION}/${asset}" "$checksum" "$archive" \
    || ! tar -xzf "$archive" -C "$temporary" kubeconform \
    || ! [ -f "$temporary/kubeconform" ] \
    || ! install -m 755 "$temporary/kubeconform" "$target"; then
    rm -f -- "$archive"
    rm -rf -- "$temporary"
    return 1
  fi
  rm -f -- "$archive"
  rm -rf -- "$temporary"
  is_version "$target" "$KUBECONFORM_VERSION" -v || fail "installed kubeconform does not report $KUBECONFORM_VERSION"
}

case "${1:-}" in
  --path)
    printf '%s\n' "$TOOLS_BIN"
    exit 0
    ;;
  "") ;;
  *) fail "usage: $0 [--path]" ;;
esac

command -v curl >/dev/null 2>&1 || fail "curl is required to install verified validation tools"
command -v tar >/dev/null 2>&1 || fail "tar is required to install kubeconform"
install -d -m 700 "$TOOLS_ROOT"
install -d -m 755 "$TOOLS_BIN"
install_shfmt
install_kubeconform
info "ready: shfmt $SHFMT_VERSION and kubeconform $KUBECONFORM_VERSION"
