# Fleet Reporting add-on

`aap-demo enable fleet-reporting` validates the versioned Fleet Reporting
asset pack. It does not create or connect anything: no reporting node,
telemetry source, Grafana data source, EDA activation, model endpoint,
credential, firewall rule, SELinux label, or host change.

```bash
aap-demo enable fleet-reporting
```

Use the [Fleet reporting reference architecture](../../docs/fleet-reporting-architecture.md)
to select an approved reporting-node inventory, retention policy, network
boundary, certificate path, and rollback plan before running its Ansible
deployment playbook. The [asset-pack README](../../fleet-reporting/README.md)
contains the exact local validation commands.

Disabling removes only the add-on selection from local aap-demo settings; all
checked-in assets and any separately managed reporting-node state remain intact.
