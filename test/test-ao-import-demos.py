"""Focused normalization tests for the AO demo importer."""

import importlib.util
from pathlib import Path
import subprocess
import unittest
from unittest import mock
from types import SimpleNamespace


SCRIPT = Path(__file__).parents[1] / "addons" / "ao" / "scripts" / "import-demos.py"
SPEC = importlib.util.spec_from_file_location("import_demos", SCRIPT)
assert SPEC and SPEC.loader
IMPORT_DEMOS = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(IMPORT_DEMOS)


class NormalizeWebhookTests(unittest.TestCase):
    def test_scopes_a_generic_template_name_to_its_source_demo(self):
        workflow = {
            "nodes": [{
                "type": "aap_job_template",
                "parameters": {"job_template_name": "Notify Chatroom"},
            }]
        }

        normalized = IMPORT_DEMOS.normalize(
            workflow,
            "aap-credential",
            source=Path("disk-utilization/ao/disk-demo-101.json"),
        )

        self.assertEqual(
            normalized["nodes"][0]["parameters"]["job_template_name"],
            "Disk Utilization | Notify Chatroom",
        )

    def test_migrates_legacy_cve_template_names_to_the_current_catalog(self):
        self.assertEqual(
            IMPORT_DEMOS.scoped_template_name(
                Path("cve-remediation/ao/rhel-cve-remediation-legacy.json"),
                "CVE - Fetch from Lightspeed and Commit to Gitea",
            ),
            "CVE - Fetch and Commit",
        )

    def test_binds_agentic_node_to_provider_integration_and_model(self):
        workflow = {
            "nodes": [{
                "type": "agentic",
                "parameters": {
                    "model": "stale-model",
                    "integration_id": "stale-integration",
                },
            }]
        }

        normalized = IMPORT_DEMOS.normalize(
            workflow,
            "aap-credential",
            agent_credential_id="llm-credential",
            agent_integration_id="llm-integration",
            agent_model_id="llm-model",
        )

        parameters = normalized["nodes"][0]["parameters"]
        self.assertEqual(parameters["credential_id"], "llm-credential")
        self.assertEqual(parameters["integration_id"], "llm-integration")
        self.assertEqual(parameters["llm_model_id"], "llm-model")
        self.assertNotIn("model", parameters)

    def test_authorizes_legacy_webhook_with_local_service_account(self):
        workflow = {
            "triggers": [{
                "id": "trigger_webhook",
                "type": "webhook_trigger",
                "parameters": {"webhook_path": "splunk-cert-alert"},
            }]
        }

        normalized = IMPORT_DEMOS.normalize(
            workflow,
            "aap-credential",
            webhook_service_account_id="service-account-id",
        )

        self.assertEqual(
            normalized["triggers"][0]["parameters"]["authorized_service_account_ids"],
            ["service-account-id"],
        )

    def test_preserves_existing_service_account_allow_list(self):
        workflow = {
            "triggers": [{
                "type": "webhook_trigger",
                "parameters": {
                    "webhook_path": "alert",
                    "authorized_service_account_ids": ["upstream-account-id"],
                },
            }]
        }

        normalized = IMPORT_DEMOS.normalize(
            workflow,
            "aap-credential",
            webhook_service_account_id="local-account-id",
        )

        self.assertEqual(
            normalized["triggers"][0]["parameters"]["authorized_service_account_ids"],
            ["upstream-account-id"],
        )

    def test_drops_stale_mcp_connection_when_local_binding_is_missing(self):
        workflow = {
            "nodes": [{
                "type": "agentic",
                "parameters": {
                    "integration_connections": [{
                        "integration_id": "old-integration",
                        "credential_id": "old-credential",
                    }],
                },
            }]
        }

        normalized = IMPORT_DEMOS.normalize(workflow, "aap-credential")

        self.assertNotIn(
            "integration_connections",
            normalized["nodes"][0]["parameters"],
        )


class ExistingWorkflowProjectTests(unittest.TestCase):
    def test_rejects_existing_workflow_from_different_project(self):
        with self.assertRaisesRegex(ValueError, "different AO project"):
            IMPORT_DEMOS.validate_existing_workflow_project(
                {"id": "workflow-id", "project_id": "old-project"},
                "target-project",
            )

    def test_accepts_existing_workflow_in_target_project(self):
        IMPORT_DEMOS.validate_existing_workflow_project(
            {"id": "workflow-id", "project_id": "target-project"},
            "target-project",
        )


class ImportSelectionTests(unittest.TestCase):
    def args(self):
        return SimpleNamespace(
            route="ao.example.test",
            token="synthetic",
            project_id=None,
            webhook_service_account_name="aap-demo webhook caller",
        )

    def test_rejects_ambiguous_default_project_before_mutation(self):
        with mock.patch.object(
            IMPORT_DEMOS,
            "request",
            return_value={"resources": [{"id": "one", "is_default": True}, {"id": "two", "is_default": True}]},
        ) as request:
            with self.assertRaisesRegex(RuntimeError, "Ambiguous default AO project"):
                IMPORT_DEMOS.import_workflows(self.args())
        request.assert_called_once()

    def test_rejects_ambiguous_webhook_account_before_mutation(self):
        with mock.patch.object(
            IMPORT_DEMOS,
            "request",
            side_effect=[
                {"resources": [{"id": "default", "is_default": True}]},
                {"resources": [
                    {"id": "one", "name": "aap-demo webhook caller", "project_id": "default"},
                    {"id": "two", "name": "aap-demo webhook caller", "project_id": "default"},
                ]},
            ],
        ) as request:
            with self.assertRaisesRegex(RuntimeError, "Ambiguous AO webhook service-account"):
                IMPORT_DEMOS.import_workflows(self.args())
        self.assertEqual(request.call_count, 2)

    def test_rejects_ambiguous_workflow_before_reading_sources_or_mutation(self):
        with mock.patch.object(
            IMPORT_DEMOS,
            "request",
            side_effect=[
                {"resources": [{"id": "default", "is_default": True}]},
                {"resources": [
                    {
                        "id": "caller",
                        "name": "aap-demo webhook caller",
                        "project_id": "default",
                    },
                ]},
                {"resources": [
                    {"id": "one", "name": "Duplicate"},
                    {"id": "two", "name": "Duplicate"},
                ]},
            ],
        ) as request:
            with self.assertRaisesRegex(RuntimeError, "Ambiguous AO workflow name"):
                IMPORT_DEMOS.import_workflows(self.args())
        self.assertEqual(request.call_count, 3)


class DownloadArchiveTests(unittest.TestCase):
    @mock.patch.object(IMPORT_DEMOS.subprocess, "run")
    @mock.patch.dict(
        IMPORT_DEMOS.os.environ,
        {
            "CURL_CA_BUNDLE": "/tmp/crc-ingress-ca.crt",
            "SSL_CERT_FILE": "/tmp/crc-ingress-ca.crt",
            "REQUESTS_CA_BUNDLE": "/tmp/corporate-ca-bundle.crt",
        },
    )
    def test_uses_native_tls_without_standalone_ingress_ca(self, run):
        destination = Path("/tmp/aap-demo-test-archive.tar.gz")

        IMPORT_DEMOS.download_archive("https://github.example/archive.tar.gz", destination)

        command = run.call_args.args[0]
        self.assertEqual(command[0], "curl")
        self.assertIn("--fail", command)
        self.assertIn("--location", command)
        self.assertNotIn("--insecure", command)
        self.assertEqual(command[-2:], [str(destination), "https://github.example/archive.tar.gz"])
        call = run.call_args
        self.assertEqual(call.kwargs["check"], True)
        self.assertEqual(call.kwargs["capture_output"], True)
        self.assertEqual(call.kwargs["text"], True)
        self.assertNotIn("CURL_CA_BUNDLE", call.kwargs["env"])
        self.assertNotIn("SSL_CERT_FILE", call.kwargs["env"])
        self.assertEqual(
            call.kwargs["env"]["REQUESTS_CA_BUNDLE"],
            "/tmp/corporate-ca-bundle.crt",
        )

    @mock.patch.object(IMPORT_DEMOS.subprocess, "run")
    def test_reports_curl_tls_failure(self, run):
        run.side_effect = subprocess.CalledProcessError(
            60,
            ["curl"],
            stderr="SSL certificate problem: unable to get local issuer certificate",
        )

        with self.assertRaisesRegex(RuntimeError, "unable to get local issuer certificate"):
            IMPORT_DEMOS.download_archive(
                "https://github.example/archive.tar.gz",
                Path("/tmp/aap-demo-test-archive.tar.gz"),
            )


if __name__ == "__main__":
    unittest.main()
