import importlib.util
from pathlib import Path


SPEC = importlib.util.spec_from_file_location("fleet_triage", Path(__file__).with_name("fleet_triage.py"))
MODULE = importlib.util.module_from_spec(SPEC)
assert SPEC.loader is not None
SPEC.loader.exec_module(MODULE)


def test_triage_adds_approval_gated_evidence() -> None:
    event = MODULE.validate_event({"event_type": "fleet.pqc_drift", "correlation_id": "demo-1", "node": "app-01", "observed_at": "2026-12-14T00:00:00Z", "affected_nodes": ["app-01"]})
    document = MODULE.apply_event({}, event, "Review compatibility.", "deterministic advisory")
    assert document["fleet"]["active_incidents"] == 1
    assert document["recommendations"][0]["approval_required"] is True


def test_triage_rejects_unknown_event_type() -> None:
    try:
        MODULE.validate_event({"event_type": "arbitrary.command", "correlation_id": "x", "node": "node", "observed_at": "now"})
    except ValueError as error:
        assert "allow-list" in str(error)
    else:
        raise AssertionError("unknown event type was accepted")


def test_triage_bounds_retained_events_and_recommendations() -> None:
    first = MODULE.validate_event({"event_type": "fleet.pqc_drift", "correlation_id": "first", "node": "app-01", "observed_at": "2026-12-14T00:00:00Z"})
    second = MODULE.validate_event({"event_type": "fleet.cve_advisory", "correlation_id": "second", "node": "app-01", "observed_at": "2026-12-14T00:01:00Z"})
    document = MODULE.apply_event({}, first, "Review compatibility.", "deterministic advisory", max_events=1)
    document = MODULE.apply_event(document, second, "Review errata.", "deterministic advisory", max_events=1)
    assert [item["correlation_id"] for item in document["incidents"]] == ["second"]
    assert [item["correlation_id"] for item in document["recommendations"]] == ["second"]
