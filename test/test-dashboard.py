#!/usr/bin/env python3
"""Tests for the local aap-demo dashboard."""

from __future__ import annotations

import importlib.util
import json
import os
import re
import signal
import socket
import stat
import subprocess
import sys
import tempfile
import threading
import time
import unittest
import base64
import urllib.error
import urllib.request
from pathlib import Path
from typing import Any
from unittest.mock import patch

REPO_ROOT = Path(__file__).resolve().parents[1]
SERVER_PATH = REPO_ROOT / "dashboard" / "server.py"
SPEC = importlib.util.spec_from_file_location("aap_demo_dashboard", SERVER_PATH)
assert SPEC and SPEC.loader
dashboard = importlib.util.module_from_spec(SPEC)
sys.modules[SPEC.name] = dashboard
SPEC.loader.exec_module(dashboard)


def fixture_inventory() -> dict[str, Any]:
    return {
        "addons": ["mcp-server", "ao", "ollama"],
        "api_keys": {"ao_llm": {"provider": "ollama"}},
        "pods": [
            {
                "namespace": "aap-operator",
                "name": "aap-mcp-server-abc",
                "phase": "Running",
                "ready_containers": 1,
                "total_containers": 1,
            },
            {
                "namespace": "automation-orchestrator",
                "name": "automation-orchestrator-ui-abc",
                "phase": "Running",
                "ready_containers": 1,
                "total_containers": 1,
            },
            {
                "namespace": "aap-demo-ollama",
                "name": "ollama-abc",
                "phase": "Running",
                "ready_containers": 1,
                "total_containers": 1,
            },
        ],
        "host": {"os": "Fedora Linux 44", "architecture": "x86_64"},
        "tool": {"version": "1.0.48", "v2_available": True},
        "cluster": {"state": "running", "vm": {"guest_os": "Red Hat Enterprise Linux 9.6"}},
        "storage": {
            "capacity_planning": {
                "actual_vm_disk_gib": 140,
                "actual_vm_used_gib": 110,
                "actual_vm_free_gib": 30,
                "configured_crc_disk_gib": 160,
                "recommended_vm_disk_gib": 160,
                "host_only_gib": 0,
                "needs_rebuild": True,
                "configured_not_applied": True,
                "addon_estimates": {
                    "mcp-server": {"vm_gib": 3, "host_gib": 0},
                    "portal": {"vm_gib": 8, "host_gib": 0},
                },
                "projected_vm_disk_gib": {
                    "mcp-server": 160,
                    "portal": 170,
                },
            }
        },
        "routes": [],
        "fleet": [
            {
                "index": 1,
                "hostname": "aap-fleet-node-1",
                "state": "running",
                "ssh_host": "127.0.0.1",
                "ssh_port": 2201,
                "username": "admin",
                "password": None,
            }
        ],
        "fleet_v2": [
            {
                "namespace": "aap-fleet",
                "name": "fleet-node-0",
                "state": "running",
                "ready": True,
                "pod_ip": "10.42.0.12",
            }
        ],
        "namespaces": [],
    }


class DashboardUnitTests(unittest.TestCase):
    def test_scenario_summary_identifies_the_esd_profile(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            (Path(directory) / "scenario.yaml").write_text(
                "scenario: esd\nphase: design\n",
                encoding="utf-8",
            )
            summary = dashboard.scenario_summary()
        self.assertEqual(summary["id"], "esd")
        self.assertEqual(summary["name"], "RHIS — Red Hat Infrastructure Standard")
        self.assertEqual(summary["phase"], "design")
        self.assertIn("Approved versioned", summary["profile"]["capabilities"][0])
        self.assertFalse(summary["workspace"]["external_actions"])

    def test_scenario_summary_reads_the_v2_state_path_and_labels_a_fixture(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            state_root = Path(directory) / "state"
            fixture_path = state_root / "aap-demo" / "scenario.yaml"
            fixture_path.parent.mkdir(parents=True)
            fixture_path.write_text("scenario: esd\nphase: synthetic-fixture\n", encoding="utf-8")
            with patch.dict(
                os.environ,
                {"XDG_STATE_HOME": str(state_root)},
                clear=True,
            ):
                summary = dashboard.scenario_summary()
        self.assertEqual(summary["id"], "esd")
        self.assertEqual(summary["phase"], "synthetic-fixture")
        self.assertEqual(summary["workspace"]["phase"], "synthetic-fixture")
        self.assertEqual(summary["workspace"]["lifecycle"][1]["state"], "ready")

    def test_rhis_catalog_exposes_only_non_executing_release_planning_metadata(self) -> None:
        catalog = dashboard.rhis_catalog()
        self.assertFalse(catalog["installed"])
        self.assertEqual(catalog["items"][0]["script"], "build_aap_controller.sh")
        self.assertEqual(catalog["items"][0]["configuration"][0]["type"], "select")
        self.assertIn("aap-2-6", {release["id"] for release in catalog["releases"]})
        self.assertIn("satellite-capsule", {item["id"] for item in catalog["items"]})
        self.assertNotIn("password", str(catalog["items"]).lower())
        self.assertIn("No RHIS image may be pulled", catalog["message"])

    def test_dashboard_saves_a_non_secret_rhis_environment_without_external_actions(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            app = dashboard.DashboardApp(REPO_ROOT, 0)
            request = {
                "environment_name": "idm-lab",
                "item_id": "identity",
                "release_id": "aap-2-6",
                "values": {
                    "hostname": "idm.lab.example",
                    "replica_plan": "primary-only",
                },
            }
            saved = app.save_rhis_environment(request)
            path = Path(directory) / "rhis-environments" / "idm-lab.env.yml"
            document = json.loads(path.read_text(encoding="utf-8"))

            self.assertFalse(saved["reused"])
            self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o600)
            self.assertEqual(document["release"]["id"], "aap-2-6")
            self.assertEqual(document["variables"]["hostname"], "idm.lab.example")
            self.assertFalse(document["governance"]["external_actions_allowed"])
            self.assertFalse(document["governance"]["image_pull_allowed"])
            self.assertEqual(
                dashboard.rhis_environments(),
                [
                    {
                        "environment": "idm-lab",
                        "item_id": "identity",
                        "phase": "2 — Identity",
                        "release_id": "aap-2-6",
                        "aap_version": "2.6",
                    }
                ],
            )
            self.assertTrue(app.save_rhis_environment(request)["reused"])
            with self.assertRaisesRegex(ValueError, "non-secret"):
                app.save_rhis_environment(
                    {
                        **request,
                        "environment_name": "secret-idm",
                        "values": {
                            **request["values"],
                            "hostname": "password.example",
                        },
                    }
                )

    def test_rhis_catalog_rejects_secret_bearing_browser_fields(self) -> None:
        unsafe_item = dict(dashboard.RHIS_CATALOG_ITEMS[0])
        unsafe_item["configuration"] = (
            {
                "id": "admin_password",
                "label": "Administrator password",
                "type": "text",
                "default": "example",
            },
        )
        with patch.object(dashboard, "RHIS_CATALOG_ITEMS", (unsafe_item,)):
            self.assertIsNone(dashboard.browser_safe_rhis_catalog_items())

    def test_dashboard_saves_a_multi_system_rhis_environment_with_vault_references(self) -> None:
        shared_values = {
            "target_mode": "create-new",
            "dns_domain": "lab.example.test",
            "dns_servers": "192.0.2.53,192.0.2.54",
            "network_cidr": "192.0.2.0/24",
            "gateway_ipv4": "192.0.2.1",
            "admin_user": "rhis-admin",
            "ssh_user": "rhis-admin",
            "ssh_vault_reference": "aap_demo.rhis.ssh",
            "service_user": "rhis-svc",
            "service_vault_reference": "aap_demo.rhis.service",
        }
        generic = {
            "component_topology": "single-node",
            "component_node_count": "1",
            "node_addressing": "static",
        }
        request = {
            "environment_name": "automation-lab",
            "release_id": "aap-2-6",
            "requested_action": "install",
            "component_ids": ["identity", "satellite", "aap-controller"],
            "shared_values": shared_values,
            "component_values": {
                "identity": {
                    **generic,
                    "node_hostname_prefix": "idm",
                    "first_node_ipv4": "192.0.2.10",
                    "hostname": "idm.lab.example.test",
                    "replica_plan": "primary-only",
                },
                "satellite": {
                    **generic,
                    "node_hostname_prefix": "satellite",
                    "first_node_ipv4": "192.0.2.20",
                    "hostname": "satellite.lab.example.test",
                    "content_mode": "connected",
                },
                "aap-controller": {
                    **generic,
                    "node_hostname_prefix": "aap",
                    "first_node_ipv4": "192.0.2.30",
                    "topology": "single-node",
                    "hostname": "controller.lab.example.test",
                },
            },
            "connections": ["identity-to-satellite", "satellite-to-aap-controller"],
        }
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            app = dashboard.DashboardApp(REPO_ROOT, 0)
            saved = app.save_rhis_environment(request)
            document = json.loads(
                (Path(directory) / "rhis-environments" / "automation-lab.env.yml").read_text(
                    encoding="utf-8"
                )
            )
            self.assertEqual(saved["component_ids"], request["component_ids"])
            self.assertEqual(document["schema_version"], 2)
            self.assertEqual(document["requested_action"], "install")
            self.assertEqual(
                document["shared_variables"]["ssh_vault_reference"],
                "aap_demo.rhis.ssh",
            )
            self.assertEqual(
                [component["id"] for component in document["components"]],
                request["component_ids"],
            )
            self.assertFalse(document["governance"]["external_actions_allowed"])
            with self.assertRaisesRegex(ValueError, "Vault reference"):
                app.save_rhis_environment(
                    {
                        **request,
                        "environment_name": "unsafe-reference",
                        "shared_values": {
                            **shared_values,
                            "ssh_vault_reference": "private-key-value",
                        },
                    }
                )

    def test_dashboard_persists_only_a_valid_local_scenario_approval(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        completed = subprocess.CompletedProcess(["bash"], 0, "", "")
        with patch.object(dashboard.subprocess, "run", return_value=completed) as run:
            record = app.record_scenario_approval(
                {
                    "roadmap_id": "RM-AUTO-01",
                    "scenario": "esd",
                    "boundary": "local",
                    "decision": "approved",
                }
            )
        self.assertEqual(record["decision"], "approved")
        self.assertFalse(record["external_actions"])
        self.assertEqual(app.scenario_approval_payload()["current"], record)
        self.assertGreater(run.call_count, 1)
        with self.assertRaisesRegex(Exception, "boundary"):
            app.record_scenario_approval(
                {
                    "roadmap_id": "RM-AUTO-01",
                    "scenario": "esd",
                    "boundary": "live",
                    "decision": "approved",
                }
            )

    def test_dashboard_loads_only_current_redacted_rhis_approval_evidence(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        evidence = {
            "roadmap_id": "RM-AUTO-01",
            "scenario": "rhis",
            "boundary": "local",
            "approved": True,
            "expires_at": "2026-12-19T00:00:00Z",
            "external_actions": False,
        }
        completed = subprocess.CompletedProcess(["python"], 0, json.dumps(evidence), "")
        with patch.object(dashboard.subprocess, "run", return_value=completed) as run:
            payload = app.scenario_approval_payload(load_persisted=True)
        self.assertEqual(payload["current"]["decision"], "approved")
        self.assertFalse(payload["current"]["external_actions"])
        self.assertIn("approval-status", run.call_args.args[0])
        self.assertNotIn("password", " ".join(run.call_args.args[0]).lower())

    def test_scenario_summary_exposes_the_selected_profile_capabilities(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            Path(directory, "scenario.yaml").write_text("scenario: poc\nphase: design\n")
            summary = dashboard.scenario_summary()
        self.assertEqual(summary["id"], "poc")
        self.assertEqual(summary["phase"], "design")
        self.assertIn("Acceptance-criteria", summary["profile"]["capabilities"][0])
        self.assertEqual(summary["workspace"]["lifecycle"][0]["state"], "complete")

    def test_operation_state_persists_only_redacted_contract_metadata(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            record_path = Path(directory) / "operation-state.json"
            operation = dashboard.OperationState(record_path=record_path)
            operation.begin(
                "0123456789abcdef",
                "environment-blueprint",
                "deploy",
                "password=must-not-be-persisted",
            )
            operation.complete(
                "0123456789abcdef",
                success=False,
                message="token=must-not-be-persisted",
                output="Authorization: Bearer must-not-be-persisted",
                error_category="command-failed",
            )
            persisted = json.loads(record_path.read_text(encoding="utf-8"))
            history = next((Path(directory) / "operation-history").glob("*.json"))
            archived = json.loads(history.read_text(encoding="utf-8"))
            mode = stat.S_IMODE(record_path.stat().st_mode)
            history_mode = stat.S_IMODE(history.stat().st_mode)

        self.assertEqual(mode, 0o600)
        self.assertEqual(history_mode, 0o600)
        self.assertEqual(persisted["state"], "failed")
        self.assertEqual(persisted["error_category"], "command-failed")
        self.assertEqual(
            persisted["next_action"], "Review redacted local output and retry explicitly when safe"
        )
        self.assertNotIn("message", persisted)
        self.assertNotIn("output", persisted)
        self.assertNotIn("must-not-be-persisted", json.dumps(persisted))
        self.assertNotIn("must-not-be-persisted", json.dumps(archived))
        self.assertEqual(operation.snapshot()["state"], "failed")

    def test_operation_state_rejects_invalid_and_terminal_transitions(self) -> None:
        operation = dashboard.OperationState()
        with self.assertRaisesRegex(ValueError, "idle -> succeeded"):
            operation.transition("succeeded")
        operation.begin("1111111111111111", "portal", "enable", "Preparing portal")
        operation.complete("1111111111111111", success=True, message="Done", output="")
        with self.assertRaisesRegex(ValueError, "succeeded -> running"):
            operation.transition("running")

    def test_operation_cancellation_waits_for_a_safe_checkpoint(self) -> None:
        operation = dashboard.OperationState()
        operation.begin("0123456789abcdef", "portal", "enable", "Preparing portal")
        operation.request_cancellation()
        self.assertEqual(operation.snapshot()["state"], "cancellation_requested")
        self.assertTrue(operation.is_active())
        self.assertFalse(operation.cancel_at_checkpoint("2222222222222222", "before-command"))
        self.assertTrue(operation.cancel_at_checkpoint("0123456789abcdef", "after-command"))
        snapshot = operation.snapshot()
        self.assertEqual(snapshot["state"], "cancelled")
        self.assertEqual(snapshot["error_category"], "cancelled")
        self.assertFalse(operation.is_active())
        with self.assertRaisesRegex(RuntimeError, "only while an operation is running"):
            operation.request_cancellation()

    def test_interrupted_operation_requires_review_on_restart(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            record_path = Path(directory) / "operation-state.json"
            record_path.write_text(
                json.dumps(
                    {
                        "schema_version": 1,
                        "id": "0123456789abcdef",
                        "scope": "portal",
                        "action": "enable",
                        "state": "running",
                        "attempt": 1,
                        "error_category": None,
                        "next_action": "Observe the local operation status",
                        "started_at": "2026-12-17T19:00:00Z",
                        "completed_at": None,
                    }
                ),
                encoding="utf-8",
            )
            operation = dashboard.OperationState(record_path=record_path)
            persisted = json.loads(record_path.read_text(encoding="utf-8"))
        self.assertEqual(operation.snapshot()["state"], "recovery_required")
        self.assertEqual(persisted["state"], "recovery_required")
        self.assertEqual(persisted["error_category"], "internal-error")

    def test_fresh_inventory_bypasses_dashboard_cache(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        result = subprocess.CompletedProcess(
            ["aap-demo", "status", "--json"],
            0,
            json.dumps(fixture_inventory()),
            "",
        )
        with patch.object(app, "run_cli", return_value=result) as run_cli:
            self.assertEqual(app.inventory()["cluster"]["state"], "running")
            self.assertEqual(app.inventory()["cluster"]["state"], "running")
            self.assertEqual(app.inventory(fresh=True)["cluster"]["state"], "running")
        self.assertEqual(run_cli.call_count, 2)
        run_cli.assert_called_with("status", "--json")

    def test_security_status_is_opt_in_and_returns_a_bounded_summary(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        self.assertEqual(app.security_status_payload()["state"], "not_checked")
        fetched = {
            "state": "review",
            "version": "2.7",
            "support_phase": "Full Support",
            "last_updated": "2026-12-07T20:44:09Z",
            "advisories": 3,
            "new_open_cves": 2,
            "image_findings": 0,
            "source_url": dashboard.SECURITY_STATUS_SOURCE_URL,
            "details_url": dashboard.SECURITY_STATUS_DETAILS_URL.format(version="2.7"),
            "official_guidance_url": dashboard.RED_HAT_SECURITY_URL,
            "scope": "Fixture community summary.",
        }
        with patch.object(app, "_fetch_security_status", return_value=fetched) as fetch:
            refreshed = app.security_status_payload(refresh=True)
            cached = app.security_status_payload()
        fetch.assert_called_once_with("2.7")
        self.assertEqual(refreshed["advisories"], 3)
        self.assertEqual(cached["state"], "review")
        self.assertNotIn("credentials", cached)

    def test_security_status_validates_the_public_payload(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        document = {
            "version": "2.7",
            "support_phase": "Full Support",
            "last_updated": "2026-12-07T20:44:09Z",
            "advisories": [{"ignored": "detail"}],
            "open_issues": [{"ignored": "detail"}],
            "image_findings": [],
        }

        class Response:
            headers = {"Content-Length": "200"}

            def geturl(self) -> str:
                return dashboard.SECURITY_STATUS_DATA_URL.format(version="2.7")

            def read(self, _maximum: int) -> bytes:
                return json.dumps(document).encode()

            def __enter__(self) -> "Response":
                return self

            def __exit__(self, *_args: Any) -> None:
                return None

        with patch.object(dashboard, "build_opener") as build:
            build.return_value.open.return_value = Response()
            summary = app._fetch_security_status("2.7")
        self.assertEqual(summary["state"], "review")
        self.assertEqual(summary["advisories"], 1)
        self.assertEqual(summary["new_open_cves"], 1)
        self.assertNotIn("ignored", json.dumps(summary))

    def test_local_mail_and_preferences_are_private_and_do_not_render_html(self) -> None:
        with tempfile.TemporaryDirectory() as home:
            with patch.dict(os.environ, {"AAP_DEMO_DIR": home}, clear=False):
                app = dashboard.DashboardApp(REPO_ROOT, 0)
                self.assertEqual(
                    app.report_preferences(), {"configured": False, "capture_enabled": False}
                )
                self.assertTrue(app.set_report_preferences(True)["capture_enabled"])
                preferences = Path(home) / "reports/preferences.json"
                self.assertEqual(preferences.stat().st_mode & 0o777, 0o600)
                outbox = Path(home) / "reports/outbox"
                outbox.mkdir()
                message = outbox / "20261125T010203Z.eml"
                message.write_text(
                    "Subject: ignored\nMIME-Version: 1.0\nContent-Type: text/plain\n\n"
                    "password=fixture-secret\n<script>ignored</script>\n",
                    encoding="utf-8",
                )
                payload = app.mail_payload()
                self.assertEqual(payload["messages"][0]["id"], "20261125T010203Z")
                self.assertEqual(payload["messages"][0]["subject"], "ignored")
                rendered = app.mail_message("20261125T010203Z")
                self.assertEqual(rendered["subject"], "ignored")
                self.assertNotIn("fixture-secret", rendered["text"])
                self.assertIn("<script>ignored</script>", rendered["text"])
                notification = outbox / "20261125T010204Z-deadbeef.eml"
                notification.write_text(
                    "Subject: Credential renewal required\nContent-Type: text/plain\n\n"
                    "token=notification-secret\n",
                    encoding="utf-8",
                )
                payload = app.mail_payload()
                self.assertEqual(payload["messages"][0]["subject"], "Credential renewal required")
                rendered = app.mail_message("20261125T010204Z-deadbeef")
                self.assertNotIn("notification-secret", rendered["text"])
                with self.assertRaises(ValueError):
                    app.mail_message("../outside")

    def test_gitea_link_is_allowlisted_and_exposes_no_credentials(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "state.json"
            document = {
                "domain": "aap-demo-gitea",
                "provisioned": True,
                "url": "https://192.168.122.55:3000",
                "password": "omitted",  # pragma: allowlist secret
            }
            with patch.dict(os.environ, {"AAP_DEMO_GITEA_DIR": directory}):
                path.write_text(json.dumps(document))
                services = dashboard.gitea_services()
                self.assertEqual(services[0]["url"], document["url"])
                self.assertNotIn("password", services[0])
                for url in (
                    "javascript:alert(1)",
                    "https://user:secret@192.168.122.55:3000",  # pragma: allowlist secret
                    "http://192.168.122.55:3000",
                    "https://192.168.122.55:3000/arbitrary",
                ):
                    document["url"] = url
                    path.write_text(json.dumps(document))
                    with self.assertRaises(RuntimeError):
                        dashboard.gitea_services()

    def test_grafana_link_is_allowlisted_without_auth_fields(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "state.json"
            document = {
                "domain": "aap-demo-grafana",
                "provisioned": True,
                "url": "https://192.168.122.56:3000",
            }
            with patch.dict(os.environ, {"AAP_DEMO_GRAFANA_DIR": directory}):
                path.write_text(json.dumps(document))
                services = dashboard.grafana_services()
                self.assertEqual(services[0]["url"], document["url"])
                self.assertEqual(
                    services, [{"name": "Local Grafana · Fedora 45 VM", "url": document["url"]}]
                )
                for url in (
                    "javascript:alert(1)",
                    "https://" + "user" + "@192.168.122.56:3000",
                    "http://192.168.122.56:3000",
                    "https://192.168.122.56:3000/arbitrary",
                    "https://192.168.122.56:3001",
                ):
                    document["url"] = url
                    path.write_text(json.dumps(document))
                    with self.assertRaises(RuntimeError):
                        dashboard.grafana_services()

    def test_lightwell_service_links_are_whitelisted_without_claiming_runtime_health(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "lightwell/services.json"
            path.parent.mkdir()
            path.write_text(
                json.dumps(
                    {
                        "services": [
                            {
                                "name": "Gitea CI",
                                "url": "https://git.example.test",
                                "token": "not-returned",
                            },
                        ]
                    }
                )
            )
            with patch.dict(os.environ, {"AAP_DEMO_DIR": directory}):
                self.assertEqual(
                    dashboard.lightwell_services(),
                    [
                        {"name": "Gitea CI", "url": "https://git.example.test"},
                    ],
                )
                for url in ("javascript:alert(1)", "https://user:secret@git.example.test"):
                    path.write_text(json.dumps({"services": [{"name": "Gitea", "url": url}]}))
                    with self.assertRaises(RuntimeError):
                        dashboard.lightwell_services()

    def setUp(self) -> None:
        self.catalog = dashboard.load_catalog(REPO_ROOT)
        self.addons = {addon["id"]: addon for addon in self.catalog["addons"]}

    def test_catalog_exposes_required_safety_contracts(self) -> None:
        self.assertEqual(self.addons["portal-operator"]["safety"]["maturity"], "preview")
        self.assertEqual(self.addons["portal"]["safety"]["confirmation"], "conditional")
        self.assertNotIn("password", self.addons["portal-operator"]["safety"])

    def test_catalog_uses_the_versioned_capability_registry(self) -> None:
        self.assertEqual(self.addons["fleet"]["command_surface"], "v2-native")
        self.assertEqual(self.addons["product-demos"]["command_surface"], "v2-legacy")
        self.assertEqual(self.addons["grafana"]["command_surface"], "legacy-only")

    def test_status_evidence_never_marks_saved_configuration_as_verified(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        inventory = fixture_inventory()
        inventory["addons"] = ["fleet-reporting", "mcp-server"]
        app.inventory = lambda: inventory
        payload = app.status_payload()
        addons = {addon["id"]: addon for addon in payload["addons"]}
        self.assertEqual(addons["fleet-reporting"]["evidence_category"], "configured")
        self.assertEqual(addons["mcp-server"]["evidence_category"], "reachable")
        evidence = {(item["subject"], item["category"]) for item in payload["evidence"]}
        self.assertIn(("addon:fleet-reporting", "configured"), evidence)
        self.assertIn(("addon:mcp-server", "reachable"), evidence)

    @unittest.skipIf(os.name == "nt", "POSIX desktop PATH handling")
    def test_cli_finds_user_crc_with_desktop_path(self) -> None:
        with tempfile.TemporaryDirectory() as home:
            bindir = Path(home) / ".local/bin"
            bindir.mkdir(parents=True)
            crc = bindir / "crc"
            crc.write_text("#!/bin/sh\nprintf 'fixture CRC\\n'\n", encoding="utf-8")
            crc.chmod(0o700)
            cli = Path(home) / "aap-demo.sh"
            cli.write_text("#!/bin/sh\nexec crc version\n", encoding="utf-8")
            cli.chmod(0o700)
            app = dashboard.DashboardApp(REPO_ROOT, 0)
            app.cli = cli
            with patch.dict(os.environ, {"HOME": home, "PATH": "/usr/bin:/bin"}, clear=True):
                result = app.run_cli("version")
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stdout.strip(), "fixture CRC")

    @unittest.skipIf(os.name == "nt", "POSIX desktop PATH handling")
    def test_cli_preserves_existing_path_priority(self) -> None:
        with patch.dict(os.environ, {"PATH": "/opt/custom/bin:/usr/bin"}, clear=True):
            environment = dashboard.DashboardApp.command_environment()
        self.assertEqual(environment["PATH"].split(os.pathsep)[:2], ["/opt/custom/bin", "/usr/bin"])

    def test_windows_cli_uses_native_powershell_with_separate_arguments(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        app.repo_root = REPO_ROOT / "checkout with spaces"
        with (
            patch.object(dashboard.sys, "platform", "win32"),
            patch.object(dashboard.subprocess, "run") as run,
        ):
            app.run_cli("status", "--json")
            command = run.call_args.args[0]
            self.assertEqual(
                command,
                [
                    "powershell.exe",
                    "-NoProfile",
                    "-NonInteractive",
                    "-ExecutionPolicy",
                    "Bypass",
                    "-File",
                    str(app.repo_root / "powershell/aap-demo.ps1"),
                    "status",
                    "--json",
                ],
            )
            self.assertEqual(run.call_args.kwargs["encoding"], "utf-8")
            self.assertEqual(run.call_args.kwargs["env"]["AAP_DEMO_DASHBOARD_COMMAND"], "1")
            self.assertNotIn("aap-demo.sh", " ".join(command))

    def test_windows_inventory_marks_unsupported_addons_and_rejects_operations(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        inventory = fixture_inventory()
        inventory["supported_addons"] = ["mcp-server", "portal"]
        app.inventory = lambda: inventory
        payload = app.status_payload()
        addons = {addon["id"]: addon for addon in payload["addons"]}
        self.assertTrue(any(service["id"] == "local-cluster" for service in payload["services"]))
        self.assertTrue(
            all("source" in service and "node" in service for service in payload["services"])
        )
        self.assertTrue(any(capability["id"] == "ao-eap" for capability in payload["capabilities"]))
        self.assertFalse(
            next(
                capability for capability in payload["capabilities"] if capability["id"] == "ao-eap"
            )["dashboard_action"]
        )
        self.assertTrue(addons["mcp-server"]["supported"])
        self.assertFalse(addons["ollama"]["supported"])
        with (
            patch.object(dashboard.sys, "platform", "win32"),
            patch.object(dashboard.threading.Thread, "start") as start,
        ):
            with self.assertRaisesRegex(RuntimeError, "not supported"):
                app.start_operation("ollama", "enable")
            start.assert_not_called()

    def test_windows_addon_operations_use_native_powershell(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        process = subprocess.CompletedProcess([], 0)
        with (
            patch.object(dashboard.sys, "platform", "win32"),
            patch.object(dashboard.subprocess, "Popen") as popen,
        ):
            popen.return_value.poll.return_value = 0
            popen.return_value.stdout = iter([])
            popen.return_value.wait.return_value = process.returncode
            app._execute_operation("test", "mcp-server", "enable")
            self.assertEqual(
                popen.call_args.args[0],
                [
                    "powershell.exe",
                    "-NoProfile",
                    "-NonInteractive",
                    "-ExecutionPolicy",
                    "Bypass",
                    "-File",
                    str(REPO_ROOT / "powershell/aap-demo.ps1"),
                    "enable",
                    "mcp-server",
                ],
            )
            self.assertEqual(popen.call_args.kwargs["encoding"], "utf-8")

    def test_fleet_terminal_runs_fixed_ssh_command_and_cleans_up(self) -> None:
        popen = subprocess.Popen
        commands: list[list[str]] = []
        fixture_material = "fleet-identity-fixture\n"

        def spawn(command: list[str], **kwargs: Any) -> subprocess.Popen[bytes]:
            commands.append(command)
            key_path = Path(command[command.index("-i") + 1])
            return popen(
                [
                    sys.executable,
                    "-u",
                    "-c",
                    "import pathlib,sys; p=pathlib.Path(sys.argv[1]); "
                    "print('shell-ready'); "
                    "print('private-key-available:' + str(p.read_text() == "
                    + repr(fixture_material)
                    + ")); print('received:' + sys.stdin.readline().strip())",
                    str(key_path),
                ],
                **kwargs,
            )

        def vault_get_file(command: list[str], timeout: float) -> None:
            self.assertNotIn(fixture_material, " ".join(command))
            self.assertIn("fleet_ssh_key_ensure false", command[2])
            self.assertIn("aap_demo_vault_get_file", command[2])
            self.assertEqual(timeout, dashboard.VAULT_HELPER_TIMEOUT_SECONDS)
            key_path = Path(command[-1])
            key_path.write_text(fixture_material, encoding="utf-8")
            os.chmod(key_path, 0o600)

        with tempfile.TemporaryDirectory() as temp_dir:
            with (
                patch.object(dashboard, "_run_bounded_process", side_effect=vault_get_file),
                patch.object(dashboard.subprocess, "Popen", side_effect=spawn),
            ):
                terminal = dashboard.FleetTerminal(Path(temp_dir) / "fleet", 2201)
            key_path = terminal._ssh_key_path
            self.assertIsNotNone(key_path)
            try:
                self.assertEqual(commands[0][-1], "admin@127.0.0.1")
                self.assertIn("StrictHostKeyChecking=yes", commands[0])
                self.assertNotIn("password", " ".join(commands[0]).lower())
                self.assertNotIn(fixture_material, " ".join(commands[0]))
                self.assertTrue(key_path.is_file())
                self.assertEqual(key_path.stat().st_mode & 0o777, 0o600)
                output = bytearray()
                deadline = time.monotonic() + 3
                while time.monotonic() < deadline:
                    result = terminal.exchange("", 100, 30)
                    output.extend(base64.b64decode(result["output"]))
                    if b"private-key-available:True" in output:
                        break
                    time.sleep(0.02)
                self.assertIn(b"private-key-available:True", output)
                self.assertTrue(key_path.is_file())

                result = terminal.exchange("hello-fleet\n", 100, 30)
                output.extend(base64.b64decode(result["output"]))
                deadline = time.monotonic() + 3
                while time.monotonic() < deadline and b"received:hello-fleet" not in output:
                    result = terminal.exchange("", 100, 30)
                    output.extend(base64.b64decode(result["output"]))
                    time.sleep(0.02)
                self.assertIn(b"received:hello-fleet", output)
                self.assertNotIn(fixture_material.encode(), output)
                terminal.process.wait(timeout=2)
                deadline = time.monotonic() + 2
                while time.monotonic() < deadline and key_path.exists():
                    time.sleep(0.02)
                self.assertFalse(key_path.exists())
            finally:
                terminal.close()
            self.assertIsNotNone(terminal.process.poll())
            self.assertFalse(key_path.exists())

    def test_fleet_terminal_cleans_key_when_vault_or_ssh_start_fails(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir) / "fleet"
            materialized: list[Path] = []

            def vault_failure(command: list[str], timeout: float) -> None:
                del timeout
                key_path = Path(command[-1])
                materialized.append(key_path)
                raise subprocess.CalledProcessError(1, command)

            with patch.object(dashboard, "_run_bounded_process", side_effect=vault_failure):
                with self.assertRaisesRegex(RuntimeError, "Vault"):
                    dashboard.FleetTerminal(root, 2201)
            self.assertEqual(len(materialized), 1)
            self.assertFalse(materialized[0].exists())

            def vault_success(command: list[str], timeout: float) -> None:
                del timeout
                key_path = Path(command[-1])
                materialized.append(key_path)
                key_path.write_text("synthetic-key\n", encoding="utf-8")
                os.chmod(key_path, 0o600)

            with (
                patch.object(dashboard, "_run_bounded_process", side_effect=vault_success),
                patch.object(dashboard.subprocess, "Popen", side_effect=OSError("ssh unavailable")),
            ):
                with self.assertRaisesRegex(OSError, "ssh unavailable"):
                    dashboard.FleetTerminal(root, 2201)
            self.assertEqual(len(materialized), 2)
            self.assertFalse(materialized[1].exists())

    def test_vault_helper_timeout_kills_descendants_and_cleans_temps(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            root = Path(temp_dir) / "fleet"
            helper = Path(temp_dir) / "slow-vault-helper.sh"
            plaintext = Path(temp_dir) / "vault-plaintext"
            late_mutation = Path(temp_dir) / "late-vault-mutation"
            group_file = Path(temp_dir) / "process-group"
            helper.write_text(
                "#!/usr/bin/env bash\n"
                "plain=$1; mutation=$2; group_file=$3\n"
                "trap 'rm -f \"$plain\"; exit 0' TERM\n"
                'printf \'%s\\n\' "$$" >"$group_file"\n'
                "printf 'synthetic fixture' >\"$plain\"\n"
                "(\n"
                "  trap '' TERM\n"
                "  sleep 30\n"
                '  printf late >"$mutation"\n'
                ") &\n"
                "wait\n",
                encoding="utf-8",
            )
            helper.chmod(0o700)
            real_bounded_process = dashboard._run_bounded_process
            processes: list[subprocess.Popen[Any]] = []
            real_popen = subprocess.Popen

            def capture_popen(*args: Any, **kwargs: Any) -> subprocess.Popen[Any]:
                process = real_popen(*args, **kwargs)
                processes.append(process)
                return process

            def run_slow_helper(_command: list[str], timeout: float) -> None:
                del timeout
                real_bounded_process(
                    [str(helper), str(plaintext), str(late_mutation), str(group_file)],
                    timeout=0.1,
                )

            try:
                with (
                    patch.object(dashboard.subprocess, "Popen", side_effect=capture_popen),
                    patch.object(dashboard, "_run_bounded_process", side_effect=run_slow_helper),
                ):
                    with self.assertRaisesRegex(RuntimeError, "Vault"):
                        dashboard.FleetTerminal._materialize_ssh_key(root)
                self.assertEqual(len(processes), 1)
                self.assertIsNotNone(processes[0].poll())
                self.assertFalse(plaintext.exists())
                self.assertFalse(late_mutation.exists())
                self.assertEqual(list(root.glob(".dashboard-ssh-key.*")), [])
                group_id = int(group_file.read_text(encoding="utf-8"))
                deadline = time.monotonic() + 2
                while time.monotonic() < deadline:
                    try:
                        os.killpg(group_id, 0)
                    except ProcessLookupError:
                        break
                    time.sleep(0.02)
                else:
                    self.fail("Vault helper process group remained after timeout")
            finally:
                for process in processes:
                    try:
                        os.killpg(process.pid, signal.SIGKILL)
                    except ProcessLookupError:
                        pass
                    process.wait()

    def test_fleet_sessions_restrict_nodes_and_input(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        app.inventory = fixture_inventory
        with self.assertRaisesRegex(RuntimeError, "missing or stopped"):
            app.start_terminal(99)
        with (
            patch.object(Path, "is_file", return_value=True) as is_file,
            patch.object(dashboard, "FleetTerminal") as factory,
        ):
            factory.return_value.last_used = time.monotonic()
            session_id = app.start_terminal(1)
            self.assertEqual(is_file.call_count, 2)
            self.assertEqual(factory.call_args.args[1], 2201)
            with self.assertRaisesRegex(ValueError, "dimensions"):
                app.terminal_io(session_id, {"cols": "100"})
            with self.assertRaisesRegex(ValueError, "2048"):
                app.terminal_io(session_id, {"data": "a" * 2049})
            app.terminal_io(session_id, {"close": True})
            factory.return_value.close.assert_called_once()
            with self.assertRaisesRegex(RuntimeError, "expired"):
                app.terminal_io(session_id, {})

    def test_fleet_sessions_expire_and_are_bounded(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        app.inventory = fixture_inventory
        with (
            patch.object(Path, "is_file", return_value=True),
            patch.object(dashboard, "FleetTerminal") as factory,
        ):
            factory.return_value.last_used = time.monotonic()
            for _ in range(4):
                app.start_terminal(1)
            with self.assertRaisesRegex(RuntimeError, "four"):
                app.start_terminal(1)
            factory.return_value.last_used -= dashboard.TERMINAL_IDLE_SECONDS + 1
            app.reap_terminals()
            self.assertEqual(len(app.terminals), 0)

    def test_catalog_matches_public_cli_addons(self) -> None:
        cli = (REPO_ROOT / "aap-demo.sh").read_text(encoding="utf-8")
        match = re.search(r'^AVAILABLE_ADDONS="([^"]+)"', cli, re.MULTILINE)
        self.assertIsNotNone(match)
        cli_addons = set(match.group(1).split())
        catalog_addons = {addon["id"] for addon in self.catalog["addons"]}
        self.assertEqual(cli_addons, catalog_addons)

    def test_status_payload_passes_through_fleet_v2_and_v2_availability(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        app.inventory = lambda: fixture_inventory()
        payload = app.status_payload()
        self.assertEqual(
            payload["inventory"]["fleet_v2"],
            [
                {
                    "namespace": "aap-fleet",
                    "name": "fleet-node-0",
                    "state": "running",
                    "ready": True,
                    "pod_ip": "10.42.0.12",
                }
            ],
        )
        self.assertTrue(payload["inventory"]["tool"]["v2_available"])

    def test_environment_blueprints_expose_only_safe_summary_fields(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            root = Path(directory) / "environments"
            root.mkdir()
            (root / "safe.json").write_text(
                json.dumps(
                    {
                        "schema_version": 1,
                        "name": "local-lightwell-sno",
                        "description": "A disposable lab",
                        "provider": {"kind": "local"},
                        "cluster": {"preset": "openshift"},
                        "intent": {"create_profile": "lightwell", "optional_addons": ["opa"]},
                        "ownership": {"customer_id": "private-customer-id"},
                        "credential_refs": {"redhat_credential_ref": "aap_demo.redhat.credential"},
                        "governance": {"change_approval_required": True},
                    }
                ),
                encoding="utf-8",
            )
            (root / "unsafe-link.json").symlink_to(root / "safe.json")

            result = dashboard.environment_blueprints()

        self.assertEqual(
            result,
            [
                {
                    "id": "safe",
                    "name": "local-lightwell-sno",
                    "description": "A disposable lab",
                    "cluster_preset": "openshift",
                    "create_profile": "lightwell",
                    "optional_addons": 1,
                    "approval_required": True,
                }
            ],
        )
        self.assertNotIn("ownership", result[0])
        self.assertNotIn("credential_refs", result[0])

    def test_dashboard_saves_a_complete_non_secret_blueprint_locally(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            app = dashboard.DashboardApp(REPO_ROOT, 0)
            saved = app.save_environment_blueprint(
                {
                    "profile": "local-lightwell",
                    "name": "Customer learning lab",
                    "description": "A reviewed disposable learning plan",
                    "customer_id": "customer-42",
                    "operator": "Demo Operator",
                    "approval_contact": "Approver",
                    "cost_center": "Training",
                    "cluster_preset": "microshift",
                    "optional_addons": ["openshift-quay"],
                }
            )
            path = Path(directory) / "environments" / "customer-learning-lab.json"
            document = json.loads(path.read_text(encoding="utf-8"))
            self.assertTrue(saved["saved"])
            self.assertEqual(saved["id"], "customer-learning-lab")
            self.assertEqual(stat.S_IMODE(path.stat().st_mode), 0o600)
            self.assertEqual(document["cluster"]["preset"], "microshift")
            self.assertEqual(
                document["credential_refs"]["redhat_pull_secret_ref"], "aap_demo.redhat.pull_secret"
            )
            self.assertTrue(document["governance"]["change_approval_required"])
            self.assertFalse(document["governance"]["external_actions_allowed"])
            self.assertNotIn("credential_refs", saved)
            self.assertNotIn("ownership", saved)
            validation = app.run_cli("environment", "validate", str(path))
            self.assertEqual(validation.returncode, 0, validation.stderr)
            with self.assertRaisesRegex(ValueError, "unsupported fields"):
                app.save_environment_blueprint({"profile": "local-lightwell", "token": "never"})

    def test_workflow_summary_exposes_only_validated_progress(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            root = Path(directory) / "workflow-journals"
            root.mkdir()
            (root / "full-demo.abcdef").write_text(
                json.dumps(
                    {
                        "workflow": "full-demo",
                        "environment": "private customer configuration",
                        "status": "running",
                        "started": "2026-11-29T23:58:12Z",
                        "phases": [
                            {"name": "deploy", "status": "succeeded"},
                            {"name": "setup-pah", "status": "running"},
                        ],
                        "warnings": ["private diagnostic"],
                    }
                ),
                encoding="utf-8",
            )
            (root / "unsafe.123456").symlink_to(root / "full-demo.abcdef")

            result = dashboard.workflow_summary()

        self.assertEqual(
            result,
            {
                "workflow": "full-demo",
                "status": "running",
                "started": "2026-11-29T23:58:12Z",
                "finished": None,
                "current_phase": {"name": "setup-pah", "status": "running"},
                "completed_phases": 1,
                "total_phases": 2,
            },
        )
        self.assertNotIn("environment", result)
        self.assertNotIn("warnings", result)

    def test_workflow_summary_exposes_sanitized_lightwell_plan(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            root = Path(directory) / "workflow-journals"
            root.mkdir()
            (root / "full-demo.abcdef").write_text(
                json.dumps(
                    {
                        "workflow": "full-demo",
                        "environment": "aap-demo create --lightwell; cluster=openshift; customer=private",
                        "status": "running",
                        "started": "2026-11-30T08:00:00Z",
                        "phases": [{"name": "product-demos", "status": "running"}],
                    }
                ),
                encoding="utf-8",
            )

            result = dashboard.workflow_summary()

        self.assertEqual(result["next_phases"][:4], ["ollama", "eda", "orchestrator", "lightspeed"])
        self.assertIn("satellite", result["next_phases"])
        self.assertIn("satellite-demo", result["next_phases"])
        self.assertIn("lightwell", result["next_phases"])
        self.assertNotIn("environment", result)

    def test_workflow_summary_marks_audited_targeted_recovery(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            root = Path(directory) / "workflow-journals"
            root.mkdir()
            (root / "full-demo.abcdef").write_text(
                json.dumps(
                    {
                        "workflow": "full-demo",
                        "status": "failed",
                        "started": "2026-12-01T05:00:00Z",
                        "phases": [
                            {"name": "satellite", "status": "succeeded"},
                            {"name": "satellite-demo", "status": "failed"},
                        ],
                        "recoveries": [
                            {
                                "phase": "satellite-demo",
                                "status": "succeeded",
                                "completed": "2026-12-01T05:30:00Z",
                            }
                        ],
                    }
                ),
                encoding="utf-8",
            )

            result = dashboard.workflow_summary()

        self.assertEqual(result["status"], "recovered")
        self.assertEqual(result["recovered_phase"], "satellite-demo")
        self.assertEqual(result["completed_phases"], 2)

    def test_workflow_summary_exposes_known_deferred_work_without_journal_messages(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            root = Path(directory) / "workflow-journals"
            root.mkdir()
            (root / "full-demo.abcdef").write_text(
                json.dumps(
                    {
                        "workflow": "full-demo",
                        "status": "succeeded",
                        "started": "2026-12-07T14:00:00Z",
                        "finished": "2026-12-07T14:10:00Z",
                        "phases": [
                            {"name": "grafana", "status": "deferred"},
                            {"name": "product-demos", "status": "deferred"},
                            {"name": "satellite-demo", "status": "deferred"},
                            {"name": "lightwell", "status": "deferred"},
                        ],
                        "warnings": [
                            {"type": "grafana-deferred", "message": "private host detail"},
                            {"type": "capacity-deferred", "message": "token=must-not-be-exposed"},
                            {
                                "type": "satellite-demo-deferred",
                                "message": "private controller detail",
                            },
                            {"type": "lightwell-deferred", "message": "private inventory detail"},
                        ],
                        "diagnostics": [
                            {
                                "phase": "grafana",
                                "severity": "warning",
                                "category": "grafana-deferred",
                            },
                            {
                                "phase": "product-demos",
                                "severity": "warning",
                                "category": "capacity-deferred",
                            },
                            {
                                "phase": "satellite-demo",
                                "severity": "warning",
                                "category": "satellite-demo-deferred",
                            },
                            {
                                "phase": "lightwell",
                                "severity": "warning",
                                "category": "lightwell-deferred",
                            },
                        ],
                    }
                ),
                encoding="utf-8",
            )
            result = dashboard.workflow_summary()
            app = dashboard.DashboardApp(REPO_ROOT, 0)
            app.inventory = fixture_inventory
            logs = app.logs_payload()

        self.assertEqual(
            [item["phase"] for item in result["deferred_work"]],
            ["grafana", "product-demos", "satellite-demo", "lightwell"],
        )
        self.assertEqual(result["deferred_work"][0]["action"], "enable")
        self.assertEqual(result["deferred_work"][3]["action"], "prepare")
        self.assertTrue(result["deferred_work"][3]["requires_confirmation"])
        self.assertEqual(result["diagnostics"][0]["category"], "grafana-deferred")
        rendered = json.dumps({"workflow": result, "logs": logs})
        self.assertIn("Grafana observability is deferred", rendered)
        self.assertIn("Product Demos is deferred", rendered)
        self.assertIn("Satellite Demo is deferred", rendered)
        self.assertIn("Lightwell is deferred", rendered)
        for private_value in (
            "private host detail",
            "must-not-be-exposed",
            "private controller detail",
            "private inventory detail",
        ):
            self.assertNotIn(private_value, rendered)

    def test_workflow_summary_hides_deferred_work_after_targeted_recovery(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            root = Path(directory) / "workflow-journals"
            root.mkdir()
            (root / "full-demo.abcdef").write_text(
                json.dumps(
                    {
                        "workflow": "full-demo",
                        "status": "succeeded",
                        "started": "2026-12-07T14:00:00Z",
                        "phases": [
                            {"name": "product-demos", "status": "deferred"},
                            {"name": "satellite-demo", "status": "deferred"},
                        ],
                        "warnings": [
                            {"type": "capacity-deferred"},
                            {"type": "satellite-demo-deferred"},
                        ],
                        "recoveries": [
                            {
                                "phase": "satellite-demo",
                                "status": "succeeded",
                                "completed": "2026-12-07T14:10:00Z",
                            }
                        ],
                    }
                ),
                encoding="utf-8",
            )
            result = dashboard.workflow_summary()

        self.assertEqual([item["phase"] for item in result["deferred_work"]], ["product-demos"])
        self.assertEqual(result["recovered_deferred_phases"], ["satellite-demo"])

    def test_workflow_summary_uses_persisted_plan_and_marks_dead_owner_interrupted(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            root = Path(directory) / "workflow-journals"
            root.mkdir()
            (root / "full-demo.abcdef").write_text(
                json.dumps(
                    {
                        "workflow": "full-demo",
                        "status": "running",
                        "started": "2026-11-30T08:00:00Z",
                        "process": {"pid": 999999999, "started": "2026-11-30T08:00:00Z"},
                        "planned_phases": [
                            "product-demos",
                            "satellite",
                            "satellite-demo",
                            "lightwell",
                        ],
                        "phases": [{"name": "product-demos", "status": "running"}],
                    }
                ),
                encoding="utf-8",
            )

            result = dashboard.workflow_summary()

        self.assertTrue(result["stale"])
        self.assertEqual(result["planned_total"], 4)
        self.assertEqual(result["next_phases"], ["satellite", "satellite-demo", "lightwell"])
        self.assertNotIn("process", result)

    def test_completed_job_pods_do_not_mark_namespace_degraded(self) -> None:
        # A namespace with running services plus Completed migration/job pods is
        # healthy — Completed pods are finished work, not failed workloads.
        inventory = fixture_inventory()
        inventory["pods"].append(
            {
                "namespace": "automation-orchestrator",
                "name": "automation-orchestrator-migration-abc",
                "phase": "Completed",
                "ready_containers": 0,
                "total_containers": 1,
            }
        )
        self.assertEqual(dashboard.addon_state(self.addons["ao"], inventory), "running")

    def test_health_and_conditional_dependencies(self) -> None:
        inventory = fixture_inventory()
        self.assertEqual(dashboard.addon_state(self.addons["mcp-server"], inventory), "running")
        self.assertEqual(dashboard.addon_state(self.addons["portal"], inventory), "disabled")
        self.assertEqual(
            dashboard.active_dependencies(self.addons["ao"], inventory),
            ["mcp-server", "eda", "ollama"],
        )
        inventory["api_keys"]["ao_llm"]["provider"] = "external"
        self.assertEqual(
            dashboard.active_dependencies(self.addons["ao"], inventory),
            ["mcp-server", "eda"],
        )

    def test_delivery_health_requires_gitops_and_pipelines_controllers(self) -> None:
        inventory = fixture_inventory()
        inventory["addons"].append("openshift-delivery")
        inventory["pods"].extend(
            [
                {
                    "namespace": "openshift-gitops",
                    "name": "openshift-gitops-server-abc",
                    "phase": "Running",
                    "ready_containers": 1,
                    "total_containers": 1,
                },
                {
                    "namespace": "openshift-pipelines",
                    "name": "tekton-pipelines-controller-abc",
                    "phase": "Running",
                    "ready_containers": 1,
                    "total_containers": 1,
                },
            ]
        )
        self.assertEqual(
            dashboard.addon_state(self.addons["openshift-delivery"], inventory), "running"
        )
        inventory["pods"].pop()
        self.assertEqual(
            dashboard.addon_state(self.addons["openshift-delivery"], inventory), "degraded"
        )

    def test_security_health_requires_rhacs_operator(self) -> None:
        inventory = fixture_inventory()
        inventory["addons"].append("openshift-security")
        inventory["pods"].append(
            {
                "namespace": "rhacs-operator",
                "name": "rhacs-operator-controller-manager-abc",
                "phase": "Running",
                "ready_containers": 1,
                "total_containers": 1,
            }
        )
        self.assertEqual(
            dashboard.addon_state(self.addons["openshift-security"], inventory), "running"
        )
        inventory["pods"][-1]["phase"] = "Pending"
        self.assertEqual(
            dashboard.addon_state(self.addons["openshift-security"], inventory), "degraded"
        )

    def test_quay_health_requires_quay_operator(self) -> None:
        inventory = fixture_inventory()
        inventory["addons"].append("openshift-quay")
        inventory["pods"].append(
            {
                "namespace": "aap-demo-quay-operator",
                "name": "quay-operator-controller-manager-abc",
                "phase": "Running",
                "ready_containers": 1,
                "total_containers": 1,
            }
        )
        self.assertEqual(dashboard.addon_state(self.addons["openshift-quay"], inventory), "running")
        inventory["pods"][-1]["ready_containers"] = 0
        self.assertEqual(
            dashboard.addon_state(self.addons["openshift-quay"], inventory), "degraded"
        )

    def test_acm_health_requires_acm_operator(self) -> None:
        inventory = fixture_inventory()
        inventory["addons"].append("openshift-acm")
        inventory["pods"].append(
            {
                "namespace": "open-cluster-management",
                "name": "advanced-cluster-management-abc",
                "phase": "Running",
                "ready_containers": 1,
                "total_containers": 1,
            }
        )
        self.assertEqual(dashboard.addon_state(self.addons["openshift-acm"], inventory), "running")
        inventory["pods"][-1]["phase"] = "Pending"
        self.assertEqual(dashboard.addon_state(self.addons["openshift-acm"], inventory), "degraded")

    def test_operation_output_redacts_credentials(self) -> None:
        output = (
            "\x1b[0;31mAuthorization: Bearer secret-token\x1b[0m\n"
            "Password: secret-password\n"
            "token=another-token\n"
            "api_key=api-key-secret\n"
            "client_secret=client-secret-value\n"
            "pull-secret=pull-secret-value\n"
            "private_key=private-key-value\n"
            "https://operator:url-secret@example.test/path\n"  # pragma: allowlist secret
            "aap-operator: admin / final-secret\x1b]0;terminal-title\x07"
        )
        redacted = dashboard.redact_output(output)
        for secret in (
            "secret-token",
            "secret-password",
            "another-token",
            "api-key-secret",
            "client-secret-value",
            "pull-secret-value",
            "private-key-value",
            "url-secret",
            "final-secret",
        ):
            self.assertNotIn(secret, redacted)
        self.assertGreaterEqual(redacted.count("******"), 9)
        self.assertNotIn("\x1b", redacted)
        self.assertNotIn("terminal-title", redacted)

    def test_logs_payload_is_bounded_and_redacts_local_dashboard_log(self) -> None:
        with (
            tempfile.TemporaryDirectory() as temp_dir,
            patch.dict(os.environ, {"AAP_DEMO_DIR": temp_dir}),
        ):
            log_path = Path(temp_dir) / "dashboard.log"
            log_path.write_text(
                "WARNING: local readiness needs attention\n"
                "ERROR: token=dashboard-log-secret\n"
                "FAILED: password=dashboard-password-secret\n",
                encoding="utf-8",
            )
            app = dashboard.DashboardApp(REPO_ROOT, 0)
            inventory = fixture_inventory()
            inventory["pods"][0]["node"] = "worker-east-1"
            app.inventory = lambda: inventory
            app.operation.status = "failed"
            app.operation.addon = "lightwell"
            app.operation.action = "check"
            app.operation.message = "check failed"
            app.operation.output = "Authorization: Bearer operation-secret"
            payload = app.logs_payload()
        rendered = json.dumps(payload)
        self.assertIn("records", payload)
        self.assertLessEqual(len(payload["records"]), dashboard.MAX_LOG_RECORDS)
        self.assertIn("warning", {record["severity"] for record in payload["records"]})
        self.assertIn("error", {record["severity"] for record in payload["records"]})
        self.assertIn("failure", {record["severity"] for record in payload["records"]})
        self.assertTrue(all(record.get("node") for record in payload["records"]))
        self.assertTrue(all(record.get("schema_version") == "1" for record in payload["records"]))
        self.assertTrue(all(record.get("event_type") for record in payload["records"]))
        workload = next(
            record
            for record in payload["records"]
            if record["source"] == "Workload: aap-operator/aap-mcp-server-abc"
        )
        self.assertEqual(workload["node"], "worker-east-1")
        self.assertEqual(workload["event_type"], "workload")
        for secret in ("dashboard-log-secret", "dashboard-password-secret", "operation-secret"):
            self.assertNotIn(secret, rendered)

    def test_clear_dashboard_log_truncates_only_a_regular_local_file(self) -> None:
        with (
            tempfile.TemporaryDirectory() as temp_dir,
            patch.dict(os.environ, {"AAP_DEMO_DIR": temp_dir}),
        ):
            log_path = Path(temp_dir) / "dashboard.log"
            log_path.write_text("local dashboard history\n", encoding="utf-8")
            app = dashboard.DashboardApp(REPO_ROOT, 0)
            result = app.clear_dashboard_log()
            self.assertEqual(result["cleared_bytes"], len("local dashboard history\n"))
            self.assertEqual(log_path.read_text(encoding="utf-8"), "")

    def test_clear_dashboard_log_refuses_a_symlink(self) -> None:
        with (
            tempfile.TemporaryDirectory() as temp_dir,
            patch.dict(os.environ, {"AAP_DEMO_DIR": temp_dir}),
        ):
            outside = Path(temp_dir) / "outside.log"
            outside.write_text("keep me\n", encoding="utf-8")
            (Path(temp_dir) / "dashboard.log").symlink_to(outside)
            app = dashboard.DashboardApp(REPO_ROOT, 0)
            with self.assertRaises(RuntimeError):
                app.clear_dashboard_log()
            self.assertEqual(outside.read_text(encoding="utf-8"), "keep me\n")

    def test_failed_workflow_logs_include_report_ready_triage(self) -> None:
        with (
            tempfile.TemporaryDirectory() as temp_dir,
            patch.dict(os.environ, {"AAP_DEMO_DIR": temp_dir}),
        ):
            root = Path(temp_dir) / "workflow-journals"
            root.mkdir()
            (root / "full-demo.abcdef").write_text(
                json.dumps(
                    {
                        "workflow": "full-demo",
                        "status": "failed",
                        "started": "2026-12-04T18:00:00Z",
                        "finished": "2026-12-04T18:07:00Z",
                        "planned_phases": ["deploy", "satellite", "satellite-demo"],
                        "phases": [
                            {"name": "deploy", "status": "succeeded"},
                            {"name": "satellite", "status": "failed"},
                        ],
                        "warnings": ["token=must-not-be-exposed"],
                    }
                ),
                encoding="utf-8",
            )
            app = dashboard.DashboardApp(REPO_ROOT, 0)
            app.inventory = fixture_inventory
            payload = app.logs_payload()

        workflow_records = [
            record for record in payload["records"] if record["source"].startswith("Workflow")
        ]
        messages = "\n".join(record["message"] for record in workflow_records)
        rendered = json.dumps(workflow_records)
        self.assertIn("Progress: 1/3 planned phases completed.", messages)
        self.assertIn("Phase satellite failed", messages)
        self.assertIn("started 2026-12-04T18:00:00Z", messages)
        self.assertIn("aap-demo version", rendered)
        self.assertIn("aap-demo status --json", rendered)
        self.assertNotIn("must-not-be-exposed", rendered)

    def test_operation_output_streams_before_completion(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            cli = Path(temp_dir) / "aap-demo.sh"
            cli.write_text(
                "#!/usr/bin/env bash\necho 'phase one'\nsleep 1\necho 'phase two'\n",
                encoding="utf-8",
            )
            cli.chmod(0o700)
            app = dashboard.DashboardApp(REPO_ROOT, 0)
            app.cli = cli
            app.start_operation("portal", "enable", safety_opt_in="portal-arm")
            deadline = time.monotonic() + 1
            snapshot = app.operation.snapshot()
            while "phase one" not in snapshot["output"] and time.monotonic() < deadline:
                time.sleep(0.05)
                snapshot = app.operation.snapshot()
            self.assertEqual(snapshot["status"], "running")
            self.assertIn("phase one", snapshot["output"])

            deadline = time.monotonic() + 2
            while snapshot["status"] == "running" and time.monotonic() < deadline:
                time.sleep(0.05)
                snapshot = app.operation.snapshot()
            self.assertEqual(snapshot["status"], "succeeded")
            self.assertIn("phase two", snapshot["output"])

    def test_dashboard_capacity_markup_and_rendering(self) -> None:
        markup = (REPO_ROOT / "dashboard/static/index.html").read_text(encoding="utf-8")
        script = (REPO_ROOT / "dashboard/static/app.js").read_text(encoding="utf-8")
        self.assertIn('<p id="brand-product" class="brand-product">Red Hat OpenDemo</p>', markup)
        self.assertIn('<h1 id="dashboard-title">Red Hat Community of Practice Console</h1>', markup)
        self.assertIn("Red Hat CoP Platform learning environment", markup)
        self.assertIn("<h2>Environment Overview</h2>", markup)
        self.assertIn('id="capacity-panel"', markup)
        self.assertIn('<h2 id="security-status-heading">Security Status</h2>', markup)
        self.assertIn('id="security-status-components"', markup)
        self.assertIn('role="status"', markup)
        self.assertIn("Configured CRC disk", script)
        self.assertIn("At 90% disk usage, aap-demo start adds 20% capacity", script)
        self.assertIn("This planning estimate is not a resize trigger.", script)
        self.assertNotIn("requires a destructive rebuild", script)
        self.assertNotIn("setting applies only to a newly created VM", script)
        self.assertIn("Projected recommendation", script)
        self.assertIn('id="environment-os"', markup)
        self.assertIn('id="restart-button"', markup)
        self.assertIn('data-view="platform-plans"', markup)
        self.assertIn('data-view="install"', markup)
        self.assertIn('id="advanced-tools"', markup)
        self.assertIn("More tools", markup)
        self.assertIn('id="view-menu-select"', markup)
        self.assertIn('id="dashboard-navigation-layout"', markup)
        self.assertIn("Plan and learn", markup)
        self.assertIn("Operate and review", markup)
        self.assertIn('id="esd-overview-panel"', markup)
        self.assertIn('id="esd-catalog-grid"', markup)
        self.assertIn('id="enterprise-status"', markup)
        self.assertIn('id="activity-timeline"', markup)
        self.assertIn("data-esd-image-approval", script)
        self.assertIn("esd-approval-pending", script)
        self.assertIn("rhis-button-group", script)
        self.assertIn('aria-pressed="${approved}"', script)
        self.assertIn("One RHIS approval · multi-system plan", script)
        self.assertIn("Configure selected systems", script)
        self.assertIn("data-rhis-component", script)
        self.assertIn("Vault references name credentials without exposing them", script)
        self.assertIn('id="blueprint-builder"', markup)
        self.assertIn('id="open-blueprint-builder"', markup)
        self.assertIn('data-blueprint-profile="${escapeHtml(item.id)}" aria-pressed="${item.id === profile.id}"', script)
        self.assertIn('data-blueprint-preset="openshift" aria-pressed="${draft.cluster_preset === "openshift"}"', script)
        self.assertIn('aria-controls="addons-view" aria-pressed="false">Add-Ons</button>', markup)
        self.assertIn('<h2 id="addons-heading">Add-Ons</h2>', markup)
        self.assertIn("workbooks, glossary, and connection maps", markup)
        self.assertIn("Host OS:", script)
        self.assertIn("isEsdScenario", script)
        self.assertIn("const scenarioNavigation", script)
        self.assertIn("function renderScenarioNavigation", script)
        self.assertIn("Blocker:", script)
        self.assertIn("CRC guest OS:", script)
        self.assertIn("AAP subscription:", script)
        self.assertIn('api("/api/restart"', script)
        self.assertIn("const glossaryTerms", script)
        self.assertIn("const demoMaps", script)
        self.assertIn("Maps are architectural learning aids", script)
        self.assertIn("Save local platform plan", script)
        self.assertIn('"/api/environment-blueprints"', script)
        self.assertIn("Download blueprint", script)
        self.assertIn("data-blueprint-import", script)
        self.assertIn('type="checkbox"', script)
        self.assertIn("importedBlueprintDraft", script)
        self.assertIn('id="ai-triage-form"', markup)
        self.assertIn('id="ai-triage-enable"', markup)
        self.assertIn('id="ai-triage-disable"', markup)
        self.assertIn("Security warning:", markup)
        self.assertIn("Red Hat OpenDemo local assistant", markup)
        self.assertIn('"/api/ai-triage"', script)
        self.assertIn('toggleAddon("ollama", "enable")', script)
        self.assertIn("Enable the owned local AI assistant", script)
        self.assertIn("localAiBootstrapEnable", script)
        self.assertIn("renderOperation(operation)", script)
        self.assertIn("securityComponentCoverage", script)
        self.assertIn("ADVISORY-ONLY, local model request", markup)
        self.assertIn("AI Triage Chat", markup)
        self.assertIn('id="notification-logs"', markup)
        self.assertIn('id="logs-export"', markup)
        self.assertIn("Export visible logs (.txt)", markup)
        self.assertNotIn('data-view="logs"', markup)
        self.assertNotIn('id="logs-view"', markup)
        self.assertIn("function openNotificationLogs()", script)
        self.assertIn("function exportVisibleLogs()", script)
        self.assertIn("aap-demo-live-local-diagnostics-", script)
        self.assertIn("text/plain;charset=utf-8", script)
        self.assertIn("function securityComponentVersion", script)
        self.assertIn("security-component-version", script)
        self.assertIn('const configured = ["running", "enabled"].includes(addon.state);', script)
        self.assertIn('status_pending: "Live status pending"', script)
        self.assertIn("Runtime version not reported", script)
        self.assertIn('class="addon-content"', script)
        self.assertIn("function renderAddonCatalog()", script)
        self.assertNotIn("temporarily unavailable during demo recovery", script)
        self.assertIn("unless that probe actually", script)
        self.assertLess(markup.index('id="logs-list"'), markup.index('id="ai-triage-panel"'))
        self.assertLess(
            markup.index('id="ai-triage-panel"'),
            markup.index("Weekly reports and supported project notices"),
        )

    def test_host_os_falls_back_for_non_linux_inventory(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        inventory = fixture_inventory()
        inventory["host"]["os"] = "unknown"
        with (
            patch.object(app, "inventory", return_value=inventory),
            patch.object(dashboard.platform, "system", return_value="Darwin"),
            patch.object(dashboard.platform, "release", return_value="25.0"),
        ):
            self.assertEqual(app.status_payload()["inventory"]["host"]["os"], "Darwin 25.0")

    def test_restart_and_addon_operations_cannot_overlap(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        app.operation.status = "running"
        with self.assertRaisesRegex(RuntimeError, "current add-on operation"):
            app.request_restart()
        app.operation.status = "idle"
        app.request_restart()
        with self.assertRaisesRegex(RuntimeError, "already restarting"):
            app.request_restart()
        with self.assertRaisesRegex(RuntimeError, "restarting"):
            app.start_operation("portal", "enable", safety_opt_in="portal-arm")

    @unittest.skipIf(os.name == "nt", "POSIX fixture CLI")
    def test_demo_check_uses_only_read_only_cli_and_rejects_unconfigured_demos(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        with patch.object(app, "inventory", return_value=fixture_inventory()):
            with self.assertRaisesRegex(RuntimeError, "Configure the demo"):
                app.start_operation("lightwell", "check")
            with self.assertRaisesRegex(ValueError, "known demo"):
                app.start_operation("portal", "check")
            with self.assertRaises(ValueError):
                app.start_operation("lightwell", "launch")
        with tempfile.TemporaryDirectory() as directory:
            cli = Path(directory) / "aap-demo.sh"
            cli.write_text('#!/bin/sh\nprintf "%s\\n" "$@"\n', encoding="utf-8")
            cli.chmod(0o700)
            app.cli = cli
            inventory = fixture_inventory()
            inventory["addons"].append("lightwell")
            with patch.object(app, "inventory", return_value=inventory):
                app.start_operation("lightwell", "check")
            deadline = time.monotonic() + 2
            while app.operation.snapshot()["status"] == "running" and time.monotonic() < deadline:
                time.sleep(0.02)
            snapshot = app.operation.snapshot()
            self.assertEqual(snapshot["status"], "succeeded", snapshot)
            self.assertEqual(snapshot["output"].splitlines(), ["check-integrations", "--json"])
            app.start_operation("lightwell", "prepare", lightwell_prepare_opt_in=True)
            deadline = time.monotonic() + 2
            while app.operation.snapshot()["status"] == "running" and time.monotonic() < deadline:
                time.sleep(0.02)
            snapshot = app.operation.snapshot()
            self.assertEqual(snapshot["status"], "succeeded", snapshot)
            self.assertEqual(snapshot["output"].splitlines(), ["enable", "lightwell", "--prepare"])
        with self.assertRaisesRegex(ValueError, "explicit acknowledgement"):
            app.start_operation("lightwell", "prepare")

    def test_ai_triage_requires_consent_redacts_input_and_uses_staged_project_model(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        with patch.object(
            dashboard.subprocess,
            "run",
            side_effect=[
                subprocess.CompletedProcess([], 0, stdout="model details", stderr=""),
                subprocess.CompletedProcess(
                    [], 0, stdout="## Summary\nReview the retained log.", stderr=""
                ),
            ],
        ) as command:
            result = app.ai_triage(
                {
                    "consent": True,
                    "provider": "project",
                    "model": "qwen2.5:3b",
                    "prompt": "failure recorded\npassword=fixture-secret",
                }
            )
        self.assertEqual(result["provider"], "Red Hat OpenDemo local assistant")
        self.assertTrue(result["input_redacted"])
        self.assertNotIn("fixture-secret", command.call_args_list[1].kwargs["input"])
        self.assertIn("password=******", command.call_args_list[1].kwargs["input"])
        self.assertIn("-i", command.call_args_list[1].args[0])
        self.assertEqual(
            command.call_args_list[1].kwargs["timeout"],
            dashboard.AI_TRIAGE_GENERATION_TIMEOUT_SECONDS,
        )
        with self.assertRaisesRegex(ValueError, "Explicit consent"):
            app.ai_triage({"prompt": "failure"})

    def test_ai_triage_replaces_unsafe_model_commands_with_a_local_fallback(self) -> None:
        app = dashboard.DashboardApp(REPO_ROOT, 0)
        with patch.object(
            dashboard.subprocess,
            "run",
            side_effect=[
                subprocess.CompletedProcess([], 0, stdout="model details", stderr=""),
                subprocess.CompletedProcess([], 0, stdout="Run `kubectl get pods` or `ping github.com`.", stderr=""),
            ],
        ):
            result = app.ai_triage(
                {
                    "consent": True,
                    "provider": "project",
                    "model": "qwen2.5:3b",
                    "prompt": "failure recorded",
                }
            )
        self.assertIn("outside this dashboard's advisory boundary", result["response"])
        self.assertIn("aap-demo diagnose", result["response"])
        self.assertNotIn("ping github.com", result["response"])
        self.assertNotIn("kubectl get pods", result["response"])

    def test_ai_triage_rejects_remote_or_secret_bearing_model_urls(self) -> None:
        for endpoint in (
            "https://models.example.test",
            "http://192.168.122.10:11434",
            "http://" + "user" + ":" + "fixture" + "@127.0.0.1:11434",
            "http://127.0.0.1:11434/other",
        ):
            with self.assertRaisesRegex(ValueError, "loopback"):
                dashboard.DashboardApp._local_model_endpoint(endpoint)


@unittest.skipIf(
    os.environ.get("AAP_DEMO_TEST_SOCKET_SUPPORTED") == "false",
    "local TCP sockets are unavailable in this execution sandbox",
)
class DashboardHttpTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.app = dashboard.DashboardApp(REPO_ROOT, 0)
        cls.app.inventory = fixture_inventory
        cls.server = dashboard.ThreadingHTTPServer(
            (dashboard.HOST, 0),
            dashboard.create_handler(cls.app),
        )
        cls.port = cls.server.server_address[1]
        cls.app.port = cls.port
        cls.app.origin = f"http://{dashboard.HOST}:{cls.port}"
        cls.base_url = cls.app.origin
        cls.thread = threading.Thread(target=cls.server.serve_forever, daemon=True)
        cls.thread.start()

    @classmethod
    def tearDownClass(cls) -> None:
        cls.server.shutdown()
        cls.server.server_close()
        cls.thread.join(timeout=2)

    def request(
        self,
        path: str,
        *,
        method: str = "GET",
        body: dict[str, Any] | None = None,
        token: str | None = None,
        origin: str | None = None,
    ) -> tuple[int, dict[str, Any]]:
        data = json.dumps(body or {}).encode() if method == "POST" else None
        headers = {"Content-Type": "application/json"}
        if token is not None:
            headers["X-AAP-Demo-Token"] = token
        if origin is not None:
            headers["Origin"] = origin
        request = urllib.request.Request(
            self.base_url + path,
            data=data,
            headers=headers,
            method=method,
        )
        try:
            with urllib.request.urlopen(request, timeout=3) as response:
                return response.status, json.load(response)
        except urllib.error.HTTPError as error:
            with error:
                return error.code, json.load(error)

    def test_status_is_secret_free_and_reports_addons(self) -> None:
        status, payload = self.request("/api/status")
        self.assertEqual(status, 200)
        self.assertEqual(payload["inventory"]["cluster"]["state"], "running")
        self.assertEqual(
            next(addon for addon in payload["addons"] if addon["id"] == "mcp-server")["state"],
            "running",
        )
        self.assertNotIn("credentials", payload["inventory"])
        portal = next(addon for addon in payload["addons"] if addon["id"] == "portal")
        self.assertEqual(portal["projected_vm_disk_gib"], 170)
        self.assertEqual(portal["capacity_estimate"]["vm_gib"], 8)

    def test_addon_catalog_is_available_before_live_status(self) -> None:
        status, payload = self.request("/api/addons")
        self.assertEqual(status, 200)
        self.assertTrue(payload["addons"])
        self.assertTrue(all(addon["status_pending"] for addon in payload["addons"]))
        self.assertTrue(all(addon["state"] == "unknown" for addon in payload["addons"]))

    def test_bootstrap_state_is_available_before_live_status(self) -> None:
        readiness = {
            "generated_at": "2026-12-11T14:00:00Z",
            "checks": [
                {"id": "cluster", "state": "ready"},
                {"id": "addon-mcp-server", "state": "configured"},
            ],
        }
        completed = subprocess.CompletedProcess(
            ["aap-demo", "readiness", "--json"],
            0,
            json.dumps(readiness),
            "",
        )
        with patch.object(self.app, "run_cli", return_value=completed) as run_cli:
            status, payload = self.request("/api/bootstrap")
        self.assertEqual(status, 200)
        self.assertTrue(payload["observation"]["fallback"])
        self.assertEqual(
            payload["observation"]["collector"], "aap-demo readiness --json (configuration only)"
        )
        self.assertEqual(payload["inventory"]["cluster"]["state"], "running")
        self.assertTrue(
            next(addon for addon in payload["addons"] if addon["id"] == "mcp-server")["enabled"]
        )
        self.assertTrue(all(addon["status_pending"] for addon in payload["addons"]))
        run_cli.assert_called_once_with("readiness", "--json", timeout=10)

    def test_security_status_is_read_only_and_explicitly_refreshed(self) -> None:
        with patch.object(
            self.app, "security_status_payload", return_value={"state": "not_checked"}
        ) as status_payload:
            status, payload = self.request("/api/security-status")
            self.assertEqual(status, 200)
            self.assertEqual(payload["state"], "not_checked")
            status, payload = self.request("/api/security-status?refresh=1")
            self.assertEqual(status, 200)
            self.assertEqual(payload["state"], "not_checked")
        self.assertEqual(status_payload.call_args_list[0].kwargs, {"refresh": False})
        self.assertEqual(status_payload.call_args_list[1].kwargs, {"refresh": True})

    def test_logs_are_available_as_redacted_local_evidence(self) -> None:
        status, payload = self.request("/api/logs")
        self.assertEqual(status, 200)
        self.assertIn("Redacted local dashboard", payload["scope"])
        self.assertTrue(payload["records"])
        self.assertTrue(
            {"timestamp", "source", "severity", "message"} <= payload["records"][0].keys()
        )
        self.assertEqual(payload["live_refresh_seconds"], 5)

    def test_ai_triage_requires_same_origin_session_and_forwards_only_validated_body(self) -> None:
        body = {
            "consent": True,
            "prompt": "failure recorded",
            "provider": "project",
            "model": "qwen2.5:3b",
            "endpoint": "",
        }
        status, _ = self.request("/api/ai-triage", method="POST", body=body)
        self.assertEqual(status, 403)
        with patch.object(self.app, "ai_triage", return_value={"response": "advisory"}) as triage:
            status, payload = self.request(
                "/api/ai-triage",
                method="POST",
                body=body,
                token=self.app.session_token,
                origin=self.app.origin,
            )
        self.assertEqual(status, 200)
        self.assertEqual(payload, {"response": "advisory"})
        triage.assert_called_once_with(body)

    def test_clear_dashboard_log_requires_same_origin_session(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            log_path = Path(temp_dir) / "dashboard.log"
            log_path.write_text("history\n", encoding="utf-8")
            with patch.object(dashboard, "dashboard_log_path", return_value=log_path):
                status, _ = self.request("/api/logs/clear", method="POST")
                self.assertEqual(status, 403)
                status, payload = self.request(
                    "/api/logs/clear",
                    method="POST",
                    token=self.app.session_token,
                    origin=self.base_url,
                )
            self.assertEqual(status, 200)
            self.assertEqual(payload["cleared_bytes"], len("history\n"))
            self.assertEqual(log_path.read_text(encoding="utf-8"), "")

    def test_fresh_status_requests_bypass_the_inventory_cache(self) -> None:
        calls: list[bool] = []

        def status_payload(*, fresh: bool = False) -> dict[str, Any]:
            calls.append(fresh)
            return {"ok": True, "fresh": fresh}

        with patch.object(self.app, "status_payload", side_effect=status_payload):
            status, cached = self.request("/api/status")
            self.assertEqual(status, 200)
            self.assertFalse(cached["fresh"])
            status, fresh = self.request("/api/status?fresh=1")
            self.assertEqual(status, 200)
            self.assertTrue(fresh["fresh"])
        self.assertEqual(calls, [False, True])

    def test_browser_terminal_requires_session_and_origin(self) -> None:
        status, _ = self.request("/api/fleet/1/terminal", method="POST")
        self.assertEqual(status, 403)
        with patch.object(self.app, "start_terminal", return_value="a" * 32) as start:
            status, payload = self.request(
                "/api/fleet/1/terminal",
                method="POST",
                token=self.app.session_token,
                origin=self.app.origin,
            )
            self.assertEqual(status, 200)
            self.assertEqual(payload["id"], "a" * 32)
            start.assert_called_once_with(1)
        status, _ = self.request("/api/terminals/" + "a" * 32 + "/io", method="POST")
        self.assertEqual(status, 403)
        status, _ = self.request(
            "/api/terminals/" + "a" * 32 + "/io",
            method="POST",
            token=self.app.session_token,
            origin=self.app.origin,
        )
        self.assertEqual(status, 409)

    def test_demo_checks_require_session_origin_and_a_configured_demo(self) -> None:
        status, _ = self.request("/api/demos/lightwell/check", method="POST")
        self.assertEqual(status, 403)
        status, _ = self.request(
            "/api/demos/lightwell/check",
            method="POST",
            token=self.app.session_token,
            origin="http://attacker.invalid",
        )
        self.assertEqual(status, 403)
        for demo_id, expected in (("lightwell", 409), ("portal", 400), ("unknown", 400)):
            status, _ = self.request(
                f"/api/demos/{demo_id}/check",
                method="POST",
                token=self.app.session_token,
                origin=self.app.origin,
            )
            self.assertEqual(status, expected)

    def test_mutation_requires_origin_and_session_token(self) -> None:
        status, _ = self.request(
            "/api/addons/portal/enable",
            method="POST",
            origin=self.app.origin,
        )
        self.assertEqual(status, 403)
        status, _ = self.request(
            "/api/addons/portal/enable",
            method="POST",
            token=self.app.session_token,
            origin="http://attacker.invalid",
        )
        self.assertEqual(status, 403)

    def test_blueprint_builder_requires_session_and_saves_only_a_redacted_summary(self) -> None:
        body = {
            "profile": "governed-platform",
            "name": "Dashboard plan",
            "description": "A safe plan created locally",
            "customer_id": "customer-42",
            "operator": "Demo Operator",
            "approval_contact": "Approver",
            "cost_center": "Training",
            "cluster_preset": "openshift",
            "optional_addons": ["opa"],
        }
        status, _ = self.request("/api/environment-blueprints", method="POST", body=body)
        self.assertEqual(status, 403)
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            status, payload = self.request(
                "/api/environment-blueprints",
                method="POST",
                body=body,
                token=self.app.session_token,
                origin=self.app.origin,
            )
            self.assertEqual(status, 201)
            self.assertTrue(payload["saved"])
            self.assertNotIn("ownership", payload)
            self.assertNotIn("credential_refs", payload)
            self.assertTrue((Path(directory) / "environments" / "dashboard-plan.json").is_file())
            self.assertEqual(payload["id"], "dashboard-plan")

    def test_rhis_environment_endpoint_requires_a_session_and_writes_no_secrets(self) -> None:
        body = {
            "environment_name": "idm-http-lab",
            "item_id": "identity",
            "release_id": "aap-2-6",
            "values": {
                "hostname": "idm.http.example",
                "replica_plan": "primary-only",
            },
        }
        status, _ = self.request("/api/rhis-environments", method="POST", body=body)
        self.assertEqual(status, 403)
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            status, payload = self.request(
                "/api/rhis-environments",
                method="POST",
                body=body,
                token=self.app.session_token,
                origin=self.app.origin,
            )
            self.assertEqual(status, 201)
            self.assertTrue(payload["saved"])
            self.assertFalse(payload["reused"])
            document = (Path(directory) / "rhis-environments" / "idm-http-lab.env.yml").read_text(
                encoding="utf-8"
            )
            self.assertNotIn("password", document.lower())
            self.assertIn('"image_pull_allowed": false', document)

    def test_disable_requires_confirmation_and_protects_dependencies(self) -> None:
        status, _ = self.request(
            "/api/addons/mcp-server/disable",
            method="POST",
            token=self.app.session_token,
            origin=self.app.origin,
        )
        self.assertEqual(status, 400)
        status, payload = self.request(
            "/api/addons/mcp-server/disable",
            method="POST",
            body={"confirm": True},
            token=self.app.session_token,
            origin=self.app.origin,
        )
        self.assertEqual(status, 409)
        self.assertIn("ao", payload["error"])

    def test_ollama_enable_can_start_from_safe_bootstrap_state(self) -> None:
        original = self.app.start_operation
        self.app.start_operation = lambda addon, action, **_: {
            "id": "fixture",
            "addon": addon,
            "action": action,
            "status": "running",
        }
        try:
            with patch.object(
                self.app, "inventory", side_effect=RuntimeError("live status pending")
            ):
                status, payload = self.request(
                    "/api/addons/ollama/enable",
                    method="POST",
                    body={},
                    token=self.app.session_token,
                    origin=self.app.origin,
                )
        finally:
            self.app.start_operation = original
        self.assertEqual(status, 202)
        self.assertEqual(payload["addon"], "ollama")
        self.assertEqual(payload["action"], "enable")

    def test_safety_gated_enable_requires_and_accepts_explicit_acknowledgement(self) -> None:
        status, payload = self.request(
            "/api/addons/portal/enable",
            method="POST",
            body={},
            token=self.app.session_token,
            origin=self.app.origin,
        )
        self.assertEqual(status, 400)
        self.assertIn("safety review", payload["error"])
        rejected_body = {
            "confirm_safety": True,
            "password": "must-not-be-accepted",  # pragma: allowlist secret
        }
        status, payload = self.request(
            "/api/addons/portal/enable",
            method="POST",
            body=rejected_body,
            token=self.app.session_token,
            origin=self.app.origin,
        )
        self.assertEqual(status, 400)
        self.assertIn("acknowledgement flags only", payload["error"])
        original = self.app.start_operation
        captured: dict[str, object] = {}

        def start_operation(addon: str, action: str, **kwargs: object) -> dict[str, object]:
            captured.update(kwargs)
            return {"id": "fixture", "addon": addon, "action": action, "status": "running"}

        self.app.start_operation = start_operation
        try:
            status, payload = self.request(
                "/api/addons/portal/enable",
                method="POST",
                body={"confirm_safety": True},
                token=self.app.session_token,
                origin=self.app.origin,
            )
        finally:
            self.app.start_operation = original
        self.assertEqual(status, 202)
        self.assertEqual(payload["addon"], "portal")
        self.assertEqual(captured, {"eda_demo_opt_in": False, "safety_opt_in": "portal-arm"})

    def test_guarded_eda_demo_requires_and_accepts_explicit_acknowledgement(self) -> None:
        status, payload = self.request(
            "/api/addons/product-demo-eda/enable",
            method="POST",
            body={},
            token=self.app.session_token,
            origin=self.app.origin,
        )
        self.assertEqual(status, 400)
        self.assertIn("Confirm EDA prerequisites", payload["error"])

        original = self.app.start_operation
        captured: dict[str, object] = {}

        def start_operation(addon: str, action: str, **kwargs: object) -> dict[str, object]:
            captured.update(kwargs)
            return {"id": "fixture", "addon": addon, "action": action, "status": "running"}

        self.app.start_operation = start_operation
        try:
            status, payload = self.request(
                "/api/addons/product-demo-eda/enable",
                method="POST",
                body={"confirm_eda_prerequisites": True},
                token=self.app.session_token,
                origin=self.app.origin,
            )
        finally:
            self.app.start_operation = original
        self.assertEqual(status, 202)
        self.assertEqual(payload["addon"], "product-demo-eda")
        self.assertEqual(captured, {"eda_demo_opt_in": True})

    def test_lightwell_managed_prepare_requires_and_accepts_explicit_acknowledgement(self) -> None:
        status, payload = self.request(
            "/api/addons/lightwell/prepare",
            method="POST",
            body={},
            token=self.app.session_token,
            origin=self.app.origin,
        )
        self.assertEqual(status, 400)
        self.assertIn("Confirm managed Lightwell preparation", payload["error"])
        status, payload = self.request(
            "/api/addons/lightwell/prepare",
            method="POST",
            body={"confirm_lightwell_prepare": True, "password": "must-not-be-accepted"},
            token=self.app.session_token,
            origin=self.app.origin,
        )
        self.assertEqual(status, 400)
        self.assertIn("acknowledgement flags only", payload["error"])

        original = self.app.start_operation
        captured: dict[str, object] = {}

        def start_operation(addon: str, action: str, **kwargs: object) -> dict[str, object]:
            captured.update(kwargs)
            return {"id": "fixture", "addon": addon, "action": action, "status": "running"}

        self.app.start_operation = start_operation
        try:
            status, payload = self.request(
                "/api/addons/lightwell/prepare",
                method="POST",
                body={"confirm_lightwell_prepare": True},
                token=self.app.session_token,
                origin=self.app.origin,
            )
        finally:
            self.app.start_operation = original
        self.assertEqual(status, 202)
        self.assertEqual(payload["action"], "prepare")
        self.assertEqual(captured, {"eda_demo_opt_in": False, "lightwell_prepare_opt_in": True})

    def test_guarded_servicenow_demo_requires_and_accepts_explicit_acknowledgement(self) -> None:
        status, payload = self.request(
            "/api/addons/servicenow-ai-remediation/enable",
            method="POST",
            body={},
            token=self.app.session_token,
            origin=self.app.origin,
        )
        self.assertEqual(status, 400)
        self.assertIn("Confirm ServiceNow demo preparation", payload["error"])

        original = self.app.start_operation
        captured: dict[str, object] = {}

        def start_operation(addon: str, action: str, **kwargs: object) -> dict[str, object]:
            captured.update(kwargs)
            return {"id": "fixture", "addon": addon, "action": action, "status": "running"}

        self.app.start_operation = start_operation
        try:
            status, payload = self.request(
                "/api/addons/servicenow-ai-remediation/enable",
                method="POST",
                body={"confirm_servicenow_demo_prepare": True},
                token=self.app.session_token,
                origin=self.app.origin,
            )
        finally:
            self.app.start_operation = original
        self.assertEqual(status, 202)
        self.assertEqual(payload["addon"], "servicenow-ai-remediation")
        self.assertEqual(
            captured,
            {"eda_demo_opt_in": False, "servicenow_demo_opt_in": True},
        )

    def test_guarded_windows_labs_require_and_accept_explicit_acknowledgement(self) -> None:
        cases = (
            (
                "rhel-leapp-upgrade",
                "confirm_rhel_leapp_prepare",
                "rhel_leapp_opt_in",
                "Confirm RHEL Leapp preparation",
            ),
            (
                "windows-operations-lab",
                "confirm_windows_operations_prepare",
                "windows_operations_opt_in",
                "Confirm Windows operations preparation",
            ),
            (
                "windows-winpe-recovery",
                "confirm_winpe_recovery_prepare",
                "winpe_recovery_opt_in",
                "Confirm WinPE recovery preparation",
            ),
        )
        for addon, confirmation_field, opt_in_field, message in cases:
            with self.subTest(addon=addon):
                status, payload = self.request(
                    f"/api/addons/{addon}/enable",
                    method="POST",
                    body={},
                    token=self.app.session_token,
                    origin=self.app.origin,
                )
                self.assertEqual(status, 400)
                self.assertIn(message, payload["error"])

                original = self.app.start_operation
                captured: dict[str, object] = {}

                def start_operation(
                    addon_id: str,
                    action: str,
                    _captured: dict[str, object] = captured,
                    **kwargs: object,
                ) -> dict[str, object]:
                    _captured.update(kwargs)
                    return {
                        "id": "fixture",
                        "addon": addon_id,
                        "action": action,
                        "status": "running",
                    }

                self.app.start_operation = start_operation
                try:
                    status, payload = self.request(
                        f"/api/addons/{addon}/enable",
                        method="POST",
                        body={confirmation_field: True},
                        token=self.app.session_token,
                        origin=self.app.origin,
                    )
                finally:
                    self.app.start_operation = original
                self.assertEqual(status, 202)
                self.assertEqual(payload["addon"], addon)
                self.assertEqual(captured, {"eda_demo_opt_in": False, opt_in_field: True})

    def test_invalid_host_is_rejected(self) -> None:
        request = urllib.request.Request(
            self.base_url + "/api/status",
            headers={"Host": "attacker.invalid"},
        )
        with self.assertRaises(urllib.error.HTTPError) as context:
            urllib.request.urlopen(request, timeout=3)
        self.assertEqual(context.exception.code, 403)
        context.exception.close()

    def test_security_headers_are_present(self) -> None:
        request = urllib.request.Request(self.base_url + "/")
        with urllib.request.urlopen(request, timeout=3) as response:
            self.assertEqual(response.headers["X-Frame-Options"], "DENY")
            self.assertIn("frame-ancestors 'none'", response.headers["Content-Security-Policy"])

    def test_restart_requires_origin_and_session(self) -> None:
        for token, origin in (
            (None, None),
            ("invalid", self.app.origin),
            (self.app.session_token, "http://attacker.invalid"),
        ):
            status, _ = self.request("/api/restart", method="POST", token=token, origin=origin)
            self.assertEqual(status, 403)

    def test_restart_is_accepted_without_touching_cluster(self) -> None:
        with (
            patch.object(self.app, "request_restart") as restart,
            patch.object(self.server, "shutdown") as shutdown,
            patch.object(self.app, "run_cli") as run_cli,
        ):
            status, payload = self.request(
                "/api/restart",
                method="POST",
                token=self.app.session_token,
                origin=self.app.origin,
            )
            self.assertEqual(status, 202)
            self.assertEqual(payload["status"], "restarting")
            restart.assert_called_once()
            deadline = time.monotonic() + 1
            while not shutdown.called and time.monotonic() < deadline:
                time.sleep(0.01)
            shutdown.assert_called_once()
            run_cli.assert_not_called()

    def test_busy_restart_is_rejected(self) -> None:
        with patch.object(
            self.app, "request_restart", side_effect=RuntimeError("Operation running")
        ):
            status, _ = self.request(
                "/api/restart",
                method="POST",
                token=self.app.session_token,
                origin=self.app.origin,
            )
        self.assertEqual(status, 409)

    def test_health_is_independent_of_cluster(self) -> None:
        with patch.object(self.app, "inventory", side_effect=RuntimeError("CRC stopped")):
            status, payload = self.request("/api/health")
        self.assertEqual(status, 200)
        self.assertEqual(payload["service"], "aap-demo-dashboard")
        self.assertEqual(payload["repo_root"], str(REPO_ROOT))
        self.assertNotIn(self.app.session_token, json.dumps(payload))


@unittest.skipIf(
    os.environ.get("AAP_DEMO_TEST_SOCKET_SUPPORTED") == "false",
    "local TCP sockets are unavailable in this execution sandbox",
)
class DashboardBackgroundTests(unittest.TestCase):
    def test_background_return_reuse_and_real_restart(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            with socket.socket() as listener:
                listener.bind((dashboard.HOST, 0))
                port = listener.getsockname()[1]
            command = [
                sys.executable,
                str(SERVER_PATH),
                "--background",
                "--no-open",
                "--repo-root",
                str(REPO_ROOT),
                "--port",
                str(port),
            ]
            environment = os.environ.copy()
            environment["AAP_DEMO_DIR"] = temp_dir
            pid = None
            try:
                started = time.monotonic()
                result = subprocess.run(
                    command,
                    env=environment,
                    capture_output=True,
                    text=True,
                    timeout=15,
                    check=False,
                )
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                self.assertLess(time.monotonic() - started, 12)
                self.assertIn("running in background", result.stdout)
                health = dashboard.dashboard_health(port)
                self.assertIsNotNone(health)
                pid = health["pid"]
                self.assertNotEqual(pid, os.getpid())
                if os.name != "nt":
                    self.assertEqual(os.getsid(pid), pid)
                self.assertTrue((Path(temp_dir) / f"dashboard-{port}.log").is_file())
                reused = subprocess.run(
                    command,
                    env=environment,
                    capture_output=True,
                    text=True,
                    timeout=15,
                    check=False,
                )
                self.assertEqual(reused.returncode, 0, reused.stderr)
                self.assertIn("already running", reused.stdout)
                self.assertEqual(dashboard.dashboard_health(port)["pid"], pid)
                base_url = f"http://{dashboard.HOST}:{port}"
                with urllib.request.urlopen(base_url + "/api/session", timeout=3) as response:
                    token = json.load(response)["token"]
                request = urllib.request.Request(
                    base_url + "/api/restart",
                    data=b"{}",
                    method="POST",
                    headers={
                        "Content-Type": "application/json",
                        "Origin": base_url,
                        "X-AAP-Demo-Token": token,
                    },
                )
                with urllib.request.urlopen(request, timeout=3) as response:
                    self.assertEqual(response.status, 202)
                deadline = time.monotonic() + 10
                while time.monotonic() < deadline:
                    new_health = dashboard.dashboard_health(port)
                    if new_health and new_health["instance"] != health["instance"]:
                        break
                    time.sleep(0.1)
                else:
                    self.fail("Background dashboard did not restart")
                self.assertEqual(new_health["pid"], pid)
                with urllib.request.urlopen(base_url + "/api/session", timeout=3) as response:
                    self.assertNotEqual(json.load(response)["token"], token)
            finally:
                if pid is None:
                    health = dashboard.dashboard_health(port)
                    pid = health["pid"] if health else None
                if pid is not None:
                    os.kill(pid, signal.SIGTERM)
                    deadline = time.monotonic() + 5
                    while time.monotonic() < deadline and dashboard.dashboard_health(port):
                        time.sleep(0.1)

    def test_background_refuses_other_checkout(self) -> None:
        with (
            patch.object(
                dashboard,
                "dashboard_health",
                return_value={
                    "service": "aap-demo-dashboard",
                    "repo_root": "/different/checkout",
                    "pid": 1,
                },
            ),
            patch.object(dashboard.subprocess, "Popen") as spawn,
        ):
            with self.assertRaisesRegex(RuntimeError, "Another checkout"):
                dashboard.launch_background(REPO_ROOT, 8765, False)
            spawn.assert_not_called()

    def test_background_reuse_does_not_open_another_browser_tab(self) -> None:
        with (
            patch.object(
                dashboard,
                "dashboard_health",
                return_value={
                    "service": "aap-demo-dashboard",
                    "repo_root": str(REPO_ROOT),
                    "pid": 1,
                },
            ),
            patch.object(dashboard.webbrowser, "open") as open_browser,
        ):
            self.assertEqual(dashboard.launch_background(REPO_ROOT, 8765, True), 0)
            open_browser.assert_not_called()

    def test_non_default_dashboard_port_uses_an_independent_log(self) -> None:
        with (
            tempfile.TemporaryDirectory() as directory,
            patch.dict(os.environ, {"AAP_DEMO_DIR": directory}),
        ):
            self.assertEqual(
                dashboard.dashboard_log_path().name,
                "dashboard.log",
            )
            self.assertEqual(
                dashboard.dashboard_log_path(8766).name,
                "dashboard-8766.log",
            )

    def test_two_background_instances_coexist_on_separate_ports(self) -> None:
        with tempfile.TemporaryDirectory() as temp_dir:
            ports: list[int] = []
            for _ in range(2):
                with socket.socket() as listener:
                    listener.bind((dashboard.HOST, 0))
                    ports.append(listener.getsockname()[1])
            environment = os.environ.copy()
            environment["AAP_DEMO_DIR"] = temp_dir
            pids: list[int] = []
            try:
                for port in ports:
                    command = [
                        sys.executable,
                        str(SERVER_PATH),
                        "--background",
                        "--no-open",
                        "--repo-root",
                        str(REPO_ROOT),
                        "--port",
                        str(port),
                    ]
                    result = subprocess.run(
                        command,
                        env=environment,
                        capture_output=True,
                        text=True,
                        timeout=15,
                        check=False,
                    )
                    self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                    health = dashboard.dashboard_health(port)
                    self.assertIsNotNone(health)
                    pids.append(health["pid"])
                    self.assertTrue((Path(temp_dir) / f"dashboard-{port}.log").is_file())
                self.assertNotEqual(*pids)
            finally:
                for pid in pids:
                    try:
                        os.kill(pid, signal.SIGTERM)
                    except ProcessLookupError:
                        continue
                deadline = time.monotonic() + 5
                while time.monotonic() < deadline and any(
                    dashboard.dashboard_health(port) for port in ports
                ):
                    time.sleep(0.1)

    def test_background_child_failure_is_not_reported_as_success(self) -> None:
        with (
            tempfile.TemporaryDirectory() as temp_dir,
            patch.dict(os.environ, {"AAP_DEMO_DIR": temp_dir}),
            patch.object(dashboard, "dashboard_health", return_value=None),
            patch.object(dashboard.subprocess, "Popen") as spawn,
        ):
            spawn.return_value.poll.return_value = 1
            spawn.return_value.returncode = 1
            with self.assertRaisesRegex(RuntimeError, "Dashboard exited with code 1"):
                dashboard.launch_background(REPO_ROOT, 8765, False)
            spawn.return_value.terminate.assert_not_called()


if __name__ == "__main__":
    unittest.main()
