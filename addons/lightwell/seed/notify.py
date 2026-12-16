"""Print a CI context that the presenter can launch manually in AO."""

import json
import os
from pathlib import Path

change = Path("CHANGE_REQUEST").read_text().strip()
origin = os.environ["GITEA_SERVER_URL"]
payload = {
    "app_name": "inventory-service",
    "artifact_version": Path("version.txt").read_text().strip()
    + "-b"
    + os.environ["GITEA_RUN_NUMBER"],
    "git_sha": os.environ["GITEA_SHA"],
    "ci_build_url": origin
    + "/"
    + os.environ["GITEA_REPOSITORY"]
    + "/actions/runs/"
    + os.environ["GITEA_RUN_NUMBER"],
    "demo_reference": "DEMO-CHG-" + os.environ["GITEA_RUN_NUMBER"],
    "change_request": "",
    "ci_build_number": os.environ["GITEA_RUN_NUMBER"],
}
cve = Path("PATCHED_CVE").read_text().strip()
if cve:
    payload["affected_cve"] = cve
print("CI checks passed. AO is intentionally manual; use Run in the AO workflow.")
print(json.dumps(payload, indent=2, sort_keys=True))
