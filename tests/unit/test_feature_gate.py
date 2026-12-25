"""Regression coverage for Vault-backed, scoped feature acknowledgements."""

from __future__ import annotations

import os
import subprocess
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[2]


def _bash_environment() -> dict[str, str]:
    """Prefer Git Bash to the Windows WSL launcher for Bash fixture tests."""
    environment = os.environ.copy()
    if os.name != "nt":
        return environment
    git_bash = Path(environment.get("ProgramFiles", r"C:\Program Files")) / "Git" / "bin"
    if not (git_bash / "bash.exe").is_file():
        pytest.skip("Git Bash is required for Bash feature-gate fixtures on Windows")
    environment["PATH"] = f"{git_bash}{os.pathsep}{environment.get('PATH', '')}"
    return environment


def test_saved_consent_is_reused_but_environment_consent_is_not_persisted(tmp_path: Path) -> None:
    result = subprocess.run(
        [
            "bash",
            "-c",
            r"""
set -euo pipefail
vault_saved='satellite-manifest'
output_path="$1"
aap_demo_vault_get() { printf '%s\n' "$vault_saved"; }
aap_demo_vault_set() { printf '%s' "$2" >"$output_path"; }
source includes/feature-gate.sh
AAP_DEMO_FEATURE_CONSENT='portal-operator'
aap_demo_feature_consent_restore
_aap_demo_feature_consent_has satellite-manifest
aap_demo_feature_consent_remember lightspeed
test "$(<"$1")" = 'satellite-manifest,lightspeed'
test "$AAP_DEMO_FEATURE_CONSENT" = 'portal-operator,satellite-manifest'
""",
            "bash",
            str(tmp_path / "saved-consents"),
        ],
        cwd=ROOT,
        env=_bash_environment(),
        check=False,
        text=True,
        capture_output=True,
    )

    assert result.returncode == 0, result.stderr


def test_invalid_saved_consent_fails_closed() -> None:
    result = subprocess.run(
        [
            "bash",
            "-c",
            r"""
set -euo pipefail
aap_demo_vault_get() { printf '%s\n' 'all'; }
source includes/feature-gate.sh
if aap_demo_feature_consent_restore; then exit 1; fi
""",
        ],
        cwd=ROOT,
        env=_bash_environment(),
        check=False,
        text=True,
        capture_output=True,
    )

    assert result.returncode == 0
    assert "Invalid saved feature consent" in result.stderr


def test_full_demo_collects_safety_review_before_credential_prompts() -> None:
    script = (ROOT / "aap-demo.sh").read_text(encoding="utf-8")
    full_demo = script[
        script.index("cmd_full_demo() {") : script.index(
            "cmd_credentials() {", script.index("cmd_full_demo() {")
        )
    ]

    assert full_demo.index("_full_demo_collect_feature_consents || return 1") < full_demo.index(
        "if ! cmd_fleet auth status; then"
    )


def test_full_demo_collects_install_preferences_before_credential_prompts() -> None:
    script = (ROOT / "aap-demo.sh").read_text(encoding="utf-8")
    full_demo = script[
        script.index("cmd_full_demo() {") : script.index(
            "cmd_credentials() {", script.index("cmd_full_demo() {")
        )
    ]

    assert full_demo.index(
        '_full_demo_collect_install_preferences "$cluster_state" || return 1'
    ) < full_demo.index("if ! cmd_fleet auth status; then")


def test_automatic_capacity_recovery_never_waits_for_crc_confirmation() -> None:
    script = (ROOT / "aap-demo.sh").read_text(encoding="utf-8")
    recovery = script[
        script.index("_aap_demo_stop_crc_for_resize() {") : script.index(
            "_full_demo_auto_scale_apd_cpu() {"
        )
    ]

    assert "crc stop --force" in recovery
