#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEST_DIR="$(mktemp -d)"
trap 'rm -rf "$TEST_DIR"' EXIT

cat >"$TEST_DIR/aap-demo-v2" <<'PYTHON'
#!/usr/bin/env python3
import sys

print("retained-v2 " + " ".join(sys.argv[1:]))
PYTHON
chmod 700 "$TEST_DIR/aap-demo-v2"

output="$(PATH="$TEST_DIR:$PATH" bash "$REPO_ROOT/aap-demo.sh" v2 --help)"
[ "$output" = "retained-v2 --help" ]

echo "PASS: public installer delegates optional planning commands to retained aap-demo-v2"
