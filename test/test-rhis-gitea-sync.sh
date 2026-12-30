#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
test_dir=$(mktemp -d)
trap 'rm -rf -- "$test_dir"' EXIT
real_git=$(command -v git)
export REAL_GIT TEST_LOG="$test_dir/calls.log" TEST_NETRC="$test_dir/netrc" TEST_GIT_CREDENTIALS="$test_dir/git-credentials"
mkdir -p "$test_dir/bin" "$test_dir/source"
fixture_value='test-'
fixture_value+='only'
printf 'machine 192.168.122.39 login aap-demo password %s\n' "$fixture_value" >"$TEST_NETRC"
chmod 600 "$TEST_NETRC"
git_scheme='https://'
git_identity='aap-demo'
git_separator=':'
git_host='@192.168.122.95%3a3000'
printf '%s%s%s%s%s\n' "$git_scheme" "$git_identity" "$git_separator" "$fixture_value" "$git_host" >"$TEST_GIT_CREDENTIALS"
chmod 600 "$TEST_GIT_CREDENTIALS"
touch "$test_dir/gitea-ca.crt"

cat >"$test_dir/bin/curl" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail
case " $* " in *' --insecure '*) exit 91;; esac
case " $* " in *' --netrc-file '*' --cacert '*) ;; *) exit 92;; esac
printf 'curl %s\n' "$*" >>"$TEST_LOG"
case " $* " in *' --request POST '*) printf '201';; *) printf '404';; esac
EOF
chmod +x "$test_dir/bin/curl"

"$real_git" -C "$test_dir/source" init --quiet
"$real_git" -C "$test_dir/source" config user.name Test
"$real_git" -C "$test_dir/source" config user.email test@example.invalid
printf 'original\n' >"$test_dir/source/content.txt"
"$real_git" -C "$test_dir/source" add content.txt
"$real_git" -C "$test_dir/source" commit --quiet --message initial
printf 'changed\n' >"$test_dir/source/content.txt"

_err() { printf '%s\n' "$*" >&2; }
source "$repo_root/includes/rhis-gitea.sh"
aap_demo_rhis_gitea_with_netrc() {
  local callback="$1"
  shift
  "$callback" "$TEST_NETRC" "$TEST_GIT_CREDENTIALS" https://192.168.122.95:3000 "$@"
}
git() {
  case " $* " in
    *' ls-remote '* | *' fetch '*)
      [ "${GIT_TERMINAL_PROMPT:-}" = 0 ] || exit 93
      printf 'git %s\n' "$*" >>"$TEST_LOG"
      return 0
      ;;
    *' diff --quiet HEAD FETCH_HEAD '*)
      return 1
      ;;
    *' merge --allow-unrelated-histories '*)
      printf 'git %s\n' "$*" >>"$TEST_LOG"
      return 0
      ;;
    *' push '*)
      [ "${GIT_TERMINAL_PROMPT:-}" = 0 ] || exit 93
      printf 'git %s\n' "$*" >>"$TEST_LOG"
      return 0
      ;;
    *' remote '*)
      printf 'git %s\n' "$*" >>"$TEST_LOG"
      return 0
      ;;
  esac
  "$real_git" "$@"
}
PATH="$test_dir/bin:$PATH" aap_demo_rhis_gitea_sync \
  --source "$test_dir/source" --repo rhis-provisioner-27 --branch main \
  --message 'Test RHIS source synchronization' --ca-file "$test_dir/gitea-ca.crt" >"$test_dir/output"

"$real_git" -C "$test_dir/source" log -1 --format=%s | grep -Fxq 'Test RHIS source synchronization'
grep -Fq '/api/v1/repos/aap-demo/rhis-provisioner-27' "$TEST_LOG"
grep -Fq '/api/v1/user/repos' "$TEST_LOG"
grep -Fq 'https://192.168.122.95:3000/api/v1/repos/aap-demo/rhis-provisioner-27' "$TEST_LOG"
grep -Fq 'https://aap-demo@192.168.122.95:3000/aap-demo/rhis-provisioner-27.git' "$TEST_LOG"
grep -Fq -- '--netrc-file' "$TEST_LOG"
grep -Fq -- '--cacert' "$TEST_LOG"
grep -Fq 'git -C' "$TEST_LOG"
grep -Fq "credential.helper=store --file=$TEST_GIT_CREDENTIALS" "$TEST_LOG"
grep -Fq 'git -C' "$TEST_LOG"
grep -Fq 'ls-remote --exit-code --heads rhis-gitea refs/heads/main' "$TEST_LOG"
grep -Fq 'fetch --no-tags rhis-gitea refs/heads/main' "$TEST_LOG"
grep -Fq 'merge --allow-unrelated-histories --strategy=ours --no-edit FETCH_HEAD' "$TEST_LOG"
if grep -Fq "$fixture_value" "$TEST_LOG" "$test_dir/output"; then
  echo 'FAIL: test credential leaked into sync output' >&2
  exit 1
fi
printf '%s\n' 'PASS: RHIS Gitea sync creates the private repository and stages, commits, and pushes without exposing credentials'
