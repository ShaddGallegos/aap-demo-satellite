# aap-demo helper scripts

Utility scripts used during development and local deployment. These are not invoked
automatically by `aap-demo` unless noted below.

## Host preparation (Linux + CRC)

### Interactive resources (`aap-demo create`)

On **Linux (Fedora/RHEL)**, the first interactive cluster create prompts for a
temporary swap file before CPU, RAM, and VM disk allocation. macOS and Windows
use the same disk-size choices without the Linux swap prompt.

```text
Resource allocation for CRC VM:
  Host: 16 CPUs, 30GB RAM (8GB swap)

  Create temp swap for deploy? [Y/n]:
  Temp swap size in GB [16]:
  CPUs [8]:
  Memory in GB [16]:
  Disk size:
    1) 50 GB
    2) 100 GB
    3) 150 GB
    4) 200 GB
  Choice [1]:
```

The disk choice is applied before CRC starts and persists in `~/.aap-demo/config`.
Set `CRC_DISK` and optionally `CRC_PV_SIZE` to bypass the prompt in automation.

Default swap file: `/swapfile-aap-demo` via `mkswap` + `swapon`.

#### Filesystem notes

- **btrfs** (Fedora): uses `chattr +C` + `dd` (not `fallocate`)
- **xfs/ext4** (RHEL): uses `fallocate`, falls back to `dd`
- **SELinux** (RHEL): applies `swapfile_t` context when enforcing

Non-interactive create (CI or scripted):

```bash
AAP_ENABLE_TEMP_SWAP=true AAP_SWAP_SIZE_GB=24 QUIET=true aap-demo create
SKIP_TEMP_SWAP=true aap-demo create   # never enable swap
```

| Variable | Default | Description |
|----------|---------|-------------|
| `AAP_SWAP_SIZE_GB` | `16` | Swap file size when enabled |
| `AAP_SWAP_FILE` | `/swapfile-aap-demo` | Path to the swap file |
| `AAP_ENABLE_TEMP_SWAP` | `false` | Enable swap during non-interactive create |
| `SKIP_TEMP_SWAP` | `false` | Skip swap prompt and enable |

### `local-prereq.sh`

One-time workstation setup before the first `aap-demo deploy` on Fedora or other
Linux distributions using CRC (OpenShift Local):

```bash
./scripts/local-prereq.sh
./scripts/local-prereq.sh --deploy  # prepare, then deploy from this checkout
./scripts/local-prereq.sh --full    # install CRC, deploy, and enable the demo suite
```

The script resolves the repository from its own location, so either command can
be launched from any working directory. `--deploy` runs that checkout's
`aap-demo.sh` rather than relying on an `aap-demo` command in `PATH`.

`--full` performs the complete Linux x86_64 workstation bootstrap:

1. Import `~/Downloads/pull-secret.txt` (or the path passed with `--pull-secret`)
2. Install the `aap-demo` command and its dependencies
3. Download and install CRC to `~/.local/bin` when needed
4. Add the current user to the `libvirt` group and run `crc setup`
5. Deploy AAP and enable `mcp-server`, `apme-eap`, `product-demos`, and `ao`

The Red Hat pull secret must still be downloaded manually because console authentication
is required. Optional APME GitHub integration is skipped in full mode and can be configured
later. Override the CRC artifact URL for mirrors with `CRC_DOWNLOAD_URL`.

Temp swap is handled by `aap-demo create` on Linux (see above), not this script.

### `enable-temp-swap.sh`

Manual swap management on Linux when you are not running interactive create:

```bash
./scripts/enable-temp-swap.sh
AAP_SWAP_SIZE_GB=24 ./scripts/enable-temp-swap.sh
./scripts/enable-temp-swap.sh status
./scripts/enable-temp-swap.sh disable
```

`aap-demo destroy` also removes temp swap on Linux (requires sudo for `swapoff`).

### `test-temp-swap-flow.sh`

End-to-end host test (requires sudo): disable → enable → `aap-demo create` with
`AAP_ENABLE_TEMP_SWAP`. Run in an interactive terminal:

```bash
./scripts/test-temp-swap-flow.sh
```

## Deployment checks

### `preflight-checks.sh`

Validates CLI dependencies (`kubectl`, `ansible-playbook`, `jq`, etc.) before
operator deployment. It verifies the reviewed local `kubernetes.core` baseline
and refuses to download or replace a collection from public Galaxy. Called
internally by deploy flows; can also be run directly.

### `inventory-collections.py`

Produces a read-only JSON or text inventory of local Ansible collection
metadata, source, date, and content digest. It makes no network request and
does not read credentials, replace content, or prove an artifact's origin.
Use it with the collection supply-chain guide before approving a mirror or
content refresh.

## Development

### `ensure-project-dependencies.sh`

Creates `.venv` when necessary and reconciles the Python dependencies declared
by this checkout. `--dev` is the default and includes test, lint, and package
build tooling; `--runtime` installs only runtime dependencies. Python-dependent
Make targets call the development mode automatically. Set `AAP_DEMO_VENV_DIR`
to use a different user-writable environment. This helper does not use `sudo`
or install OS packages, vendor clients, or undeclared artifacts.

### `setup-linting.sh`

Installs pre-commit hooks and lint tooling for contributors.

### `install-validation-tools.sh`

Installs the pinned, SHA-256-verified `shfmt` and `kubeconform` binaries under
the user-local validation-tools directory. It never uses `sudo`; `make verify`
and the relevant individual Make targets invoke it automatically when needed.

### `require-tool.sh`

Locates tooling used by direct pre-commit hooks.  It first uses the pinned
user-local validation-tool directory and bootstraps `shfmt` or `kubeconform`
there when missing; Python lint tools continue to use `.venv-lint`.

Pre-commit helper that verifies a tool exists before executing it.

### `check-version-bump.sh`

Legacy helper retained for historical release checks. It is no longer invoked by normal pull
requests, CI, or pre-commit hooks; the version workflow only validates semver format.

## Edit history

- `2026-12-29T00:00:00Z` — Requested by: user — Change: apply Ansible Galaxy
  incident recommendations — Synopsis: Documented fail-closed collection
  verification in the deployment preflight.
- `2026-12-29T00:00:00Z` — Requested by: user — Change: proceed with all
  supply-chain recommendations — Synopsis: Documented the no-network local
  collection inventory script and its evidence boundary.
- `2026-12-18T16:24:10Z` — Requested by: user — Change: always resolve required dependencies —
  Synopsis: Documented the automatic declared-Python-dependency bootstrap and its host-package
  safety boundary.
