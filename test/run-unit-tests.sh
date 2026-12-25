#!/usr/bin/env bash
set -uo pipefail

TEST_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PYTHON_RUNNER="${AAP_DEMO_PYTHON:-python3}"
FAILED=0
TOTAL=0

run_test() {
  local runner="$1"
  local test_file="$2"
  local test_root
  local real_kubectl real_ssh

  TOTAL=$((TOTAL + 1))
  printf '\n==> %s\n' "$(basename "$test_file")"
  test_root=$(mktemp -d "${TMPDIR:-/tmp}/aap-demo-unit.XXXXXX") || {
    echo "  FAILED: could not create an isolated test directory" >&2
    FAILED=$((FAILED + 1))
    return
  }
  mkdir -p "$test_root/home" "$test_root/config" "$test_root/cache" "$test_root/state" "$test_root/guard"
  # Capture the local parser binaries before installing guards.  A fixture may
  # explicitly use one through a narrow wrapper for an offline-only operation
  # (for example, `kubectl config` against its temporary kubeconfig).
  real_kubectl=$(command -v kubectl 2>/dev/null || true)
  real_ssh=$(command -v ssh 2>/dev/null || true)
  # Deny host-changing and network/provider commands by default. A test that
  # legitimately exercises one must install its own narrow mock before this
  # guard in PATH; otherwise an unexpected call is a test failure, never a
  # fallback to the shared host.
  local guarded_command
  for guarded_command in crc oc kubectl virsh ssh scp sftp curl wget aws az gcloud govc \
    systemctl firewall-cmd semanage setenforce; do
    # shellcheck disable=SC2016 # The generated guard resolves its own command name.
    printf '#!/usr/bin/env bash\nprintf "ERROR: unexpected non-live test command: %%s\\n" "$(basename "$0")" >&2\nexit 99\n' \
      >"$test_root/guard/$guarded_command"
    chmod 700 "$test_root/guard/$guarded_command"
  done
  local socket_supported=true
  if ! "$PYTHON_RUNNER" -c 'import socket; socket.socket().close()' >/dev/null 2>&1; then
    socket_supported=false
  fi
  # Per-test timeout so a single hanging test cannot stall the whole suite.
  # AAP_DEMO_TEST_TIMEOUT overrides the default (seconds).
  # Never let a non-live test inherit the user's Vault, kubeconfig, aap-demo
  # state, or XDG state.  Unset the aap-demo path overrides so code defaults
  # beneath this test's HOME; fixtures that exercise custom locations set their
  # own overrides explicitly.
  if ! env -u AAP_DEMO_DIR -u AAP_DEMO_CONFIG \
    HOME="$test_root/home" \
    XDG_CONFIG_HOME="$test_root/config" \
    XDG_CACHE_HOME="$test_root/cache" \
    XDG_STATE_HOME="$test_root/state" \
    KUBECONFIG="$test_root/kubeconfig" \
    PATH="$test_root/guard:$PATH" \
    AAP_DEMO_TEST_REAL_KUBECTL="$real_kubectl" \
    AAP_DEMO_TEST_REAL_SSH="$real_ssh" \
    AAP_DEMO_ALLOW_REMOTE_KUBECONFIG=false \
    AAP_DEMO_TEST_SOCKET_SUPPORTED="$socket_supported" \
    timeout "${AAP_DEMO_TEST_TIMEOUT:-120}" "$runner" "$test_file" </dev/null; then
    FAILED=$((FAILED + 1))
    echo "  FAILED or timed out: $(basename "$test_file")" >&2
  fi
  rm -rf -- "$test_root"
}

for test_file in "$TEST_DIR"/test-*.sh; do
  case "$(basename "$test_file")" in
    # Live tests require a running cluster with the addon deployed.
    test-live-idempotency.sh | test-keycloak-live.sh | test-ai-integrations-live.sh) continue ;;
  esac
  run_test bash "$test_file"
done

for test_file in "$TEST_DIR"/test-*.py; do
  case "$(basename "$test_file")" in
    test-ao-live-smoke.py) continue ;;
  esac
  run_test "$PYTHON_RUNNER" "$test_file"
done

echo ""
echo "Unit test files: $((TOTAL - FAILED)) passed, $FAILED failed, $TOTAL total"
[ "$FAILED" -eq 0 ]
