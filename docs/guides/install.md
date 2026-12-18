---
type: Guide
title: Install
description: Install the aap-demo command with pipx, and update it later.
tags: [install, pipx]
status: draft
stale_after: 2027-01-28
resource: https://github.com/RedHatOfficial/aap-demo
---

# Install

You need Python 3.9 or newer.

## New install

[pipx](https://pipx.pypa.io/) keeps aap-demo in its own corner, away from your other Python tools.

```bash
pipx install aap-demo
aap-demo version
```

It prints the version you installed. The [PyPI page](https://pypi.org/project/aap-demo/) lists the newest one.

These install the same release:

```bash
pip install aap-demo
uv tool install aap-demo
```

Until 2.0.0 is out, every published version is a release candidate, and these commands install the
newest one. Once 2.0.0 is out, they install the newest finished release and skip later release candidates.
To try a release candidate after that, name it, as in `pipx install 'aap-demo==2.1.0rc1'`.

## Update

```bash
aap-demo update
aap-demo version
```

That upgrades the pipx install. It does not rebuild your cluster.

## Exit statuses and deferred work

After an install command, `0` means the command completed; it does not mean
every optional component was installed. Read the final workflow summary and
Dashboard Notifications for **deferred** work. A nonzero status means a strict
boundary stopped the command; retain the terminal output and inspect the local
journal before retrying. The [exit-status reference](../glossary.md#exit-status-and-workflow-outcomes)
lists the aap-demo workflow signals and the Red Hat command families used by
the installer. It deliberately does not treat a numeric code from one product
as the meaning of the same code in another product.

For an AAP CR that requests `nfs-local-rwx`, `aap-demo deploy` now reconciles
the missing local NFS server and provisioner before it starts OLM or AAP work.
If that storage cannot become ready, deployment stops with the local evidence;
it does not silently switch the requested RWX storage to another class.

## If an older aap-demo is already on this computer

The older installer puts a bash script on your `PATH` at `~/.local/bin/aap-demo`. pipx wants that same spot.
Move the old command out of the way first:

```bash
mv ~/.local/bin/aap-demo ~/.local/bin/aap-demo-v1
pipx install aap-demo
```

Keep `aap-demo-v1` if you still need a feature the new command does not have.
See [The older command](older-command.md).

If both are installed and the bash one still runs, the new command will offer to rename it.
Set `AAP_DEMO_KEEP_BASH=1` if you want that prompt skipped.

The checkout launcher directly delegates the supported scenario workflow to the
Python implementation, so a checkout installation can use `aap-demo scenario
configure` and `aap-demo scenario bindings` without a separate `aap-demo v2`
prefix. Other commands still follow the implementation named in their help.

## Remove the command

```bash
pipx uninstall aap-demo
```

Your cluster files stay on disk until you delete them with `aap-demo destroy` first, or remove the folders yourself.

<!-- markdownlint-disable MD013 -->

## Edit history

- `2026-12-08T17:39:26Z` — Requested by: user — Change: add Red Hat and project exit codes to the glossary and install readmes — Synopsis: Added installer-facing guidance for successful, deferred, and fatal outcomes with a link to the authoritative exit-status reference.
- `2026-12-09T17:09:28Z` — Requested by: user — Change: review the project for problems, issues, or blockers and fix them — Synopsis: Preserved the complete audit trail while exempting its verbatim records from line-length linting.
- `2026-12-16T02:40:46Z` — Requested by: user — Change: make the scenario commands work from the installed aap-demo launcher — Synopsis: Documented direct delegation from the retained checkout launcher to the supported Python scenario workflow.
