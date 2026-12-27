#!/usr/bin/env python3
"""Provision AAP projects and job templates used by the AO demo workflows."""

from __future__ import annotations

import argparse
import json
import ssl
import time
import urllib.error
import urllib.parse
import urllib.request
from typing import Any


PROJECT_NAME = "AAP Orchestrator Demos"
PROJECT_URL = "https://github.com/ansible-tmm/aap-orchestrator-demos.git"
CONTROL_PROJECT_NAME = "AAP Demo Control Plane"
CONTROL_PROJECT_URL = "https://github.com/RedHatOfficial/aap-demo.git"
CONTROL_TEMPLATE_NAME = "Sync AO Workflows from TMM"
CONTROL_PLAYBOOK = "addons/ao/playbooks/sync-ao-demos.yml"
CONTROL_FORKS = 10
EXIT_LICENSE_REQUIRED = 2

# Every entry is a deliberately named AAP template required by an imported AO
# workflow (plus supporting playbooks that make a demo runnable). Generic
# upstream names are scoped to their demo in import-demos.py so no template is
# overwritten by another demo in the Default organization.
TEMPLATES = [
    ("Renew Certificate", "cert-lifecycle/playbooks/renew_certificate.yml"),
    ("Renew Java Keystore Certificate", "cert-lifecycle/playbooks/renew_keystore_certificate.yml"),
    ("Validate Cert Renewal", "cert-lifecycle/playbooks/validate_certificate.yml"),
    ("Notify Mattermost", "cert-lifecycle/playbooks/notify_mattermost.yml"),
    ("Disk Utilization Check", "disk-utilization/playbooks/check_disk.yml"),
    ("Linux - Remediate - Disk Cleanup", "disk-utilization/playbooks/remediate_disk_cleanup.yml"),
    ("Linux - Remediate - Continue", "disk-utilization/playbooks/remediate_disk_continue.yml"),
    ("Linux - Remediate - Disk Expand", "disk-utilization/playbooks/remediate_disk_expand.yml"),
    ("Disk Utilization - Fallback", "disk-utilization/playbooks/remediate_disk_fallback.yml"),
    ("Disk Utilization | Notify Chatroom", "disk-utilization/playbooks/notify_chatroom.yml"),
    ("Linux - Remediate - Disk Escalate", "disk-utilization/playbooks/remediate_disk_escalate.yml"),
    ("CVE - Refresh Lightspeed Token", "cve-remediation/aap/playbooks/refresh_lightspeed_token.yml"),
    ("CVE - Check CVEs Against Lightspeed", "cve-remediation/aap/playbooks/cve_check_against_lightspeed.yml"),
    ("CVE - Fetch and Commit", "cve-remediation/aap/playbooks/cve_fetch_and_commit.yml"),
    ("CVE - Sync and Deploy Remediation", "cve-remediation/aap/playbooks/cve_sync_and_deploy.yml"),
    ("CVE - Notify Mattermost Investigation", "cve-remediation/aap/playbooks/notify_mattermost_cve.yml"),
    ("SNOW - Auto Remediation", "ai-incident-triage/aap/playbooks/snow_auto_remediation.yml"),
    ("Incidents | Update Ticket", "ticket-enrichment/playbooks/update_snow_ticket.yml"),
    ("Incidents | Capacity - Disk Cleanup", "ticket-enrichment/playbooks/remediate_disk_cleanup.yml"),
    ("Incidents | High CPU - Process Cleanup", "ticket-enrichment/playbooks/remediate_process_cleanup.yml"),
    ("Incidents | Gather System Facts", "novel-incident-remediation/aap/playbooks/gather_incident_facts.yml"),
    ("Novel Incidents | Capacity - Disk Cleanup", "novel-incident-remediation/aap/playbooks/remediate_disk_cleanup.yml"),
    ("Incidents | Service Recovery", "novel-incident-remediation/aap/playbooks/linux_service_recovery.yml"),
    ("Incidents | Impact Report", "novel-incident-remediation/aap/playbooks/incident_impact_report.yml"),
    ("Incidents | Log and Report", "novel-incident-remediation/aap/playbooks/incident_log_and_report.yml"),
    ("Novel Incidents | Update Ticket", "novel-incident-remediation/aap/playbooks/notify_snow.yml"),
    ("Cert - Check Expiry", "cert-expiry-switch/playbooks/check_cert_expiry.yml"),
    ("Cert - Emergency Renew", "cert-expiry-switch/playbooks/emergency_renew.yml"),
    ("Cert Expiry | Notify Chatroom", "cert-expiry-switch/playbooks/notify_chatroom.yml"),
    ("Cert - Open Change Request", "cert-expiry-switch/playbooks/open_change_request.yml"),
    ("Cert - Renew", "cert-expiry-switch/playbooks/renew_cert.yml"),
    ("Cert - Skip Healthy", "cert-expiry-switch/playbooks/skip_healthy.yml"),
    ("Cert Expiry | Validate TLS", "cert-expiry-switch/playbooks/validate_tls.yml"),
    ("Cert - Assess Risk", "risk-based-routing/playbooks/assess_risk.yml"),
    ("Cert - Auto Renew", "risk-based-routing/playbooks/auto_renew.yml"),
    ("Cert - Notify and Renew", "risk-based-routing/playbooks/notify_renew.yml"),
    ("Risk Based Routing | Notify Chatroom", "risk-based-routing/playbooks/notify_chatroom.yml"),
    ("Risk Based Routing | Validate TLS", "risk-based-routing/playbooks/validate_tls.yml"),
    ("Cert - Compliance Report", "proactive-assessment/playbooks/compliance_report.yml"),
    ("Cert - Log OK", "proactive-assessment/playbooks/log_ok.yml"),
    ("Proactive Assessment | Notify Chatroom", "proactive-assessment/playbooks/notify_chatroom.yml"),
    ("Cert - Renew Proactive", "proactive-assessment/playbooks/renew_proactive.yml"),
    ("Cert - Scan Certificates", "proactive-assessment/playbooks/scan_certificates.yml"),
    ("Patch Management - Check Patches", "patch-management/playbooks/check_patches.yml"),
    ("Patch Management - Notify Chatroom", "patch-management/playbooks/notify_chatroom.yml"),
    ("Patch Management - Patch Now", "patch-management/playbooks/remediate_patch_now.yml"),
    ("Patch Management - Report Compliant", "patch-management/playbooks/remediate_report_compliant.yml"),
    ("Patch Management - Schedule Change", "patch-management/playbooks/remediate_schedule_change.yml"),
    ("Patch Management - Weekly Batch", "patch-management/playbooks/remediate_weekly_batch.yml"),
    ("Service Health - Check Service", "service-health/playbooks/check_service.yml"),
    ("Service Health - Install Service", "service-health/playbooks/remediate_install_service.yml"),
    ("Service Health - Log OK", "service-health/playbooks/remediate_log_ok.yml"),
    ("Service Health - Notify Chatroom", "service-health/playbooks/notify_chatroom.yml"),
    ("Service Health - Restart Service", "service-health/playbooks/remediate_restart_service.yml"),
    ("Service Health - Start Service", "service-health/playbooks/remediate_start_service.yml"),
    ("User Lifecycle - Process Request", "user-lifecycle/playbooks/process_request.yml"),
    ("User Lifecycle - Provision Contractor", "user-lifecycle/playbooks/provision_contractor.yml"),
    ("User Lifecycle - Provision New Hire", "user-lifecycle/playbooks/provision_new_hire.yml"),
    ("User Lifecycle - Terminate User", "user-lifecycle/playbooks/terminate_user.yml"),
    ("User Lifecycle - Update Role", "user-lifecycle/playbooks/update_role.yml"),
    ("User Lifecycle | Notify Chatroom", "user-lifecycle/playbooks/notify_chatroom.yml"),
    ("Backup Management - Check Backup", "backup-management/playbooks/check_backup.yml"),
    ("Backup Management - Escalate Backup", "backup-management/playbooks/escalate_backup.yml"),
    ("Backup Management - Log Skipped", "backup-management/playbooks/log_skipped.yml"),
    ("Backup Management - Notify Chatroom", "backup-management/playbooks/notify_chatroom.yml"),
    ("Backup Management - Retry Backup", "backup-management/playbooks/retry_backup.yml"),
    ("Backup Management - Verify Backup", "backup-management/playbooks/verify_backup.yml"),
    ("Subscription - Check Status", "subscription-management/playbooks/check_subscription.yml"),
    ("Subscription - Log Compliant", "subscription-management/playbooks/log_compliant.yml"),
    ("Subscription - Notify Chatroom", "subscription-management/playbooks/notify_chatroom.yml"),
    ("Subscription - Notify Expiring", "subscription-management/playbooks/notify_expiring.yml"),
    ("Subscription - Register", "subscription-management/playbooks/register_system.yml"),
    ("Subscription - Renew", "subscription-management/playbooks/renew_subscription.yml"),
    ("Kernel - Apply Update", "kernel-compliance/playbooks/apply_kernel_update.yml"),
    ("Kernel - Check Compliance", "kernel-compliance/playbooks/check_kernel.yml"),
    ("Kernel - Flag EOL Migration", "kernel-compliance/playbooks/flag_eol_migration.yml"),
    ("Kernel - Log Compliant", "kernel-compliance/playbooks/log_compliant.yml"),
    ("Kernel - Notify Chatroom", "kernel-compliance/playbooks/notify_chatroom.yml"),
    ("Kernel - Schedule Reboot", "kernel-compliance/playbooks/schedule_reboot.yml"),
    ("Multi-Service - Correlate Alerts", "multi-service-correlation/playbooks/correlate_alerts.yml"),
    ("Multi-Service | Notify Operators", "multi-service-correlation/playbooks/notify_operators.yml"),
    ("Multi-Service - Targeted Remediation", "multi-service-correlation/playbooks/targeted_remediation.yml"),
    ("Multi-Service - Validate Recovery", "multi-service-correlation/playbooks/validate_recovery.yml"),
    ("xSOS - Gather Host Facts", "event-driven-xsos-rca/playbooks/gather_host_facts.yml"),
    ("xSOS - Notify Chatroom", "event-driven-xsos-rca/playbooks/notify_chatroom.yml"),
    ("xSOS - Post AO Webhook", "event-driven-xsos-rca/playbooks/post_ao_webhook.yml"),
    ("xSOS - Publish Unknown Issue", "event-driven-xsos-rca/playbooks/publish_unknown_issue_event.yml"),
    ("xSOS - Run Analysis", "event-driven-xsos-rca/playbooks/run_xsos_analysis.yml"),
    ("xSOS - Setup SQS Queue", "event-driven-xsos-rca/playbooks/setup_sqs_queue.yml"),
]

# The multi-OS workflow intentionally reuses the Cloud templates owned by the
# Ansible Product Demos addon. Do not duplicate them in this project; surface a
# clear prerequisite if that optional Product Demos domain is absent instead.
EXTERNAL_PRODUCT_DEMOS_TEMPLATES = {
    "Cloud | AWS | Restore EC2 from Snapshot",
    "Cloud | AWS | Patch Post-check RHEL",
    "Cloud | AWS | Patch Post-check Windows",
    "Cloud | AWS | Patch Pre-check RHEL",
    "Cloud | AWS | Patch Pre-check Windows",
    "Cloud | AWS | Patch RHEL",
    "Cloud | AWS | Patch Windows",
    "Cloud | AWS | Patch Compliance Report",
    "Cloud | AWS | Snapshot EC2",
}

LOCAL_TEMPLATE_NAMES = {
    "Notify Mattermost",
    "Disk Utilization | Notify Chatroom",
    "CVE - Refresh Lightspeed Token",
    "CVE - Check CVEs Against Lightspeed",
    "CVE - Fetch and Commit",
    "CVE - Sync and Deploy Remediation",
    "CVE - Notify Mattermost Investigation",
    "Incidents | Update Ticket",
    "Novel Incidents | Update Ticket",
    "Incidents | Log and Report",
    "Cert Expiry | Notify Chatroom",
    "Risk Based Routing | Notify Chatroom",
    "Cert - Compliance Report",
    "Proactive Assessment | Notify Chatroom",
    "Patch Management - Notify Chatroom",
    "Service Health - Notify Chatroom",
    "User Lifecycle - Process Request",
    "User Lifecycle | Notify Chatroom",
    "Backup Management - Notify Chatroom",
    "Subscription - Notify Chatroom",
    "Kernel - Notify Chatroom",
    "Multi-Service | Notify Operators",
    "xSOS - Notify Chatroom",
    "xSOS - Post AO Webhook",
    "xSOS - Publish Unknown Issue",
    "xSOS - Setup SQS Queue",
}

FLEET_TARGET_TEMPLATES = {
    name for name, _playbook in TEMPLATES if name not in LOCAL_TEMPLATE_NAMES
}


def control_job_extra_vars(args: argparse.Namespace) -> dict[str, str]:
    """Build the AO sync playbook inputs from provision command arguments."""
    return {
        "ao_api_url": args.ao_api_url,
        "ao_api_host": args.ao_api_host,
        "ao_api_token": args.ao_token,
        "ao_demo_ref": args.ao_demo_ref,
        "ao_aap_credential_id": args.ao_credential_id,
        "ao_aap_integration_id": args.ao_integration_id,
        "ao_agent_credential_id": args.ao_agent_credential_id,
        "ao_agent_integration_id": args.ao_agent_integration_id,
        "ao_agent_model_id": args.ao_agent_model_id,
        "ao_mcp_credential_id": args.ao_mcp_credential_id,
        "ao_mcp_integration_id": args.ao_mcp_integration_id,
    }


def report_missing_license(route: str) -> None:
    """Tell the user how to register AAP before retrying the sync job."""
    print("WARNING: AAP does not have a registered subscription.")
    print(f"  Please log into AAP at https://{route} and register a subscription.")

def ensure_template_machine_credential(api: "AAP", template_id: int, credential: dict[str, Any]) -> None:
    """Associate exactly the requested Machine credential with a job template."""
    endpoint = f"/job_templates/{template_id}/credentials/"
    current = api.request(endpoint).get("results", [])
    credential_id = credential["id"]
    already_associated = False
    for item in current:
        if item["id"] == credential_id:
            already_associated = True
            continue
        credential_type = item.get("summary_fields", {}).get("credential_type", {})
        if credential_type.get("kind") == "ssh":
            api.request(endpoint, "POST", {"id": item["id"], "disassociate": True})
    if not already_associated:
        api.request(endpoint, "POST", {"id": credential_id})


class AAP:
    def __init__(self, route: str, token: str) -> None:
        self.base = f"https://{route}/api/controller/v2"
        self.token = token
        self.context = ssl._create_unverified_context()

    def request(self, path: str, method: str = "GET", payload: Any = None) -> Any:
        data = None if payload is None else json.dumps(payload).encode()
        request = urllib.request.Request(
            f"{self.base}{path}",
            data=data,
            method=method,
            headers={"Content-Type": "application/json", "Authorization": f"Bearer {self.token}"},
        )
        try:
            with urllib.request.urlopen(request, context=self.context, timeout=60) as response:
                raw = response.read()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as exc:
            detail = exc.read().decode(errors="replace")
            raise RuntimeError(f"{method} {path} returned HTTP {exc.code}: {detail}") from exc

    def find(self, endpoint: str, name: str) -> dict[str, Any] | None:
        result = self.request(f"/{endpoint}/?name={urllib.parse.quote(name)}")
        return next(iter(result.get("results", [])), None)

    def project_playbooks(self, project_id: int) -> set[str]:
        """Return only Controller-published playbook paths for a project."""
        playbooks = self.request(f"/projects/{project_id}/playbooks/")
        if isinstance(playbooks, dict):
            playbooks = playbooks.get("results") or playbooks.get("playbooks") or []
        return {
            item["name"] if isinstance(item, dict) else item
            for item in playbooks
            if isinstance(item, str) or isinstance(item, dict) and isinstance(item.get("name"), str)
        }

    def wait_for_project_sync(self, project_id: int, timeout: int = 180) -> None:
        """Wait until git SCM has playbooks; create job templates fails before that."""
        # Reusing an already-synced project is common on re-enable and avoids
        # starting another potentially slow SCM update just to discover that
        # the required playbooks are already available.
        project = self.request(f"/projects/{project_id}/")
        last_status = str(project.get("status") or "unknown")
        if last_status == "successful":
            if self.project_playbooks(project_id):
                return

        try:
            self.request(f"/projects/{project_id}/update/", "POST")
        except RuntimeError as exc:
            if "HTTP 400" not in str(exc):
                raise
        deadline = time.time() + timeout
        while time.time() < deadline:
            project = self.request(f"/projects/{project_id}/")
            last_status = str(project.get("status") or "unknown")
            if last_status == "successful":
                if self.project_playbooks(project_id):
                    return
            if last_status in {"failed", "error", "canceled"}:
                raise RuntimeError(f"AAP project {project_id} sync ended with status {last_status}")
            time.sleep(5)
        raise RuntimeError(
            f"AAP project {project_id} did not publish playbooks within {timeout}s (status={last_status})"
        )


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--route", required=True)
    token_group = parser.add_mutually_exclusive_group(required=True)
    token_group.add_argument("--token")
    token_group.add_argument("--token-fd", type=int)
    parser.add_argument("--ao-api-url")
    parser.add_argument("--ao-api-host", default="")
    ao_token_group = parser.add_mutually_exclusive_group()
    ao_token_group.add_argument("--ao-token")
    ao_token_group.add_argument("--ao-token-fd", type=int)
    parser.add_argument("--ao-credential-id", default="")
    parser.add_argument("--ao-integration-id", default="")
    parser.add_argument("--ao-agent-credential-id", default="")
    parser.add_argument("--ao-agent-integration-id", default="")
    parser.add_argument("--ao-agent-model-id", default="")
    parser.add_argument("--ao-mcp-credential-id", default="")
    parser.add_argument("--ao-mcp-integration-id", default="")
    parser.add_argument("--control-repository", default=CONTROL_PROJECT_URL)
    parser.add_argument("--control-branch", default="main")
    parser.add_argument("--demo-repository", default=PROJECT_URL)
    parser.add_argument("--demo-ref", default="main")
    parser.add_argument("--ao-demo-ref", default="abcc1a1482a")
    args = parser.parse_args()
    if args.token_fd is not None:
        with open(args.token_fd, encoding="utf-8", closefd=False) as token_stream:
            args.token = token_stream.read()
    if args.ao_token_fd is not None:
        with open(args.ao_token_fd, encoding="utf-8", closefd=False) as token_stream:
            args.ao_token = token_stream.read()
    api = AAP(args.route, args.token)

    organizations = api.request("/organizations/?name=Default").get("results", [])
    if not organizations:
        raise RuntimeError("AAP Default organization was not found")
    organization = organizations[0]

    project = api.find("projects", PROJECT_NAME)
    # A prior successful local-mirror recovery is authoritative on rerun.  Do
    # not replace it with the public default merely because the caller did not
    # repeat its repository/ref overrides.  This preserves the reviewed local
    # source while a public Galaxy outage is being recovered from, and still
    # lets an explicit caller-provided repository or ref take precedence.
    if project and args.demo_repository == PROJECT_URL:
        current_repository = str(project.get("scm_url") or "")
        if current_repository.startswith("https://") and current_repository != PROJECT_URL:
            args.demo_repository = current_repository
            current_ref = str(project.get("scm_branch") or "")
            if current_ref:
                args.demo_ref = current_ref
            print("  ✓ Reusing the existing reviewed AAP demo project source")
    project_payload = {
        "name": PROJECT_NAME,
        "description": "Playbooks used by the aap-orchestrator-demos AO workflows",
        "organization": organization["id"],
        "scm_type": "git",
        "scm_url": args.demo_repository,
        "scm_branch": args.demo_ref,
        "scm_update_on_launch": True,
        "scm_delete_on_update": False,
    }
    if project:
        project_id = project["id"]
        api.request(f"/projects/{project_id}/", "PATCH", project_payload)
        print(f"  ✓ AAP project updated: {PROJECT_NAME}")
    else:
        project_id = api.request("/projects/", "POST", project_payload)["id"]
        print(f"  ✓ AAP project created: {PROJECT_NAME}")

    print("  ✓ AAP project configured for SCM update on launch")
    api.wait_for_project_sync(project_id)
    print("  ✓ AAP project playbooks synced")

    existing = {item["name"]: item for item in api.request("/job_templates/?page_size=200").get("results", [])}
    missing_product_demo_templates = sorted(EXTERNAL_PRODUCT_DEMOS_TEMPLATES - set(existing))
    if missing_product_demo_templates:
        print(
            "  ⚠ Multi-OS Cloud Patching awaits Ansible Product Demos Cloud templates; "
            "run: aap-demo enable product-demo-cloud"
        )
    inventories = api.request(f"/inventories/?organization={organization['id']}&page_size=1").get("results", [])
    default_inventory_id = inventories[0]["id"] if inventories else None
    fleet_inventory = api.find("inventories", "Fleet")
    fleet_credential = api.find("credentials", "Fleet SSH Key")
    available_playbooks = api.project_playbooks(project_id)
    supported_templates = [(name, playbook) for name, playbook in TEMPLATES if playbook in available_playbooks]
    unavailable_templates = len(TEMPLATES) - len(supported_templates)
    if unavailable_templates:
        print(f"  ✓ Skipped {unavailable_templates} templates not present in the pinned demo source")
    for name, playbook in supported_templates:
        inventory_id = (
            fleet_inventory["id"]
            if name in FLEET_TARGET_TEMPLATES and fleet_inventory
            else default_inventory_id
        )
        payload = {
            "name": name,
            "description": f"AAP Orchestrator demo playbook: {playbook}",
            "job_type": "run",
            "organization": organization["id"],
            "project": project_id,
            "playbook": playbook,
            "ask_variables_on_launch": True,
        }
        if inventory_id:
            payload["inventory"] = inventory_id
        current = existing.get(name)
        if current:
            template_id = current["id"]
            api.request(f"/job_templates/{current['id']}/", "PATCH", payload)
            print(f"  ✓ AAP template updated: {name}")
        else:
            template_id = api.request("/job_templates/", "POST", payload)["id"]
            print(f"  ✓ AAP template created: {name}")
        if name in FLEET_TARGET_TEMPLATES and fleet_credential:
            ensure_template_machine_credential(api, template_id, fleet_credential)
    print(f"✓ AAP demo project synchronized ({len(supported_templates)} supported job templates)")

    if args.ao_api_url and args.ao_token:
        control_project = api.find("projects", CONTROL_PROJECT_NAME)
        control_payload = {
            "name": CONTROL_PROJECT_NAME,
            "description": "AAP playbooks that synchronize AO control-plane resources",
            "organization": organization["id"],
            "scm_type": "git",
            "scm_url": args.control_repository,
            "scm_branch": args.control_branch,
            "scm_update_on_launch": True,
            "scm_delete_on_update": False,
        }
        if control_project:
            control_project_id = control_project["id"]
            api.request(f"/projects/{control_project_id}/", "PATCH", control_payload)
            print(f"  ✓ AAP control project updated: {CONTROL_PROJECT_NAME}")
        else:
            control_project_id = api.request("/projects/", "POST", control_payload)["id"]
            print(f"  ✓ AAP control project created: {CONTROL_PROJECT_NAME}")
        try:
            api.wait_for_project_sync(control_project_id)
        except RuntimeError:
            # The direct AO importer below remains the authoritative
            # idempotent workflow path.  Its source has already been made
            # available, so an optional control-plane project whose external
            # collection dependency is temporarily unavailable must not undo
            # the verified template or direct-workflow synchronization.
            print("  ⚠ AAP control project sync deferred; direct AO workflow import will continue")
            return 0
        print("  ✓ AAP control project playbooks synced")

        control_template = api.find("job_templates", CONTROL_TEMPLATE_NAME)
        control_template_payload = {
            "name": CONTROL_TEMPLATE_NAME,
            "description": "Synchronize AO workflows from the pinned TMM GitHub repository",
            "job_type": "run",
            "organization": organization["id"],
            "project": control_project_id,
            "playbook": CONTROL_PLAYBOOK,
            "forks": CONTROL_FORKS,
            "ask_variables_on_launch": True,
        }
        if default_inventory_id:
            control_template_payload["inventory"] = default_inventory_id
        else:
            control_template_payload["ask_inventory_on_launch"] = True
        if control_template:
            control_template_id = control_template["id"]
            api.request(f"/job_templates/{control_template_id}/", "PATCH", control_template_payload)
            print(f"  ✓ AAP control job template updated: {CONTROL_TEMPLATE_NAME}")
        else:
            control_template_id = api.request("/job_templates/", "POST", control_template_payload)["id"]
            print(f"  ✓ AAP control job template created: {CONTROL_TEMPLATE_NAME}")

        try:
            launch = api.request(
                f"/job_templates/{control_template_id}/launch/",
                "POST",
                {
                    "extra_vars": {
                        **control_job_extra_vars(args),
                    }
                },
            )
        except RuntimeError as exc:
            if "HTTP 403" in str(exc) and "License is missing" in str(exc):
                report_missing_license(args.route)
                return EXIT_LICENSE_REQUIRED
            raise
        job_id = launch.get("job")
        if not job_id:
            raise RuntimeError(f"AAP did not return a job id for {CONTROL_TEMPLATE_NAME}")
        print(f"  ✓ AAP launched {CONTROL_TEMPLATE_NAME} (job {job_id})")
        for _ in range(60):
            job = api.request(f"/jobs/{job_id}/")
            if job.get("status") in {"successful", "failed", "error", "canceled"}:
                if job["status"] != "successful":
                    raise RuntimeError(f"AAP job {job_id} ended with status {job['status']}")
                break
            time.sleep(5)
        else:
            raise RuntimeError(f"AAP job {job_id} did not finish within five minutes")
        print("✓ AO workflows synchronized by AAP")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (OSError, ValueError, RuntimeError) as exc:
        print(f"WARNING: AAP demo provisioning skipped: {exc}")
        raise SystemExit(1)
