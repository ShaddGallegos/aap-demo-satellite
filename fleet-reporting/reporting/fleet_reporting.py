#!/usr/bin/env python3
"""Collect approved telemetry evidence and publish a self-contained report.

The service uses only Python's standard library for collection and serving.
PDF export is an explicit optional capability supplied by WeasyPrint.
"""

from __future__ import annotations

import argparse
import html
import json
import logging
import ssl
import sys
import threading
from datetime import datetime, timedelta, timezone
from http import HTTPStatus
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.parse import urlencode, urljoin, urlsplit
from urllib.request import Request, urlopen

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "common"))
from evidence_store import read_document, update_document, write_document

LOG = logging.getLogger("fleet_reporting")
SCHEMA_VERSION = "1.0"


def utc_now() -> str:
    return datetime.now(timezone.utc).replace(microsecond=0).isoformat().replace("+00:00", "Z")


def request_json(base_url: str, path: str, parameters: dict[str, str], timeout: int, ca_file: str | None) -> dict[str, Any]:
    try:
        context = ssl.create_default_context(cafile=ca_file) if ca_file else ssl.create_default_context()
        url = f"{urljoin(base_url.rstrip('/') + '/', path.lstrip('/'))}?{urlencode(parameters)}"
        request = Request(url, headers={"Accept": "application/json", "User-Agent": "fleet-reporting/1.0"})
        with urlopen(request, timeout=timeout, context=context) as response:  # nosec B310: caller-approved endpoint
            payload = json.loads(response.read().decode("utf-8"))
    except (HTTPError, URLError, TimeoutError, OSError, json.JSONDecodeError) as error:
        raise RuntimeError(f"request to {base_url} failed: {error}") from error
    if payload.get("status") != "success":
        raise RuntimeError(f"request to {base_url} returned an unsuccessful response")
    return payload["data"]


def validate_source_config(config: dict[str, Any]) -> dict[str, str]:
    """Validate endpoint trust boundaries without contacting an endpoint."""
    result: dict[str, str] = {}
    for source in ("prometheus", "loki"):
        endpoint = config.get(f"{source}_url", "")
        ca_file = config.get(f"{source}_ca_file", "")
        if not endpoint:
            result[source] = "not configured"
            continue
        if not isinstance(endpoint, str):
            raise ValueError(f"{source}_url must be a string")
        parsed = urlsplit(endpoint)
        if parsed.scheme != "https" or not parsed.hostname or parsed.username or parsed.password or parsed.query or parsed.fragment:
            raise ValueError(f"{source}_url must be an HTTPS endpoint without embedded credentials, query, or fragment")
        if not isinstance(ca_file, str) or not ca_file.startswith("/"):
            raise ValueError(f"{source}_ca_file must be an absolute path when {source}_url is configured")
        result[source] = "configured"
    if config.get("include_activity_summaries") and not (config.get("loki_url") and config.get("loki_activity_query")):
        raise ValueError("activity summaries require configured Loki URL and query")
    return result


def prometheus_query(config: dict[str, Any], query: str) -> list[dict[str, Any]]:
    data = request_json(
        str(config["prometheus_url"]),
        "/api/v1/query",
        {"query": query},
        int(config.get("prometheus_timeout_seconds", 5)),
        config.get("prometheus_ca_file"),
    )
    return data.get("result", []) if isinstance(data, dict) else []


def metric_value(result: dict[str, Any]) -> float | None:
    value = result.get("value", [None, None])
    try:
        return float(value[1])
    except (IndexError, TypeError, ValueError):
        return None


def instance_name(result: dict[str, Any]) -> str:
    labels = result.get("metric", {})
    return str(labels.get("nodename") or labels.get("instance") or "unknown")


def map_results(results: list[dict[str, Any]]) -> dict[str, dict[str, Any]]:
    return {instance_name(result): result for result in results}


def collect_snapshot(config: dict[str, Any]) -> dict[str, Any]:
    """Return a minimized snapshot. Unavailable sources remain explicit."""
    snapshot: dict[str, Any] = {
        "schema_version": SCHEMA_VERSION,
        "generated_at": utc_now(),
        "source_status": {},
        "fleet": {"total_nodes": 0, "healthy_nodes": 0, "active_incidents": 0, "active_remediation_jobs": 0},
        "nodes": [], "incidents": [], "activity": [], "recommendations": [], "dependencies": [],
    }
    selector = str(config.get("node_selector", 'job=~"node.*"'))
    if not config.get("prometheus_url"):
        snapshot["source_status"]["prometheus"] = "not configured"
    else:
        try:
            inventory = prometheus_query(config, f"node_uname_info{{{selector}}}")
            cpu = map_results(prometheus_query(config, f"100 * (1 - avg by (instance) (rate(node_cpu_seconds_total{{{selector},mode=\"idle\"}}[5m])))"))
            memory = map_results(prometheus_query(config, f"100 * (1 - (node_memory_MemAvailable_bytes{{{selector}}} / node_memory_MemTotal_bytes{{{selector}}}))"))
            up = map_results(prometheus_query(config, f"up{{{selector}}}"))
            for result in inventory:
                name, labels = instance_name(result), result.get("metric", {})
                up_value = metric_value(up.get(name, {}))
                snapshot["nodes"].append({
                    "name": name,
                    "platform": labels.get("platform_type", "unknown"),
                    "role": labels.get("node_tier", "registered"),
                    "cpu_percent": metric_value(cpu.get(name, {})),
                    "memory_percent": metric_value(memory.get(name, {})),
                    "pqc_status": labels.get("pqc_status", "unknown"),
                    "status": "healthy" if up_value == 1 else "unknown" if up_value is None else "critical",
                })
            snapshot["fleet"]["total_nodes"] = len(snapshot["nodes"])
            snapshot["fleet"]["healthy_nodes"] = sum(node["status"] == "healthy" for node in snapshot["nodes"])
            snapshot["source_status"]["prometheus"] = "connected"
        except RuntimeError as error:
            LOG.warning("Prometheus evidence is unavailable: %s", error)
            snapshot["source_status"]["prometheus"] = "unavailable"

    if config.get("pqc_readiness_query") and config.get("prometheus_url"):
        try:
            pqc = prometheus_query(config, str(config["pqc_readiness_query"]))
            if pqc:
                snapshot["fleet"]["pqc_readiness_percent"] = metric_value(pqc[0])
                snapshot["fleet"]["pqc_summary"] = "Current score is calculated from the approved readiness metric."
        except RuntimeError as error:
            LOG.warning("PQC evidence is unavailable: %s", error)

    collect_loki_activity(config, snapshot)
    snapshot["fleet"]["incident_summary"] = severity_summary(snapshot["incidents"])
    return snapshot


def collect_loki_activity(config: dict[str, Any], snapshot: dict[str, Any]) -> None:
    if not config.get("loki_url") or not config.get("loki_activity_query"):
        snapshot["source_status"]["loki"] = "not configured"
        return
    if not config.get("include_activity_summaries", False):
        snapshot["source_status"]["loki"] = "configured; activity summaries disabled"
        return
    lookback = max(1, int(config.get("loki_lookback_minutes", 15)))
    end = datetime.now(timezone.utc)
    try:
        data = request_json(
            str(config["loki_url"]), "/loki/api/v1/query_range",
            {"query": str(config["loki_activity_query"]), "start": str(int((end - timedelta(minutes=lookback)).timestamp() * 1_000_000_000)), "end": str(int(end.timestamp() * 1_000_000_000)), "limit": "50"},
            int(config.get("loki_timeout_seconds", 5)), config.get("loki_ca_file"),
        )
        for stream in data.get("result", []):
            labels = stream.get("stream", {})
            for entry in stream.get("values", []):
                timestamp, line = entry[0], entry[1]
                # Do not preserve raw audit text. The summary confirms collection only.
                snapshot["activity"].append({"severity": "low", "summary": "Approved security activity event observed", "node": labels.get("host") or labels.get("instance") or "unknown", "observed_at": datetime.fromtimestamp(int(timestamp) / 1_000_000_000, timezone.utc).isoformat().replace("+00:00", "Z")})
        snapshot["source_status"]["loki"] = "connected"
    except RuntimeError as error:
        LOG.warning("Loki activity evidence is unavailable: %s", error)
        snapshot["source_status"]["loki"] = "unavailable"


def preserve_dynamic_evidence(snapshot: dict[str, Any], previous: dict[str, Any]) -> dict[str, Any]:
    """Keep advisory evidence when a metrics collection refreshes the snapshot."""
    for key in ("incidents", "recommendations", "dependencies"):
        if previous.get(key):
            snapshot[key] = previous[key]
    if previous.get("activity") and not snapshot.get("activity"):
        snapshot["activity"] = previous["activity"]
    if snapshot.get("incidents"):
        snapshot["fleet"]["active_incidents"] = len(snapshot["incidents"])
        snapshot["fleet"]["incident_summary"] = severity_summary(snapshot["incidents"])
    return snapshot


def severity_summary(incidents: list[dict[str, Any]]) -> str:
    if not incidents:
        return "No incident evidence"
    counts: dict[str, int] = {}
    for incident in incidents:
        value = str(incident.get("severity", "unknown")).lower()
        counts[value] = counts.get(value, 0) + 1
    return ", ".join(f"{count} {level}" for level, count in sorted(counts.items()))


def report_html(snapshot: dict[str, Any]) -> str:
    fleet = snapshot.get("fleet", {})
    def safe(value: Any) -> str: return html.escape(str(value if value is not None else "Unknown"))
    node_rows = "".join(f"<tr><td>{safe(node.get('name'))}</td><td>{safe(node.get('platform'))}</td><td>{safe(node.get('cpu_percent'))}</td><td>{safe(node.get('memory_percent'))}</td><td>{safe(node.get('pqc_status'))}</td><td>{safe(node.get('status'))}</td></tr>" for node in snapshot.get("nodes", [])) or "<tr><td colspan=\"6\">No node evidence is available.</td></tr>"
    incident_rows = "".join(f"<tr><td>{safe(item.get('severity'))}</td><td>{safe(item.get('title'))}</td><td>{safe(', '.join(item.get('affected_nodes', [])))}</td><td>{safe(item.get('status'))}</td></tr>" for item in snapshot.get("incidents", [])) or "<tr><td colspan=\"4\">No incident evidence is available.</td></tr>"
    return f"""<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><title>Fleet report</title><style>
    body {{ font-family: Arial, sans-serif; color:#151515; margin:2rem; }} h1,h2 {{ margin-bottom:.4rem; }} .notice {{ border-left:4px solid #2b9af3; background:#eef6ff; padding:1rem; }} .metrics {{ display:flex; gap:1rem; flex-wrap:wrap; }} .metric {{ border:1px solid #aaa; padding:1rem; min-width:10rem; }} table {{ border-collapse:collapse; width:100%; margin:1rem 0; }} th,td {{ border:1px solid #aaa; padding:.5rem; text-align:left; }} th {{ background:#eee; }} @page {{ size:A4; margin:1.5cm; }}
    </style></head><body><h1>Fleet report</h1><p>Evidence generated {safe(snapshot.get('generated_at'))}. This report is evidence, not an automation approval.</p>
    <p class=\"notice\">Sources: {safe('; '.join(f'{key}: {value}' for key, value in snapshot.get('source_status', {}).items()))}</p>
    <section class=\"metrics\"><div class=\"metric\"><strong>Registered nodes</strong><br>{safe(fleet.get('total_nodes'))}</div><div class=\"metric\"><strong>Healthy nodes</strong><br>{safe(fleet.get('healthy_nodes'))}</div><div class=\"metric\"><strong>PQC readiness</strong><br>{safe(fleet.get('pqc_readiness_percent'))}%</div><div class=\"metric\"><strong>Active incidents</strong><br>{safe(fleet.get('active_incidents'))}</div></section>
    <h2>Issue and security ledger</h2><table><thead><tr><th>Severity</th><th>Finding</th><th>Affected systems</th><th>Status</th></tr></thead><tbody>{incident_rows}</tbody></table>
    <h2>Node posture</h2><table><thead><tr><th>Node</th><th>Platform</th><th>CPU</th><th>Memory</th><th>PQC</th><th>Status</th></tr></thead><tbody>{node_rows}</tbody></table></body></html>"""


def write_report(snapshot: dict[str, Any], output: Path, report_format: str) -> None:
    document = report_html(snapshot)
    if report_format == "html":
        output.parent.mkdir(parents=True, exist_ok=True)
        output.write_text(document, encoding="utf-8")
        return
    try:
        from weasyprint import HTML  # type: ignore[import-not-found]
    except ImportError as error:
        raise RuntimeError("PDF export requires the owner-approved dependencies in reporting/requirements.txt") from error
    output.parent.mkdir(parents=True, exist_ok=True)
    HTML(string=document).write_pdf(str(output))


class ReportingHandler(SimpleHTTPRequestHandler):
    snapshot_path: Path
    reports_dir: Path
    def do_GET(self) -> None:  # noqa: N802
        if self.path.split("?", 1)[0] == "/healthz":
            self.respond_json(HTTPStatus.OK, {"status": "ready", "snapshot": "available" if self.snapshot_path.exists() else "not-published"})
            return
        if self.path.split("?", 1)[0] == "/api/v1/snapshot":
            if not self.snapshot_path.exists():
                self.send_error(HTTPStatus.NOT_FOUND, "No evidence snapshot has been published")
                return
            payload = self.snapshot_path.read_bytes()
            self.send_response(HTTPStatus.OK); self.send_header("Content-Type", "application/json; charset=utf-8"); self.send_header("Cache-Control", "no-store"); self.send_header("Content-Length", str(len(payload))); self.end_headers(); self.wfile.write(payload)
            return
        if self.path.split("?", 1)[0] == "/reports/latest.html" and self.snapshot_path.exists():
            payload = report_html(read_document(self.snapshot_path)).encode("utf-8")
            self.send_response(HTTPStatus.OK); self.send_header("Content-Type", "text/html; charset=utf-8"); self.send_header("Content-Length", str(len(payload))); self.end_headers(); self.wfile.write(payload)
            return
        if self.path.split("?", 1)[0] == "/reports/latest.pdf":
            try:
                if not self.snapshot_path.exists(): raise RuntimeError("No evidence snapshot has been published")
                destination = self.reports_dir / "fleet-report.pdf"; write_report(read_document(self.snapshot_path), destination, "pdf")
                payload = destination.read_bytes()
                self.send_response(HTTPStatus.OK); self.send_header("Content-Type", "application/pdf"); self.send_header("Content-Disposition", "attachment; filename=fleet-report.pdf"); self.send_header("Content-Length", str(len(payload))); self.end_headers(); self.wfile.write(payload)
            except RuntimeError as error:
                self.send_error(HTTPStatus.SERVICE_UNAVAILABLE, str(error))
            return
        super().do_GET()

    def respond_json(self, status: HTTPStatus, document: dict[str, Any]) -> None:
        payload = json.dumps(document).encode("utf-8")
        self.send_response(status); self.send_header("Content-Type", "application/json; charset=utf-8"); self.send_header("Cache-Control", "no-store"); self.send_header("Content-Length", str(len(payload))); self.end_headers(); self.wfile.write(payload)

    def log_message(self, format: str, *args: Any) -> None:
        LOG.info("%s - %s", self.address_string(), format % args)


def serve(site_root: Path, snapshot: Path, reports_dir: Path, listen: str, port: int) -> None:
    handler = lambda *args, **kwargs: ReportingHandler(*args, directory=str(site_root), **kwargs)
    ReportingHandler.snapshot_path, ReportingHandler.reports_dir = snapshot, reports_dir
    server = ThreadingHTTPServer((listen, port), handler)
    LOG.info("Serving fleet reporting at http://%s:%s", listen, port)
    try: server.serve_forever()
    except KeyboardInterrupt: pass
    finally: server.server_close()


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    collect = commands.add_parser("collect", help="collect an approved telemetry snapshot")
    collect.add_argument("--config", type=Path, required=True); collect.add_argument("--output", type=Path, required=True); collect.add_argument("--preserve-events-from", type=Path)
    validate = commands.add_parser("validate-config", help="validate telemetry source trust settings without connecting")
    validate.add_argument("--config", type=Path, required=True)
    export = commands.add_parser("export", help="write a standalone report from a snapshot")
    export.add_argument("--snapshot", type=Path, required=True); export.add_argument("--output", type=Path, required=True); export.add_argument("--format", choices=("html", "pdf"), required=True)
    server = commands.add_parser("serve", help="serve the portal and its local report API")
    server.add_argument("--site-root", type=Path, required=True); server.add_argument("--snapshot", type=Path, required=True); server.add_argument("--reports-dir", type=Path, required=True); server.add_argument("--listen", default="127.0.0.1"); server.add_argument("--port", type=int, default=8181)
    args = parser.parse_args(); logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
    if args.command == "collect":
        config = read_document(args.config)
        validate_source_config(config)
        snapshot = collect_snapshot(config)
        if args.preserve_events_from and args.preserve_events_from.exists():
            if args.preserve_events_from.resolve() == args.output.resolve():
                update_document(args.output, lambda previous: preserve_dynamic_evidence(snapshot, previous))
            else:
                write_document(args.output, preserve_dynamic_evidence(snapshot, read_document(args.preserve_events_from)))
        else:
            update_document(args.output, lambda _previous: snapshot)
    elif args.command == "validate-config":
        print(json.dumps(validate_source_config(read_document(args.config)), sort_keys=True))
    elif args.command == "export": write_report(read_document(args.snapshot), args.output, args.format)
    else: serve(args.site_root, args.snapshot, args.reports_dir, args.listen, args.port)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
