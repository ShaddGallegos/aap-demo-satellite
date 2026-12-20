"""Regression coverage for Grafana's retained-node zero-reset recovery."""

from __future__ import annotations

import base64
import importlib.util
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[2]


def _grafana_manage() -> Any:
    spec = importlib.util.spec_from_file_location(
        "grafana_manage", ROOT / "addons/grafana/manage.py"
    )
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def test_zero_reset_replaces_only_the_owned_guest_authorized_key(
    monkeypatch: Any, tmp_path: Path
) -> None:
    manage = _grafana_manage()
    public_key = "ssh-ed25519 " + base64.b64encode(b"a" * 32).decode("ascii") + " aap-demo"
    disk = tmp_path / "disk.qcow2"
    disk.touch()
    calls: list[tuple[str, ...]] = []

    monkeypatch.setattr(manage, "managed_ssh_public_key", lambda _key: public_key)
    monkeypatch.setattr(manage, "DISKS", tmp_path)

    def fake_run(*command: str, input_text: str | None = None) -> str:
        calls.append(command)
        if command[-3:] == ("getxattr", "/home/admin/.ssh/authorized_keys", "security.selinux"):
            return "system_u:object_r:ssh_home_t:s0\x00"
        if command[-3] == "upload":
            assert Path(command[-2]).read_bytes() == (public_key + "\n").encode()
        return ""

    monkeypatch.setattr(manage, "run", fake_run)

    manage.reconcile_guest_ssh_key(tmp_path, {"uuid": "disk"}, "/managed/fleet-key")

    assert calls == [
        (
            "sudo",
            "-n",
            "guestfish",
            "--ro",
            "-a",
            str(disk),
            "-i",
            "getxattr",
            "/home/admin/.ssh/authorized_keys",
            "security.selinux",
        ),
        (
            "sudo",
            "-n",
            "guestfish",
            "--rw",
            "-a",
            str(disk),
            "-i",
            "upload",
            calls[1][-2],
            "/home/admin/.ssh/authorized_keys",
        ),
        (
            "sudo",
            "-n",
            "guestfish",
            "--rw",
            "-a",
            str(disk),
            "-i",
            "chown",
            "1000",
            "1000",
            "/home/admin/.ssh/authorized_keys",
        ),
        (
            "sudo",
            "-n",
            "guestfish",
            "--rw",
            "-a",
            str(disk),
            "-i",
            "chmod",
            "0600",
            "/home/admin/.ssh/authorized_keys",
        ),
        (
            "sudo",
            "-n",
            "guestfish",
            "--ro",
            "-a",
            str(disk),
            "-i",
            "getxattr",
            "/home/admin/.ssh/authorized_keys",
            "security.selinux",
        ),
    ]


def test_grafana_configuration_resets_only_its_failed_unit_and_scopes_ingress() -> None:
    script = (ROOT / "addons/grafana/configure.sh").read_text(encoding="utf-8")

    assert "systemctl reset-failed grafana-server" in script
    assert script.index("systemctl reset-failed grafana-server") < script.index(
        "systemctl enable --now grafana-server"
    )
    assert "grafana_source='192.168.122.0/24'" in script
    assert "--add-rich-rule" in script
    assert "--remove-port=3000/tcp" in script
    assert "--add-port=3000/tcp" not in script
    assert "chown root:grafana /etc/grafana/provisioning/dashboards/aap-demo.yaml" in script
    assert "chmod 0640 /etc/grafana/provisioning/dashboards/aap-demo.yaml" in script
    assert "/etc/grafana/provisioning/{alerting,dashboards,datasources,notifiers,plugins}" in script
    assert "for _grafana_ready_attempt in $(seq 1 45)" in script
    assert "Grafana did not pass its local HTTPS health check within 90 seconds" in script
    assert '--resolve "grafana.demo.lab:3000:${ip}"' in script
    assert "https://127.0.0.1:3000/api/health" not in script
    manage = (ROOT / "addons/grafana/manage.py").read_text(encoding="utf-8")
    assert "sudo systemctl restart grafana-server" not in manage
    assert "--resolve grafana.demo.lab:3000:{address}" in manage
