# Local Grafana VM

## Edit history

- `2026-12-07T22:46:35Z` — Requested by: user — Change: add a retained Grafana node and dashboard
  observability view — Synopsis: Added the Grafana add-on lifecycle and zero-reset data behavior.

`aap-demo enable grafana` creates or starts the owned Fedora 45 Grafana OSS VM
outside CRC. It provides a local HTTPS endpoint and a deliberately
data-source-free landing dashboard. Add only reviewed telemetry sources after
installation.

The administrator password is generated once and kept in the encrypted Vault as
`aap_demo.grafana.admin_password`; it is never placed in this directory, the
dashboard, or command output.

`aap-demo disable grafana` stops the VM and retains its operating-system disk
and Grafana data. `aap-demo maintenance uninstall --apply --zero` clears
Grafana application data, its local certificate trust, and the Vault credentials
while retaining the owned VM and OS disk. Re-enabling Grafana provisions a
clean service on that retained node.
