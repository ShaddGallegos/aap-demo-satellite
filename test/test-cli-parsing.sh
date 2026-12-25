#!/usr/bin/env bash
# Regression tests for top-level and fleet subcommand parsing.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
AAP_DEMO_SH="${SCRIPT_DIR}/../aap-demo.sh"
test_home=$(mktemp -d)
config_test_dir=$(mktemp -d)
test_bin=""
cleanup() {
  rm -rf "$test_home" "$config_test_dir" "${test_bin:-}"
}
trap cleanup EXIT

output=""
if output=$(AAP_DEMO_CONFIG="$config_test_dir/missing" QUIET=true "$AAP_DEMO_SH" version destroy 2>&1); then
  echo "FAIL: version accepted an extra top-level command"
  exit 1
fi

if ! grep -q "Unknown argument for 'version': destroy" <<<"$output"; then
  echo "FAIL: version destroy did not report the extra command"
  echo "$output"
  exit 1
fi

echo "PASS: destroy is only accepted as a fleet subcommand"

if output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" fleet ssh ../1 2>&1); then
  echo "FAIL: Fleet SSH accepted an invalid node index"
  exit 1
fi
grep -q 'Fleet SSH requires a node index' <<<"$output"
echo "PASS: fleet ssh remains a nested subcommand and validates its node index"

output=$(QUIET=true "$AAP_DEMO_SH" preflight 2>&1) || true
if ! grep -q "aap-demo preflight" <<<"$output"; then
  echo "FAIL: preflight was not recognized as a top-level command"
  echo "$output"
  exit 1
fi

echo "PASS: preflight is recognized as a top-level command"

if ! output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" dependencies help 2>&1) \
  || ! grep -Fq 'Usage: aap-demo dependencies check|install' <<<"$output"; then
  echo "FAIL: dependency help should remain a local command" >&2
  echo "$output" >&2
  exit 1
fi
if output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" dependencies check no-such-target 2>&1); then
  echo "FAIL: dependencies accepted an unknown target" >&2
  exit 1
fi
grep -Fq 'ERROR: Unknown dependency target' <<<"$output"
if ! output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" dependencies check dashboard 2>&1) \
  || ! grep -Fq 'Dependencies for dashboard:' <<<"$output" \
  || ! grep -Fq 'available: python3' <<<"$output"; then
  echo "FAIL: dependencies check dashboard was not preserved as a nested target" >&2
  echo "$output" >&2
  exit 1
fi
echo "PASS: dependency resolution commands are parsed locally"

test_bin=$(mktemp -d)
cat >"$test_bin/python3" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$*"
EOF
chmod 700 "$test_bin/python3"
if ! output=$(PATH="$test_bin:$PATH" HOME="$test_home" QUIET=true "$AAP_DEMO_SH" dashboard --port 8766 --no-open 2>&1) \
  || ! grep -Fq -- '--port 8766' <<<"$output"; then
  echo "FAIL: dashboard did not accept an explicit independent port" >&2
  echo "$output" >&2
  exit 1
fi
if output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" status --port 8766 2>&1); then
  echo "FAIL: --port was accepted outside dashboard or scenario --RHIS" >&2
  exit 1
fi
grep -Fq -- '--port is supported only by dashboard and scenario --RHIS' <<<"$output"
echo "PASS: dashboard supports an explicit isolated local port"

if ! output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" steward help 2>&1) \
  || ! grep -Fq 'Usage: aap-demo steward' <<<"$output"; then
  echo "FAIL: steward help should not require a kubeconfig"
  echo "$output"
  exit 1
fi

echo "PASS: steward help is a local command"

if ! output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" reports help 2>&1) \
  || ! grep -Fq 'Usage: aap-demo reports' <<<"$output"; then
  echo "FAIL: reports help should not require a kubeconfig"
  echo "$output"
  exit 1
fi

echo "PASS: reports help is a local command"

if ! output=$(HOME="$test_home" AAP_DEMO_DIR="$test_home/aap-demo" QUIET=true "$AAP_DEMO_SH" support-bundle preview 2>&1) \
  || ! grep -Fq 'Support bundle preview' <<<"$output"; then
  echo "FAIL: support-bundle preview should be local and explicit"
  echo "$output"
  exit 1
fi

echo "PASS: support-bundle preview is a local command"

if ! output=$(HOME="$test_home" AAP_DEMO_DIR="$test_home/aap-demo" QUIET=true "$AAP_DEMO_SH" support-bundle create --output "$test_home/bundle" 2>&1) \
  || ! test -f "$test_home/bundle/manifest.json"; then
  echo "FAIL: support-bundle create did not preserve its action or output path"
  echo "$output"
  exit 1
fi

echo "PASS: support-bundle create accepts an explicit output path"

if ! output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" cloud help 2>&1) \
  || ! grep -Fq 'AWS, GCP, Azure, and VMware preflight make' <<<"$output" \
  || ! grep -Fq 'Topology diagrams: docs/cloud-provider-profiles.md' <<<"$output"; then
  echo "FAIL: cloud help should be a local command"
  echo "$output"
  exit 1
fi

echo "PASS: cloud planning help is a local command"

if ! output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" patch-lab plan windows 2>&1) \
  || ! grep -Fq 'PLAN ONLY: no update authority' <<<"$output"; then
  echo "FAIL: patch-lab plan should be a local, non-mutating command"
  echo "$output"
  exit 1
fi

echo "PASS: patch-lab planning remains a local command"

if output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" patch-lab prepare "$test_home/missing.json" --apply 2>&1); then
  echo "FAIL: patch-lab prepare accepted a missing profile"
  exit 1
fi
if ! grep -Fq 'Patch-lab profile does not exist' <<<"$output"; then
  echo "FAIL: patch-lab prepare did not preserve its profile path"
  echo "$output"
  exit 1
fi

echo "PASS: patch-lab prepare requires an explicit profile"

if output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" cloud preflight "$test_home/missing.json" 2>&1); then
  echo "FAIL: cloud preflight accepted a missing profile"
  exit 1
fi
if ! grep -Fq 'Cloud profile does not exist' <<<"$output"; then
  echo "FAIL: cloud preflight did not preserve its profile argument"
  echo "$output"
  exit 1
fi

echo "PASS: cloud preflight remains a local command until profile validation passes"

if output=$(HOME="$test_home" QUIET=true "$AAP_DEMO_SH" fleet auth status 2>&1); then
  echo "FAIL: unconfigured fleet auth status unexpectedly succeeded"
  exit 1
fi
if ! grep -q "Red Hat Customer Portal authentication: not configured" <<<"$output"; then
  echo "FAIL: fleet auth status was not routed as a nested subcommand"
  echo "$output"
  exit 1
fi
if grep -q "AAP Demo Status" <<<"$output"; then
  echo "FAIL: fleet auth status was routed to top-level status"
  echo "$output"
  exit 1
fi

echo "PASS: fleet auth status remains a nested subcommand"

parser=$(sed -n '/^# Parse command line arguments/,/^# Load saved config/p' "$AAP_DEMO_SH")
if ! grep -A12 '^    fleet)' <<<"$parser" | grep -q 'COMMAND" = "enable"' \
  || grep -E 'enable .* wire .* fleet .* version' <<<"$parser" >/dev/null; then
  echo "FAIL: fleet is not parsed as an enable/disable addon argument"
  exit 1
fi

echo "PASS: enable fleet preserves enable as the top-level command"

if ! grep -A7 '^    start | ssh)' <<<"$parser" | grep -q 'COMMAND" = "fleet"'; then
  echo "FAIL: fleet start is not preserved as a nested subcommand"
  exit 1
fi

echo "PASS: fleet start remains a nested subcommand"

if ! grep -Fq -- '--esd | --rhis)' <<<"$parser" \
  || ! grep -Fq -- '--RHIS)' <<<"$parser" \
  || ! grep -Fq 'ESD_CREATE=true' <<<"$parser" \
  || ! grep -Fq 'RHIS_SCENARIO=true' <<<"$parser"; then
  echo "FAIL: ESD create and simulated RHIS flags are not distinct" >&2
  exit 1
fi
if ! grep -Fq 'if [ "$COMMAND" = create ]; then' "$AAP_DEMO_SH" \
  || ! grep -Fq '_aap_demo_create_scenario_intake || exit $?' "$AAP_DEMO_SH" \
  || ! grep -Fq 'feature=esd-local-create' "$AAP_DEMO_SH" \
  || ! grep -Fq 'feature=full-demo-local-create' "$AAP_DEMO_SH" \
  || ! grep -Fq 'feature=satellite-local-create' "$AAP_DEMO_SH" \
  || ! grep -Fq 'feature=local-create' "$AAP_DEMO_SH"; then
  echo "FAIL: create scenarios do not share the upfront Vault-backed approval boundary" >&2
  exit 1
fi
echo "PASS: create scenarios share an upfront Vault-backed approval boundary"

if ! output=$(QUIET=true "$AAP_DEMO_SH" version --json 2>&1); then
  echo "FAIL: version --json did not succeed"
  echo "$output"
  exit 1
fi
if ! jq -e '.schema_version == 1 and .tool == "aap-demo" and (.version | type == "string") and (.build.commit | type == "string") and (.build.branch | type == "string") and (.build.built_at | type == "string") and (has("repo") | not) and (has("source") | not)' <<<"$output" >/dev/null; then
  echo "FAIL: version --json did not emit the documented non-secret schema"
  echo "$output"
  exit 1
fi

if output=$(QUIET=true "$AAP_DEMO_SH" preflight --json 2>&1); then
  echo "FAIL: preflight accepted unsupported --json output"
  exit 1
fi
if ! grep -q -- "--json is supported only by status, system-info, readiness, capabilities, check-integrations, and version" <<<"$output"; then
  echo "FAIL: invalid --json usage did not produce an actionable error"
  echo "$output"
  exit 1
fi

printf '%s\n' 'ADDONS=lightwell,gitea' >"$test_home/readiness-config"
if ! output=$(HOME="$test_home" AAP_DEMO_DIR="$test_home/aap-demo" AAP_DEMO_CONFIG="$test_home/readiness-config" QUIET=true "$AAP_DEMO_SH" readiness --json 2>"$test_home/readiness.stderr") \
  || ! jq -e '.schema_version == 1 and (.generated_at | type == "string") and (.observation.collector == "aap-demo readiness") and (.observation.cache == "none") and (.observation.checked | length == 2) and (.observation.not_checked | length == 3) and (.checks | type == "array") and (.summary | has("ready") and has("configured") and has("blocked")) and (.summary.configured == 2) and ([.checks[] | select(.state == "configured")] | length == 2)' <<<"$output" >/dev/null; then
  echo "FAIL: readiness should emit a local, machine-readable observation"
  echo "$output"
  exit 1
fi

if output=$(QUIET=true "$AAP_DEMO_SH" system-info --output 2>&1); then
  echo "FAIL: system-info accepted --output without a path"
  exit 1
fi
if ! grep -q -- "--output requires a value" <<<"$output"; then
  echo "FAIL: missing --output value did not produce an actionable error"
  echo "$output"
  exit 1
fi

echo "PASS: structured-output options are validated"

help_output=$(QUIET=true "$AAP_DEMO_SH" --help)
for command in deploy status readiness watch clean redeploy redeploy-all idle preflight dependencies diagnose steward reports support-bundle cloud \
  patch-lab must-gather wire config redhat-status update version help create destroy stop start \
  repair setup ssh kubeconfig system-info dashboard maintenance; do
  if ! grep -Eq "^[[:space:]]+${command}([[:space:]|]|\$)" <<<"$help_output"; then
    echo "FAIL: --help is missing command: $command"
    exit 1
  fi
done
for addon in fleet mcp-server ao ollama setup-pah portal portal-operator apme-eap \
  eda product-demos product-demo-satellite product-demo-infrastructure product-demo-eda rhel-leapp-upgrade pqc-readiness \
  opa local-cache openshift-delivery openshift-security openshift-quay openshift-acm; do
  if ! grep -Eq "^[[:space:]]+${addon}[[:space:]]" <<<"$help_output"; then
    echo "FAIL: --help is missing addon: $addon"
    exit 1
  fi
done
for text in \
  "fleet auth [configure|status|reset]" \
  "fleet add [count] --image <rhel9|rhel10|local-qcow2-path>" \
  "fleet register" \
  "fleet start" \
  "fleet ssh [index]" \
  "fleet rhc-connect" \
  "fleet list" \
  "fleet remove [count|name]" \
  "fleet destroy" \
  "--refresh-catalog" \
  "--purge-data" \
  "maintenance [--apply]" \
  "maintenance uninstall [--apply]" \
  "AAP_DEMO_UNINSTALL_CONFIRM=UNINSTALL" \
  "status --json" \
  "version --json" \
  "readiness [--json]" \
  "check-integrations --json" \
  "system-info [--redact] [--json] [--output FILE]" \
  "steward [scan|report] [--output FILE]" \
  "reports [generate|send] [--reconfigure]" \
  "patch-lab list | requirements PLATFORM | plan PLATFORM" \
  "patch-lab prepare FILE --apply" \
  "dashboard [--port PORT] [--no-open]" \
  "create --full-demo" \
  "create --lightwell" \
  "LIGHTWELL_APP_NODE=4 aap-demo enable lightwell --prepare" \
  "PRODUCT_DEMOS_ENABLE_EDA=true aap-demo enable product-demo-eda" \
  "RHEL_LEAPP_UPGRADE_PREPARE=true aap-demo enable rhel-leapp-upgrade" \
  "aap-demo gpu enable --apply" \
  "AO_LLM_PROVIDER=ollama|external|none" \
  "aap-demo fleet add 3 --image rhel9" \
  "aap-demo redeploy-all"; do
  if ! grep -Fq -- "$text" <<<"$help_output"; then
    echo "FAIL: --help is missing: $text"
    exit 1
  fi
done

echo "PASS: --help documents public commands, addons, options, and examples"

printf '%s\n' 'NAMESPACE=config-test' >"$config_test_dir/config"

if ! AAP_DEMO_CONFIG="$config_test_dir/config" QUIET=true "$AAP_DEMO_SH" version >/dev/null 2>&1; then
  echo "FAIL: config loading must work with the platform Bash version"
  exit 1
fi

echo "PASS: config loading works with the platform Bash version"
