# Fleet Reporting supply-chain handoff

Generate a source SBOM from the reviewed checkout before packaging or import:

```bash
python3 fleet-reporting/supply-chain/generate-sbom.py \
  --output fleet-reporting-sbom.cdx.json
```

Sign the resulting SBOM and record the commit ID, Ansible collection versions,
RHEL release, Grafana release, and any approved report-renderer image or wheel
digest in the release record. The optional WeasyPrint dependency remains pinned
in `reporting/requirements.txt`; resolve and hash-lock its complete dependency
set in the organization-approved build system before installation.

Supported validation baseline: RHEL-family reporting node, Python 3.9+ for the
portal/triage service, Python 3.10+ for optional WeasyPrint PDF export, and
the collection versions in `ansible/requirements.yml`. Test upgrades on a
disposable reporting node with the preflight and integration playbooks before
promotion.
