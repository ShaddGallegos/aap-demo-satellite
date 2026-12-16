#!/usr/bin/env python3
"""Publish bounded advisory triage evidence for normalized fleet events."""

from __future__ import annotations

import argparse
import json
import logging
import ssl
from datetime import datetime, timezone
from http import HTTPStatus
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "common"))
from evidence_store import update_document


LOG = logging.getLogger("fleet_triage")
EVENT_TYPES = {
    "fleet.suspicious_activity": ("Critical", "Investigate the named demo account and review authentication evidence. Do not lock accounts without a named approval and rollback contact."),
    "fleet.resource_degradation": ("High", "Confirm the capacity signal and dependency impact, then propose a bounded capacity or service recovery plan for approval."),
    "fleet.pqc_drift": ("Medium", "Collect client compatibility and rollback evidence before proposing any cryptographic policy change."),
    "fleet.cve_advisory": ("High", "Validate applicable errata, maintenance scope, and rollback evidence before requesting a scoped patch approval."),
}


def utc_now() -> str:
    return datetime.now(timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def validate_event(event: Any) -> dict[str, str | list[str]]:
    if not isinstance(event, dict):
        raise ValueError("event must be a JSON object")
    event_type = event.get("event_type")
    if event_type not in EVENT_TYPES:
        raise ValueError("event_type is not in the Fleet Reporting demonstration allow-list")
    validated: dict[str, str | list[str]] = {}
    for name in ("event_type", "correlation_id", "node", "observed_at"):
        value = event.get(name)
        if not isinstance(value, str) or not value.strip() or len(value) > 160:
            raise ValueError(f"{name} must be a non-empty string of at most 160 characters")
        validated[name] = value.strip()
    affected_nodes = event.get("affected_nodes", [])
    if not isinstance(affected_nodes, list) or len(affected_nodes) > 20 or not all(isinstance(node, str) and 0 < len(node) <= 160 for node in affected_nodes):
        raise ValueError("affected_nodes must be a list of up to 20 short names")
    validated["affected_nodes"] = affected_nodes
    return validated


def llm_advisory(event: dict[str, str | list[str]], llm_url: str | None, model: str, ca_file: str | None) -> tuple[str, str]:
    """Return a constrained advisory, never an action command or approval."""
    default = EVENT_TYPES[str(event["event_type"])][1]
    if not llm_url:
        return default, "deterministic advisory"
    prompt = {
        "event_type": event["event_type"], "node": event["node"], "affected_nodes": event["affected_nodes"],
        "instruction": "Provide one short, non-executable remediation recommendation. Do not request credentials, commands, policy changes, or approval bypasses.",
    }
    request_body = json.dumps({"model": model, "messages": [{"role": "system", "content": "You are an advisory-only infrastructure triage assistant."}, {"role": "user", "content": json.dumps(prompt)}], "temperature": 0}).encode("utf-8")
    try:
        context = ssl.create_default_context(cafile=ca_file) if ca_file else ssl.create_default_context()
        request = Request(llm_url, data=request_body, headers={"Content-Type": "application/json", "Accept": "application/json"}, method="POST")
        with urlopen(request, timeout=10, context=context) as response:  # nosec B310: explicit operator endpoint
            content = json.loads(response.read().decode("utf-8"))["choices"][0]["message"]["content"]
        if not isinstance(content, str) or not content.strip():
            raise ValueError("empty model response")
        return content.strip()[:1000], "LLM advisory"
    except (HTTPError, URLError, OSError, TimeoutError, ValueError, KeyError, IndexError, json.JSONDecodeError) as error:
        LOG.warning("LLM triage is unavailable: %s", error)
        return default, "deterministic advisory; LLM unavailable"


def apply_event(snapshot: dict[str, Any], event: dict[str, str | list[str]], recommendation: str, triage_mode: str, max_events: int = 200) -> dict[str, Any]:
    if max_events < 1:
        raise ValueError("max_events must be at least one")
    severity, _ = EVENT_TYPES[str(event["event_type"])]
    snapshot.setdefault("schema_version", "1.0")
    snapshot.setdefault("source_status", {})["triage"] = triage_mode
    snapshot.setdefault("fleet", {})["active_incidents"] = 0
    snapshot.setdefault("nodes", [])
    snapshot.setdefault("activity", [])
    snapshot.setdefault("dependencies", [])
    incidents = [item for item in snapshot.setdefault("incidents", []) if item.get("correlation_id") != event["correlation_id"]]
    recommendations = [item for item in snapshot.setdefault("recommendations", []) if item.get("correlation_id") != event["correlation_id"]]
    affected = list(event["affected_nodes"])
    incidents.append({"correlation_id": event["correlation_id"], "severity": severity.lower(), "title": str(event["event_type"]).replace("fleet.", "").replace("_", " ").title(), "detail": "Synthetic or normalized event; review evidence before any change.", "affected_nodes": affected or [event["node"]], "status": "Open — approval required", "updated_at": event["observed_at"], "demo": True})
    recommendations.append({"correlation_id": event["correlation_id"], "severity": severity.lower(), "title": "Advisory triage recommendation", "recommendation": recommendation, "affected_nodes": affected or [event["node"]], "approval_required": True, "triage_mode": triage_mode})
    removed_correlations = {item.get("correlation_id") for item in incidents[:-max_events]}
    incidents = incidents[-max_events:]
    recommendations = [item for item in recommendations if item.get("correlation_id") not in removed_correlations]
    snapshot["incidents"], snapshot["recommendations"] = incidents, recommendations
    snapshot["fleet"]["active_incidents"] = len(incidents)
    snapshot["fleet"]["incident_summary"] = ", ".join(sorted({str(item.get("severity", "unknown")) for item in incidents})) if incidents else "No incident evidence"
    snapshot["generated_at"] = utc_now()
    return snapshot


def reset_demo(snapshot: dict[str, Any]) -> dict[str, Any]:
    for key in ("incidents", "recommendations"):
        snapshot[key] = [item for item in snapshot.get(key, []) if not item.get("demo")]
    snapshot.setdefault("fleet", {})["active_incidents"] = len(snapshot.get("incidents", []))
    snapshot["generated_at"] = utc_now()
    return snapshot


class TriageHandler(BaseHTTPRequestHandler):
    snapshot_path: Path
    llm_url: str | None
    llm_model: str
    llm_ca_file: str | None
    allow_demo_reset: bool
    max_events: int

    def do_GET(self) -> None:  # noqa: N802
        if self.path == "/healthz":
            self.respond_json(HTTPStatus.OK, {"status": "ready", "snapshot": "available" if self.snapshot_path.exists() else "not-published"})
        else:
            self.send_error(HTTPStatus.NOT_FOUND)

    def do_POST(self) -> None:  # noqa: N802
        if self.path == "/v1/triage":
            self.handle_triage()
        elif self.path == "/v1/reset-demo":
            self.handle_reset()
        else:
            self.send_error(HTTPStatus.NOT_FOUND)

    def handle_triage(self) -> None:
        try:
            length = int(self.headers.get("Content-Length", "0"))
            if length <= 0 or length > 65536:
                raise ValueError("request body must be between 1 and 65536 bytes")
            event = validate_event(json.loads(self.rfile.read(length).decode("utf-8")))
            recommendation, mode = llm_advisory(event, self.llm_url, self.llm_model, self.llm_ca_file)
            update_document(self.snapshot_path, lambda snapshot: apply_event(snapshot, event, recommendation, mode, self.max_events))
            self.respond_json(HTTPStatus.ACCEPTED, {"correlation_id": event["correlation_id"], "triage_mode": mode, "approval_required": True})
        except (ValueError, UnicodeDecodeError, json.JSONDecodeError) as error:
            self.respond_json(HTTPStatus.BAD_REQUEST, {"error": str(error)})

    def handle_reset(self) -> None:
        if not self.allow_demo_reset:
            self.respond_json(HTTPStatus.FORBIDDEN, {"error": "demo reset is disabled"})
            return
        update_document(self.snapshot_path, reset_demo)
        self.respond_json(HTTPStatus.OK, {"status": "demo evidence removed"})

    def respond_json(self, status: HTTPStatus, document: dict[str, Any]) -> None:
        payload = json.dumps(document).encode("utf-8")
        self.send_response(status); self.send_header("Content-Type", "application/json; charset=utf-8"); self.send_header("Content-Length", str(len(payload))); self.end_headers(); self.wfile.write(payload)

    def log_message(self, format: str, *args: Any) -> None:
        LOG.info("%s - %s", self.address_string(), format % args)


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--snapshot", type=Path, required=True)
    parser.add_argument("--listen", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=8182)
    parser.add_argument("--llm-url")
    parser.add_argument("--llm-model", default="advisory-model")
    parser.add_argument("--llm-ca-file")
    parser.add_argument("--allow-demo-reset", action="store_true")
    parser.add_argument("--max-events", type=int, default=200)
    args = parser.parse_args(); logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
    if args.max_events < 1:
        parser.error("--max-events must be at least one")
    TriageHandler.snapshot_path, TriageHandler.llm_url, TriageHandler.llm_model = args.snapshot, args.llm_url, args.llm_model
    TriageHandler.llm_ca_file, TriageHandler.allow_demo_reset = args.llm_ca_file, args.allow_demo_reset
    TriageHandler.max_events = args.max_events
    server = ThreadingHTTPServer((args.listen, args.port), TriageHandler)
    LOG.info("Serving advisory triage at http://%s:%s", args.listen, args.port)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
