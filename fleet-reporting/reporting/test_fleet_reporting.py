import importlib.util
from pathlib import Path


MODULE_PATH = Path(__file__).with_name("fleet_reporting.py")
SPEC = importlib.util.spec_from_file_location("fleet_reporting", MODULE_PATH)
MODULE = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(MODULE)


def test_report_html_escapes_evidence() -> None:
    result = MODULE.report_html({"generated_at": "2026-12-14T00:00:00Z", "source_status": {}, "fleet": {}, "nodes": [{"name": "<node>", "platform": "libvirt"}], "incidents": []})
    assert "&lt;node&gt;" in result
    assert "Fleet report" in result


def test_collect_marks_unconfigured_sources() -> None:
    result = MODULE.collect_snapshot({})
    assert result["source_status"]["prometheus"] == "not configured"
    assert result["source_status"]["loki"] == "not configured"


def test_collection_preserves_triage_evidence() -> None:
    collected = {"fleet": {}, "incidents": [], "recommendations": [], "dependencies": [], "activity": []}
    previous = {"incidents": [{"correlation_id": "demo-1", "severity": "high"}], "recommendations": [{"correlation_id": "demo-1"}], "dependencies": [{"source": "a", "target": "b"}], "activity": []}
    result = MODULE.preserve_dynamic_evidence(collected, previous)
    assert result["fleet"]["active_incidents"] == 1
    assert result["recommendations"][0]["correlation_id"] == "demo-1"


def test_source_validation_rejects_plain_http_and_embedded_credentials() -> None:
    for endpoint in (
        "http://prometheus.lab",
        "https://" + "invalid-user" + ":" + "invalid-credential" + "@prometheus.lab",
    ):
        try:
            MODULE.validate_source_config({"prometheus_url": endpoint, "prometheus_ca_file": "/etc/pki/ca.pem"})
        except ValueError as error:
            assert "HTTPS endpoint" in str(error)
        else:
            raise AssertionError("unsafe telemetry endpoint was accepted")


def test_source_validation_accepts_absent_sources() -> None:
    assert MODULE.validate_source_config({}) == {"prometheus": "not configured", "loki": "not configured"}
