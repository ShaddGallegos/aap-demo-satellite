#!/usr/bin/env python3
"""Isolated Lightwell configuration and workflow safety regressions."""

from __future__ import annotations

import base64
import copy
import importlib.util
import json
import os
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path
from types import SimpleNamespace
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[1]
SPEC = importlib.util.spec_from_file_location("lightwell", ROOT / "addons/lightwell/provision.py")
assert SPEC and SPEC.loader
lightwell = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(lightwell)


def workflow() -> dict:
    jobs = [
        ("drain", "CI/CD Demo - Drain Load Balancer"),
        ("production", "CI/CD Demo - Deploy to Prod"),
        ("rollback", "CI/CD Demo - Rollback to Snapshot"),
    ]
    return {
        "name": lightwell.WORKFLOW,
        "triggers": [
            {
                "id": "ci",
                "type": "webhook_trigger",
                "parameters": {"webhook_path": "lightwell-ci-cd"},
            }
        ],
        "nodes": [
            {"id": "approve", "type": "approval", "parameters": {"fallback_decision": "reject"}},
            {"id": "note", "type": "agentic", "parameters": {"tool_selection_strategy": "NONE"}},
            *[
                {
                    "id": name,
                    "type": "aap_job_template",
                    "parameters": {"job_template_name": template},
                }
                for name, template in jobs
            ],
        ],
        "edges": [
            {"from": "ci", "to": "approve"},
            {"from": "approve", "to": "drain", "from_port": "approved"},
            {"from": "drain", "to": "production"},
            {"from": "production", "to": "rollback"},
        ],
    }


class API:
    def __init__(self) -> None:
        self.records = {
            ("organizations", "Default"): {"id": 1},
            ("inventories", "Lightwell CI/CD"): {"id": 2, "organization": 1},
            ("credentials", "Fleet SSH Key"): {"id": 3, "organization": 1},
            ("credentials", "Lightwell OpenFlake"): {
                "id": 4,
                "organization": 1,
                "credential_type": 10,
            },
            ("credentials", "Lightwell Gitea"): {"id": 5, "organization": 1, "credential_type": 11},
        }
        self.workflows: list[dict] = []
        self.accounts: list[dict] = []
        self.writes: list[tuple] = []
        self.reads: list[str] = []
        self.workflow_summaries_omit_labels = False
        self.host_count = 1
        self.host_name = "dedicated-app"

    def find(self, resource: str, name: str) -> dict | None:
        return self.records.get((resource, name))

    def wait_for_project_sync(self, project_id: int) -> None:
        pass

    def request(self, path: str, method: str = "GET", payload: dict | None = None) -> dict:
        if method != "GET":
            self.writes.append((path, method, payload))
        else:
            self.reads.append(path)
        if path.startswith("/inventories/"):
            return {"count": self.host_count, "results": [{"name": self.host_name}]}
        if path.startswith("/job_templates/?project="):
            records = [
                {**record, "name": name}
                for (kind, name), record in self.records.items()
                if kind == "job_templates"
            ]
            return {"count": len(records), "results": records}
        if path == "/credential_types/10/":
            return {"injectors": {"env": {"SN_PASSWORD": "{{ password }}"}}}
        if path == "/credential_types/11/":
            return {"injectors": {"extra_vars": {"gitea_token_override": "{{ token }}"}}}
        if path == "/projects?limit=100":
            return {"resources": [{"id": "default-project", "is_default": True}]}
        if path.startswith("/service_accounts"):
            if method == "POST":
                self.accounts.append({**(payload or {}), "id": "caller"})
                return self.accounts[-1]
            return {"resources": self.accounts}
        if path == "/workflows?limit=100":
            if self.workflow_summaries_omit_labels:
                return {
                    "resources": [
                        {key: value for key, value in record.items() if key != "labels"}
                        for record in self.workflows
                    ]
                }
            return {"resources": self.workflows}
        if path == "/workflows" and method == "POST":
            self.workflows.append({**(payload or {}), "id": "pipeline"})
            return self.workflows[-1]
        if path == "/workflows/pipeline" and method == "PATCH":
            self.workflows[0].update(payload or {})
            return self.workflows[0]
        if path == "/workflows/pipeline":
            return self.workflows[0]
        if (
            path.startswith("/job_templates/")
            and path.endswith("/credentials/")
            and method == "GET"
        ):
            return {"results": []}
        if method == "POST" and path in {"/projects/", "/job_templates/"}:
            record = {**(payload or {}), "id": len(self.records) + 10}
            self.records[(path.strip("/"), record["name"])] = record
            return record
        if method in {"PATCH", "POST", "DELETE"}:
            return {}
        raise AssertionError((path, method))


class LightwellTests(unittest.TestCase):
    def setUp(self) -> None:
        self.api = API()
        self.ao = API()
        self.importer = lightwell.load_helper("test_lightwell_import", "import-demos.py")
        self.config = {
            "gitea": "https://git.example.test",
            "openflake": "https://itsm.example.test",
            "inventory": "Lightwell CI/CD",
            "machine_credential": "Fleet SSH Key",
            "itsm_credential": "Lightwell OpenFlake",
            "git_credential": "Lightwell Gitea",
        }
        self.bindings = {
            name: name
            for name in (
                "aap_credential_id",
                "aap_integration_id",
                "agent_credential_id",
                "agent_integration_id",
                "agent_model_id",
            )
        }

    def provision(self) -> None:
        def download(url: str, target: Path) -> None:
            self.assertIn(lightwell.REF, url)
            target.write_text(json.dumps(workflow()))

        with patch.object(self.importer, "download_archive", side_effect=download):
            lightwell.provision(self.api, self.ao, self.importer, self.bindings, self.config)

    def test_repeated_configuration_preserves_approval_and_disables_agent_tools(self) -> None:
        self.provision()
        self.provision()
        self.assertEqual(len(self.ao.workflows), 1)
        document = self.ao.workflows[0]["workflow_definition"]
        approval = next(node for node in document["nodes"] if node["type"] == "approval")
        self.assertEqual(approval["parameters"]["fallback_decision"], "reject")
        agent = next(node for node in document["nodes"] if node["type"] == "agentic")
        self.assertEqual(agent["parameters"]["tool_selection_strategy"], "NONE")
        self.assertNotIn("integration_connections", agent["parameters"])
        self.assertEqual(agent["parameters"]["llm_model_id"], "agent_model_id")
        trigger = document["triggers"][0]
        self.assertEqual(trigger["type"], "manual_trigger")
        self.assertEqual(trigger["parameters"], {})
        self.assertNotIn("${trigger.", json.dumps(document["nodes"]))
        self.assertEqual(self.ao.workflows[0]["labels"]["upstream_ref"], lightwell.REF)
        self.assertEqual(
            len([key for key in self.api.records if key[0] == "job_templates"]),
            len(lightwell.TEMPLATES),
        )
        self.assertFalse(any("/launch/" in path for path, _, _ in self.api.writes))

    def test_repeated_configuration_reads_workflow_detail_when_list_omits_labels(self) -> None:
        self.provision()
        self.ao.workflow_summaries_omit_labels = True
        self.provision()
        self.assertEqual(len(self.ao.workflows), 1)
        self.assertIn("/workflows/pipeline", self.ao.reads)

    def test_legacy_project_owned_workflow_is_migrated_only_after_safety_validation(self) -> None:
        self.ao.workflows = [
            {
                "id": "pipeline",
                "name": lightwell.WORKFLOW,
                "labels": dict(lightwell.LEGACY_WORKFLOW_LABELS),
                "is_enabled": False,
                "version": {"workflow_definition": workflow()},
            }
        ]
        self.provision()
        labels = self.ao.workflows[0]["labels"]
        self.assertEqual(labels["lightwell-managed"], "true")
        self.assertEqual(labels["upstream_ref"], lightwell.REF)

    def test_legacy_workflow_with_unsafe_definition_is_not_adopted(self) -> None:
        document = workflow()
        document["nodes"][1]["parameters"]["tool_selection_strategy"] = "ALL"
        self.ao.workflows = [
            {
                "id": "pipeline",
                "name": lightwell.WORKFLOW,
                "labels": dict(lightwell.LEGACY_WORKFLOW_LABELS),
                "is_enabled": False,
                "version": {"workflow_definition": document},
            }
        ]
        with self.assertRaisesRegex(RuntimeError, "unmanaged"):
            self.provision()
        self.assertEqual(self.api.writes, [])

    def test_missing_prerequisites_fail_before_any_writes(self) -> None:
        for missing in ("inventory", "machine_credential", "itsm_credential", "git_credential"):
            with self.subTest(missing=missing):
                config = {**self.config, missing: "missing"}
                with self.assertRaisesRegex(RuntimeError, "missing"):
                    lightwell.provision(self.api, self.ao, self.importer, self.bindings, config)
                self.assertEqual(self.api.writes, [])
                self.assertEqual(self.ao.writes, [])

    def test_missing_managed_inventory_explains_safe_prepare_action(self) -> None:
        self.api.records.pop(("inventories", "Lightwell CI/CD"))
        with self.assertRaisesRegex(RuntimeError, "LIGHTWELL_APP_NODE=<node>.*--prepare"):
            self.provision()
        self.assertEqual(self.api.writes, [])
        self.assertEqual(self.ao.writes, [])

    def test_client_retries_transient_get_without_retrying_writes(self) -> None:
        class Parent:
            calls: list[tuple[str, str]] = []

            def __init__(self, *_args: object) -> None:
                pass

            def request(self, path: str, method: str = "GET", _payload: object = None) -> dict:
                self.calls.append((path, method))
                if method == "GET" and len(self.calls) < 3:
                    raise RuntimeError(f"{method} {path} returned HTTP 503: unavailable")
                if method == "POST":
                    raise RuntimeError(f"{method} {path} returned HTTP 503: unavailable")
                return {"results": []}

        with patch.object(lightwell, "load_helper", return_value=SimpleNamespace(AAP=Parent)):
            with patch.dict(
                os.environ,
                {"LIGHTWELL_AAP_ROUTE": "aap.example.test", "LIGHTWELL_AO_ROUTE": "ao.example.test"},
            ):
                api, _ = lightwell.clients({"aap_token": "aap", "ao_token": "ao"})
        with patch.object(lightwell.time, "sleep") as sleep:
            self.assertEqual(api.request("/projects/154/"), {"results": []})
            with self.assertRaisesRegex(RuntimeError, "POST /projects/154/update/ returned HTTP 503"):
                api.request("/projects/154/update/", "POST")
        self.assertEqual(Parent.calls, [
            ("/projects/154/", "GET"),
            ("/projects/154/", "GET"),
            ("/projects/154/", "GET"),
            ("/projects/154/update/", "POST"),
        ])
        self.assertEqual(sleep.call_count, 2)

    def test_native_activation_publishes_only_the_reviewed_safe_version(self) -> None:
        document = workflow()
        lightwell.configure_manual_trigger(document)
        summary = {
            "id": "owned",
            "name": lightwell.WORKFLOW,
            "labels": {"lightwell-managed": "true", "upstream_ref": lightwell.REF},
        }
        draft = {"version": {"version": 3, "workflow_definition": document}, "is_enabled": False}
        ao = Mock()
        ao.request.side_effect = [
            {"resources": [summary]},
            draft,
            {},
            {**draft, "is_enabled": True, "published_version_number": 3},
        ]
        lightwell.activate_workflow(ao)
        publication = ao.request.call_args_list[2]
        self.assertEqual(publication.args[:2], ("/workflows/owned/versions/3/publish", "POST"))
        self.assertEqual(publication.args[2]["expected_version"], 3)
        document["triggers"][0]["type"] = "webhook_trigger"
        ao.reset_mock()
        ao.request.side_effect = [{"resources": [summary]}, draft]
        with self.assertRaisesRegex(RuntimeError, "manual trigger"):
            lightwell.activate_workflow(ao)
        self.assertEqual(ao.request.call_count, 2)

    def test_shared_or_core_inventory_is_rejected(self) -> None:
        for count, name in ((3, "fleet"), (1, "satellite.demo.lab"), (1, "localhost")):
            with self.subTest(count=count, name=name):
                self.api.host_count, self.api.host_name = count, name
                with self.assertRaises(RuntimeError):
                    self.provision()
                self.assertEqual(self.api.writes, [])

    def test_unmanaged_template_is_not_overwritten(self) -> None:
        self.api.records[("job_templates", next(iter(lightwell.TEMPLATES)))] = {
            "id": 99,
            "name": "existing-user-template",
            "description": "user-owned",
        }
        with self.assertRaisesRegex(RuntimeError, "unmanaged"):
            self.provision()
        self.assertEqual(self.api.writes, [])

    def test_approval_bypass_and_agent_tools_are_rejected(self) -> None:
        for kind in ("missing", "bypass", "rejection-edge", "tools"):
            document = copy.deepcopy(workflow())
            if kind == "missing":
                document["nodes"] = [
                    node for node in document["nodes"] if node["type"] != "approval"
                ]
            elif kind == "bypass":
                document["edges"].append({"from": "ci", "to": "production"})
            elif kind == "rejection-edge":
                document["edges"][1]["from_port"] = "rejected"
            else:
                document["nodes"][1]["parameters"]["tool_selection_strategy"] = "ALL"
            with self.subTest(kind=kind), self.assertRaises(RuntimeError):
                lightwell.validate_workflow(document)

    def test_service_url_rejects_embedded_credentials_and_unsafe_schemes(self) -> None:
        for value in (
            "",
            "http://git.example.test",
            "https://user:secret@git.test",
            "javascript:alert(1)",
        ):
            with self.subTest(value=value), patch.dict(os.environ, {"TEST_SERVICE_URL": value}):
                with self.assertRaises(ValueError) as error:
                    lightwell.service_url("TEST_SERVICE_URL")
                self.assertNotIn("secret", str(error.exception))

    def test_cleanup_removes_only_owned_workflow_templates_and_project(self) -> None:
        self.api.records[("projects", lightwell.PROJECT)] = {
            "id": 55,
            "description": lightwell.MARKER,
        }
        name = next(iter(lightwell.TEMPLATES))
        self.api.records[("job_templates", name)] = {
            "id": 56,
            "project": 55,
            "description": lightwell.MARKER,
        }
        self.ao.workflows = [
            {"id": "owned", "labels": {"lightwell-managed": "true"}},
            {"id": "user", "labels": {}},
        ]
        lightwell.remove(self.api, self.ao, self.importer)
        self.assertEqual(self.ao.writes, [("/workflows/owned", "DELETE", None)])
        self.assertEqual(
            self.api.writes,
            [
                ("/job_templates/56/", "DELETE", None),
                ("/projects/55/", "DELETE", None),
            ],
        )

    def test_changed_workflow_name_is_rejected(self) -> None:
        document = workflow()
        document["name"] = "Unmanaged workflow"
        with self.assertRaisesRegex(RuntimeError, "Unexpected upstream workflow name"):
            lightwell.validate_workflow(document)

    def test_cleanup_refuses_unmanaged_project_references_before_mutation(self) -> None:
        self.api.records[("projects", lightwell.PROJECT)] = {
            "id": 55,
            "description": lightwell.MARKER,
        }
        self.api.records[("job_templates", "Unmanaged user template")] = {
            "id": 56,
            "project": 55,
            "description": "User-owned",
        }
        with self.assertRaisesRegex(RuntimeError, "unmanaged"):
            lightwell.remove(self.api, self.ao, self.importer)
        self.assertEqual(self.api.writes, [])
        self.assertEqual(self.ao.writes, [])


class PreparationTests(unittest.TestCase):
    def setUp(self) -> None:
        self.module = lightwell.load_helper("test_lightwell_prepare", "../../lightwell/prepare.py")
        self.temporary = tempfile.TemporaryDirectory()
        self.addCleanup(self.temporary.cleanup)
        self.root = Path(self.temporary.name)
        self.environment = patch.dict(
            os.environ,
            {
                "AAP_DEMO_LIGHTWELL_DIR": str(self.root),
                "AAP_DEMO_DIR": str(self.root),
                "LIGHTWELL_AO_ROUTE": "ao.example.test",
                "LIGHTWELL_APP_NODE": "4",
            },
        )
        self.environment.start()
        self.addCleanup(self.environment.stop)
        self.config = {
            "owner": self.module.MARKER,
            "gitea": "https://git.example.test",
            "gitea_uuid": "owned-vm",
            "openflake": "https://changes.example.test",
        }
        self.module.save(self.config)
        node = self.root / "fleet/node-4"
        node.mkdir(parents=True)
        (node / "meta").write_text("INDEX=4\nMEMORY_MB=4096\n")

    def test_underprovisioned_app_host_fails_before_aap_writes(self) -> None:
        (self.root / "fleet/node-4/meta").write_text("INDEX=4\nMEMORY_MB=1024\n")
        api = Mock()
        with self.assertRaisesRegex(RuntimeError, "at least 4 GiB"):
            self.module.prepare_aap(api)
        api.find.assert_not_called()
        api.request.assert_not_called()

    def test_preparing_aap_preserves_app_name_and_strict_ssh_credential(self) -> None:
        api = Mock()
        api.find.side_effect = lambda kind, name: {"id": 9 if name == "Fleet" else 1}
        api.request.side_effect = [
            {
                "count": 1,
                "results": [
                    {
                        "variables": json.dumps(
                            {"ansible_host": "192.0.2.1", "ansible_port": 2204}
                        ),
                    }
                ],
            },
            {"results": []},
            {},
        ]
        with (
            patch.object(self.module, "prepare_platform_ca"),
            patch.object(self.module, "managed", return_value={"id": 5}) as managed,
            patch.object(self.module, "credential", return_value="synthetic"),
            patch.object(self.module.gitea, "vault", return_value="synthetic"),
            patch.object(
                self.module.gitea,
                "run",
                return_value="[127.0.0.1]:2204 ssh-ed25519 synthetic-public-key",
            ),
        ):
            self.module.prepare_aap(api)
        saved = json.loads((self.root / "config.json").read_text())
        self.assertEqual(saved["app_host"], "aap-fleet-node-4")
        variables = json.loads(api.request.call_args.args[2]["variables"])
        self.assertIn("StrictHostKeyChecking=yes", variables["ansible_ssh_common_args"])
        trust = next(
            call.args[-1]
            for call in managed.call_args_list
            if call.args[1:3] == ("credentials", "Lightwell SSH Host Trust")
        )
        self.assertIn("[192.0.2.1]:2204 ssh-ed25519", trust["inputs"]["known_hosts"])

    def test_platform_ca_refuses_other_owners_before_writing(self) -> None:
        for bundle, secret in (
            ("another-bundle", ""),
            (None, json.dumps({"metadata": {"labels": {}}})),
        ):
            platform = {
                "items": [{"metadata": {"name": "aap"}, "spec": {"bundle_cacert_secret": bundle}}]
            }
            with (
                self.subTest(bundle=bundle),
                patch.object(
                    self.module.gitea, "run", side_effect=[json.dumps(platform), secret]
                ) as run,
            ):
                with self.assertRaisesRegex(RuntimeError, "owner|unowned"):
                    self.module.prepare_platform_ca()
                self.assertFalse(
                    any("apply" in call.args or "patch" in call.args for call in run.call_args_list)
                )

    def test_runner_uses_native_post_and_owned_bridge_not_crc_loopback(self) -> None:
        (self.root / "state.json").write_text(
            json.dumps(
                {
                    "uuid": "owned-vm",
                    "ip": "192.168.122.4",
                }
            )
        )
        (self.root / "crc-ingress-ca.crt").write_text("public test CA")
        with (
            patch.object(self.module.gitea, "data_root", return_value=self.root),
            patch.object(self.module.gitea, "check_domain"),
            patch.object(
                self.module.gitea,
                "virsh",
                return_value='<network><ip address="192.168.122.1"/></network>',
            ),
            patch.object(self.module.gitea, "Guest") as guest,
            patch.object(self.module.gitea, "run") as run,
            patch.object(self.module, "git_api", return_value={"token": "synthetic"}) as git,
        ):
            self.module.runner("transient-key")
        self.assertEqual(git.call_args.kwargs["method"], "POST")
        self.assertEqual(run.call_args.args[-2:], ("192.168.122.4", "192.168.122.1"))
        self.assertIn('"crc_ip": "192.168.122.1"', guest.return_value.ssh.call_args.args[1])

    def test_owned_nonempty_repository_is_never_reseeded(self) -> None:
        with patch.object(
            self.module,
            "git_api",
            return_value=[
                {
                    "full_name": "aap-demo/inventory-service",
                    "description": self.module.MARKER,
                    "empty": False,
                }
            ],
        ) as git:
            self.module.prepare_repository(self.config)
        self.assertEqual(git.call_count, 1)

    def test_ci_context_is_synced_without_ao_credentials_or_webhook(self) -> None:
        writes = []

        def git(config, path, payload=None, method="GET"):
            if method == "POST":
                writes.append((path, payload))
                return {}
            name = path.split("/contents/")[1].partition("?")[0]
            return {
                "content": base64.b64encode(
                    (self.module.HERE / "seed" / name).read_bytes()
                ).decode()
            }

        with patch.object(self.module, "git_api", side_effect=git):
            self.module.configure_manual_ci()
        self.assertEqual(writes, [])
        workflow = (self.module.HERE / "seed/.gitea/workflows/ci.yml").read_text()
        self.assertIn("Display manual AO demonstration inputs", workflow)
        self.assertNotIn("AO_CLIENT_SECRET", workflow)

    def test_seed_demo_change_uses_only_the_managed_local_itsm_service(self) -> None:
        calls = []

        def request(origin, path, authorization, payload=None, method="GET"):
            calls.append((origin, path, authorization, payload, method))
            return {"result": {"number": "CHG0000042"}}

        with (
            patch.object(self.module.gitea, "vault", return_value="local-password"),
            patch.object(self.module, "request", side_effect=request),
        ):
            self.assertEqual(self.module.seed_demo_change(), "CHG0000042")
        self.assertEqual(calls[0][1], "/api/flake/table/change_request")
        self.assertEqual(calls[0][4], "POST")
        self.assertIn("never contacts ServiceNow", calls[0][3]["description"])

    def test_full_demo_reuses_only_marked_host_or_reconstructs_one(self) -> None:
        source = (ROOT / "aap-demo.sh").read_text()
        helper = source.split("_aap_demo_lightwell_ensure_application_node() {", 1)[1].split("\n}\n", 1)[0]
        function = source.split("_full_demo_lightwell_enable() {", 1)[1].split("\n}\n", 1)[0]
        script = (
            "_aap_demo_lightwell_ensure_application_node() {"
            + helper
            + "\n}\n"
            "_full_demo_lightwell_enable() {"
            + function
            + "\n}\n"
            + """
_err() { echo "$*" >&2; }
cmd_enable() { printf 'enable %s app=%s\\n' "$*" "${LIGHTWELL_APP_NODE:-unset}"; }
cmd_fleet() {
  echo "fleet $*"
  if [ "$1" = add ]; then
    test "$FLEET_NODE_MEM" = 4096
    FLEET_CREATED_INDICES=(5)
    mkdir -p "$AAP_DEMO_DIR/fleet/node-5"
  fi
}
_full_demo_lightwell_enable
"""
        )
        os.environ["AAP_DEMO_LIGHTWELL_RETRY_SECONDS"] = "0"
        for state in ("owned", "unowned", "absent"):
            self.module.save({**self.config, "app_index": 4})
            node = self.root / "fleet/node-4"
            node.mkdir(exist_ok=True)
            marker = node / "lightwell-owner"
            marker.unlink(missing_ok=True)
            if state == "owned":
                marker.write_text(self.module.MARKER)
            elif state == "absent":
                shutil.rmtree(node)
            result = subprocess.run(
                ["bash", "-euc", script],
                env=os.environ,
                capture_output=True,
                text=True,
                timeout=15,
            )
            with self.subTest(state=state):
                if state == "unowned":
                    self.assertNotEqual(result.returncode, 0)
                    self.assertNotIn("enable lightwell", result.stdout)
                else:
                    self.assertEqual(result.returncode, 0, result.stderr)
                    index = 5 if state == "absent" else 4
                    self.assertIn(f"enable lightwell --prepare app={index}", result.stdout)
                    self.assertEqual(
                        json.loads((self.root / "config.json").read_text())["app_index"], index
                    )

        # A first-run profile has no retained service configuration yet. It
        # must still reserve exactly one marked application host and defer
        # writing configuration until prepare-services has established it.
        (self.root / "config.json").unlink(missing_ok=True)
        shutil.rmtree(self.root / "fleet", ignore_errors=True)
        result = subprocess.run(
            ["bash", "-euc", script],
            env=os.environ,
            capture_output=True,
            text=True,
            timeout=15,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("enable lightwell --prepare app=5", result.stdout)
        self.assertEqual(
            (self.root / "fleet/node-5/lightwell-owner").read_text().strip(), self.module.MARKER
        )
        self.assertFalse((self.root / "config.json").exists())

    def test_managed_prepare_allocates_one_owned_node_without_an_index(self) -> None:
        source = (ROOT / "aap-demo.sh").read_text()
        helper = source.split("_aap_demo_lightwell_ensure_application_node() {", 1)[1].split("\n}\n", 1)[0]
        script = (
            "_aap_demo_lightwell_ensure_application_node() {"
            + helper
            + "\n}\n"
            + """
_err() { echo "$*" >&2; }
cmd_fleet() {
  test "$1" = add && test "$2" = 1 && test "$3" = --image && test "$4" = rhel9
  test "$FLEET_NODE_MEM" = 4096
  FLEET_CREATED_INDICES=(5)
  mkdir -p "$AAP_DEMO_DIR/fleet/node-5"
}
_aap_demo_lightwell_ensure_application_node
test "$LIGHTWELL_APP_NODE" = 5
test "$(cat "$AAP_DEMO_DIR/fleet/node-5/lightwell-owner")" = 'Managed by aap-demo lightwell'
"""
        )
        environment = dict(os.environ)
        environment.pop("LIGHTWELL_APP_NODE", None)
        environment["AAP_DEMO_LIGHTWELL_DIR"] = str(self.root / "new-state")
        result = subprocess.run(
            ["bash", "-euc", script], env=environment, capture_output=True, text=True, timeout=15,
        )
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertIn("Preparing one dedicated 4096-MiB", result.stdout)

    def test_managed_prepare_reconciles_gitea_before_lightwell_dependencies(self) -> None:
        source = (ROOT / "aap-demo.sh").read_text()
        block = source.split('if [ "$addon" = "lightwell"', 1)[1].split(
            'if [ "$addon" = "servicenow-ai-remediation"', 1
        )[0]
        self.assertIn('_ensure_addon_dependency gitea || return 1', block)
        self.assertLess(
            block.index('_ensure_addon_dependency gitea || return 1'),
            block.index('_aap_demo_lightwell_ensure_application_node || return 1'),
        )


@unittest.skipIf(os.name == "nt", "Bash-only addon lifecycle")
class DeployLifecycleTests(unittest.TestCase):
    def test_temporary_token_is_revoked_on_success_and_provision_failure(self) -> None:
        for provision_status, revoke_codes, expected_status in (
            (0, "204", 0),
            (1, "204", 1),
            (0, "error", 1),
            (0, "503,204", 0),
        ):
            with self.subTest(provision=provision_status, revoke=revoke_codes):
                with tempfile.TemporaryDirectory() as directory:
                    root = Path(directory)
                    addon = root / "addons/lightwell"
                    includes = root / "includes"
                    bin_dir = root / "bin"
                    for folder in (addon, includes, bin_dir):
                        folder.mkdir(parents=True)
                    shutil.copy(ROOT / "addons/lightwell/deploy.sh", addon)
                    shutil.copy(ROOT / "includes/secure-curl.sh", includes)
                    (includes / "addon-wire.sh").write_text("""
wire_aap_route_host() { echo aap.example.test; }
wire_ao_route_host() { echo ao.example.test; }
wire_aap_admin_password() { printf synthetic-password; }
wire_ao_admin_password() { printf synthetic-password; }
WIRE_AAP_CREDENTIAL_NAME=AAP
WIRE_AAP_INTEGRATION_NAME=AAP
wire_ao_find_credential_by_name() { wire_ao_api GET /credentials >/dev/null; echo aap-credential; }
wire_ao_find_integration_by_name() { echo aap-integration; }
wire_ao_llm_agent_credential_id() { echo agent-credential; }
wire_ao_llm_agent_integration_id() { echo agent-integration; }
wire_ao_llm_agent_model_id() { echo agent-model; }
""")
                    (bin_dir / "python3").write_text("""#!/usr/bin/env bash
set -euo pipefail
if [ "${2:-}" = --preflight ]; then exit 0; fi
jq -e '.aap_token == "synthetic-token" and .bindings.agent_model_id == "agent-model"' <&3 >/dev/null
exit "$MOCK_PROVISION_STATUS"
""")
                    (bin_dir / "curl").write_text("""#!/usr/bin/env bash
set -euo pipefail
printf '%s\\n' "$*" >>"$MOCK_REQUESTS"
if [[ "$*" == *"-X DELETE"* ]]; then
  echo revoked >>"$MOCK_REQUESTS"
  attempt=0
  [ -f "$MOCK_DELETE_ATTEMPTS" ] && attempt=$(cat "$MOCK_DELETE_ATTEMPTS")
  attempt=$((attempt + 1))
  printf '%s' "$attempt" >"$MOCK_DELETE_ATTEMPTS"
  IFS=, read -r -a responses <<<"$MOCK_REVOKE_CODES"
  response="${responses[$((attempt - 1))]:-${responses[${#responses[@]} - 1]}}"
  if [ "$response" = error ]; then exit 1; fi
  printf '%s' "$response"
elif [[ "$*" == *"/api/gateway/v1/tokens/"* ]]; then
  printf '{"id":7,"token":"synthetic-token"}'
elif [[ "$*" == *"/auth/login"* ]]; then
  printf '{"access_token":"synthetic-ao-token"}'
else
  printf '{}'
fi
""")
                    for executable in bin_dir.iterdir():
                        executable.chmod(0o700)
                    (bin_dir / "sleep").write_text("#!/bin/sh\nexit 0\n")
                    (bin_dir / "sleep").chmod(0o700)
                    requests = root / "requests"
                    delete_attempts = root / "delete-attempts"
                    result = subprocess.run(
                        ["bash", str(addon / "deploy.sh")],
                        env={
                            **os.environ,
                            "PATH": f"{bin_dir}:{os.environ['PATH']}",
                            "AAP_DEMO_DIR": str(root / "state"),
                            "LIGHTWELL_GITEA_URL": "https://git.example.test",
                            "LIGHTWELL_OPENFLAKE_URL": "https://changes.example.test",
                            "MOCK_PROVISION_STATUS": str(provision_status),
                            "MOCK_REVOKE_CODES": revoke_codes,
                            "MOCK_DELETE_ATTEMPTS": str(delete_attempts),
                            "MOCK_REQUESTS": str(requests),
                        },
                        capture_output=True,
                        text=True,
                        timeout=15,
                    )
                    self.assertEqual(result.returncode, expected_status)
                    calls = requests.read_text()
                    self.assertIn("revoked", calls)
                    for secret in ("synthetic-password", "synthetic-token", "synthetic-ao-token"):
                        self.assertNotIn(secret, calls + result.stdout + result.stderr)
                    if revoke_codes == "error":
                        self.assertIn("Could not revoke temporary AAP setup token", result.stderr)
                    if revoke_codes == "503,204":
                        self.assertIn("retrying in 5s", result.stderr)
                        self.assertEqual(delete_attempts.read_text(), "2")
                    self.assertEqual(
                        (root / "state/lightwell/services.json").exists(),
                        provision_status == 0,
                    )


if __name__ == "__main__":
    unittest.main()
