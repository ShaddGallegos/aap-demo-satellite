# Linting and Code Quality

This document describes the linting and code quality tools configured for aap-demo.

## Overview

The repository uses multiple linters to ensure code quality and consistency:

- **ShellCheck**: Shell script linting and best practices
- **yamllint**: YAML formatting and syntax validation
- **markdownlint**: Markdown formatting and style
- **ansible-lint**: Ansible playbook and role best practices
- **detect-secrets**: Secret detection and prevention
- **commitlint**: Conventional commit message enforcement
- **shfmt**: Shell script formatting

## Quick Start

### Install Pre-commit

```bash
# Install pre-commit
pip install pre-commit

# Install git hooks
pre-commit install --hook-type pre-commit --hook-type commit-msg

# Run on all files
pre-commit run --all-files
```

### Using Make

The Make targets lint tracked repository files. This prevents installed
virtual environments, dependency trees, and generated files in a developer
checkout from being mistaken for project sources.

```bash
# Run all linters
make lint

# Run specific linters
make lint-shell
make lint-yaml
make lint-markdown
make lint-ansible

# Auto-format code
make format

# Run all CI checks locally
make ci

# Update pre-commit hooks
make update-hooks
```

The GitHub Actions lint jobs use the same repository configuration files and
tracked-file scopes as the local Make targets. ShellCheck, shfmt, yamllint,
markdownlint, ansible-lint, and Kubernetes manifest validation are blocking
checks; a validation error fails the workflow. Kubernetes schema downloads
are required for manifest validation, so run that check with network access.

`make verify`, `make lint-shell-format`, and `make validate-manifests`
automatically install their pinned `shfmt` and `kubeconform` binaries when they
are absent. They are downloaded over HTTPS, SHA-256 verified, and kept under
`$XDG_DATA_HOME/aap-demo/validation-tools/bin` (or
`~/.local/share/aap-demo/validation-tools/bin`); this never uses `sudo` or
changes a system package manager. Set `AAP_DEMO_VALIDATION_TOOLS_DIR` to use an
approved alternate user-writable location. The `shfmt` pre-commit hook uses
the same location and bootstraps the pinned binaries when a direct Git commit
runs before any Make target.

## Linters in Detail

### ShellCheck

Analyzes shell scripts for common mistakes and best practices.

**Configuration**: `.shellcheckrc`

**Key rules**:

- Use `set -e` for error handling
- Quote variables: `"${VARIABLE}"`
- Use `[[` instead of `[` for conditionals
- Avoid useless `cat` and `echo`

**Run manually**:

```bash
shellcheck script.sh
git ls-files '*.sh' | while read -r file; do shellcheck "$file"; done
```

**Disable specific warnings**:

```bash
# shellcheck disable=SC2181
if [ $? -ne 0 ]; then
  echo "Command failed"
fi
```

### yamllint

Validates YAML files for syntax and formatting.

**Configuration**: `.yamllint`

**Key rules**:

- 2-space indentation
- 120 character line length
- Proper comment spacing
- Consistent key ordering

**Run manually**:

```bash
yamllint config/manifests/
```

**Inline disable**:

```yaml
# yamllint disable-line rule:line-length
very_long_line: "This line is intentionally long and won't trigger line-length warning"
```

### markdownlint

Ensures consistent Markdown formatting.

**Configuration**: `.markdownlint.json`

**Key rules**:

- ATX-style headings (`#` not underlines)
- 120 character line length (soft)
- Consistent list styles
- Proper code block formatting

**Run manually**:

```bash
markdownlint .
# Pre-commit runs markdownlint in check-only mode. Apply fixes explicitly when needed:
markdownlint --fix .
```

**Inline disable**:

```markdown
<!-- markdownlint-disable MD013 -->
This is a very long line that won't be flagged
<!-- markdownlint-enable MD013 -->
```

### ansible-lint

Validates Ansible playbooks and roles.

**Configuration**: `.ansible-lint`

**Key rules**:

- Use fully qualified collection names
- Task names should be descriptive
- Avoid command module when alternatives exist
- Use `changed_when` for command tasks

**Run manually**:

```bash
ansible-lint
ansible-lint playbook.yml
```

The offline lint target requires the public Kubernetes collection to be
installed before running it:

```bash
ansible-galaxy collection install kubernetes.core:2.4.0
make lint-ansible
```

**Skip specific rules**:

```yaml
- name: Example task
  command: /bin/custom-command
  tags:
    - skip_ansible_lint
```

### detect-secrets

Scans for accidentally committed secrets locally, without sending candidates
to external services for verification.

**Configuration**: `.secrets.baseline`

**Run manually**:

```bash
# Read-only scan. Requires detect-secrets 1.5.0 and does not rewrite the baseline.
make check-secrets

# Review existing findings without external credential verification.
detect-secrets audit .secrets.baseline

# Prepare findings for review without rewriting the baseline.
detect-secrets scan --no-verify --exclude-files '\.secrets\.baseline'
```

For an actual credential, move its value into the encrypted
`~/.ansible/conf/env.yml` and use the existing
[credential Vault helpers](../includes/credential-vault.sh) to retrieve it
when needed. Preserve existing Vault entries; do not print decrypted values,
put credentials in command arguments, or commit them. Previously published
credentials also need rotation: moving them does not remove Git history.
Do not store documentation placeholders or synthetic test values in the Vault.

The November 2026 review classified 28 additional findings as false positives:
Vault key paths, Kubernetes resource names, redaction modes, an API URL,
Ansible expressions, example placeholders, synthetic fixtures, a private-key
header check, and test descriptions mistaken for tokens. These are recorded
individually as `is_secret: false` in the baseline. Exceptions remain scoped
to the file, detector type, and value hash; changed values and additional
copies still require review. Do not regenerate the baseline simply to pass.

The November 28, 2026 reconciliation separately classified 41 later findings:
addon contracts that describe encrypted secret storage without containing a
value, public artifact/image integrity digests, and intentionally synthetic
redaction fixtures. They too are exact file/type/hash exceptions marked
`is_secret: false`; the scanner still fails if any value changes or appears in
another file.

**Inline allowlist**:

```bash
# pragma: allowlist secret
API_TOKEN="example-key-12345"
```

### commitlint

Enforces conventional commit message format.

**Configuration**: `.commitlintrc.json`

**Format**:

```
type(scope): subject

body

footer
```

**Types**:

- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation
- `style`: Formatting
- `refactor`: Code restructuring
- `perf`: Performance
- `test`: Tests
- `build`: Build system
- `ci`: CI/CD
- `chore`: Maintenance

**Examples**:

```
feat(storage): add LVMS support

Add topolvm-provisioner storage class for RWO volumes.

Closes #123
```

```
fix: resolve DNS issues after restart

CoreDNS config was not persisted.
```

### shfmt

Formats shell scripts consistently.

**Settings** (via `.editorconfig`):

- 2-space indentation
- Space after redirect
- Binary operators at line start
- Switch case indentation

**Run manually**:

```bash
# Check formatting
shfmt -d .

# Fix formatting
shfmt -w -i 2 -ci -bn .
```

### Kubernetes manifest validation

Kubeconform validates the tracked manifests and custom resources under
`config/manifests/` and `config/crs/`. It skips the five Ansible Automation
Platform custom resources, the `SecurityContextConstraints`, and the
`Kustomization`, because those resource schemas are not available to the
validator.

## GitHub Actions

The lint, shell/unit-test, Python-unit-test, version, commitlint, and PR
metadata workflows run on pull requests. Run `make verify` locally for the
same complete non-live validation gate. Run
`make verify-ansible` in an environment with the required vendor collections.
Publishing, host-trust, badge, CodeQL, and dependency-bound Ansible lint remain
explicitly started from the repository's **Actions** tab.

### 1. Lint Workflow (`.github/workflows/lint.yaml`)

Runs all linters:

- ShellCheck
- yamllint
- markdownlint
- ansible-lint
- detect-secrets
- shfmt
- kubeconform (Kubernetes manifest validation)

### 2. Commit Lint Workflow (`.github/workflows/commitlint.yaml`)

Validates:

- All commit messages in PR
- PR title format

### 3. Test Workflow (`.github/workflows/test.yaml`)

Runs:

- Shell syntax checks
- Dry-run tests
- Executable permission checks
- Link validation

## Configuration Files

| File | Purpose |
|------|---------|
| `.pre-commit-config.yaml` | Pre-commit hook configuration |
| `.shellcheckrc` | ShellCheck settings |
| `.yamllint` | yamllint configuration |
| `.markdownlint.json` | markdownlint rules |
| `.ansible-lint` | ansible-lint configuration |
| `.commitlintrc.json` | Conventional commit rules |
| `.editorconfig` | Editor settings (indentation, line endings) |
| `.secrets.baseline` | detect-secrets baseline |
| `.markdown-link-check.json` | Link checker configuration |

## Common Issues and Fixes

### ShellCheck SC2086: Quote variables

**Issue**:

```bash
rm -rf $DIR/*.tmp
```

**Fix**:

```bash
rm -rf "${DIR}"/*.tmp
```

### yamllint: Line too long

**Issue**:

```yaml
description: This is a very long description that exceeds the 120 character limit
```

**Fix**:

```yaml
description: >
  This is a very long description that exceeds
  the 120 character limit
```

### markdownlint MD013: Line too long

**Issue**:

```markdown
This is a very long line of text that exceeds the recommended line length limit.
```

**Fix**:

```markdown
This is a very long line of text that exceeds the recommended
line length limit.
```

Or disable for specific lines:

```markdown
<!-- markdownlint-disable MD013 -->
This is a very long line that won't be flagged.
<!-- markdownlint-enable MD013 -->
```

### ansible-lint: Use FQCN

**Issue**:

```yaml
- name: Install package
  yum:
    name: httpd
```

**Fix**:

```yaml
- name: Install package
  ansible.builtin.yum:
    name: httpd
```

### Commit message rejected

**Issue**:

```
Add new feature
```

**Fix**:

```
feat: add idle_aap command for resource scaling
```

## Bypassing Hooks (Emergency Use Only)

If you need to bypass hooks in an emergency:

```bash
# Skip pre-commit hooks
git commit --no-verify -m "emergency fix"

# Skip commit message validation
SKIP=commitizen git commit -m "emergency fix"
```

**Warning**: Only use in genuine emergencies. All commits will still be validated by CI.

## Updating Linters

```bash
# Update pre-commit hooks to latest versions
pre-commit autoupdate

# Or using make
make update-hooks
```

## IDE Integration

### VS Code

Install extensions:

- [ShellCheck](https://marketplace.visualstudio.com/items?itemName=timonwong.shellcheck)
- [YAML](https://marketplace.visualstudio.com/items?itemName=redhat.vscode-yaml)
- [markdownlint](https://marketplace.visualstudio.com/items?itemName=DavidAnson.vscode-markdownlint)
- [Conventional Commits](https://marketplace.visualstudio.com/items?itemName=vivaxy.vscode-conventional-commits)

Settings (`.vscode/settings.json`):

```json
{
  "shellcheck.enable": true,
  "yaml.validate": true,
  "yaml.format.enable": true,
  "markdown.preview.breaks": true,
  "files.trimTrailingWhitespace": true,
  "files.insertFinalNewline": true,
  "editor.formatOnSave": true
}
```

### Vim/Neovim

Install plugins:

- [ALE](https://github.com/dense-analysis/ale) for linting
- [vim-shellcheck](https://github.com/itspriddle/vim-shellcheck)
- [vim-yaml](https://github.com/stephpy/vim-yaml)

## Troubleshooting

### Pre-commit hooks not running

```bash
# Reinstall hooks
pre-commit uninstall
pre-commit install --hook-type pre-commit --hook-type commit-msg

# Verify installation
ls -la .git/hooks/
```

### Linter not found

```bash
# Install missing linters
pip install pre-commit yamllint ansible-lint 'detect-secrets==1.5.0'
npm install -g markdownlint-cli @commitlint/cli @commitlint/config-conventional
brew install shellcheck shfmt  # macOS
```

### Hook is slow

```bash
# Run specific hooks only
SKIP=ansible-lint git commit -m "feat: quick fix"

# Or disable temporarily
pre-commit uninstall
```

### False positives

If a linter produces false positives:

1. Check if there's a better way to write the code
2. Use inline disable comments (see examples above)
3. Update the configuration file to adjust rules
4. Report the issue to the linter project

## Resources

- [ShellCheck Wiki](https://github.com/koalaman/shellcheck/wiki)
- [yamllint Documentation](https://yamllint.readthedocs.io/)
- [markdownlint Rules](https://github.com/DavidAnson/markdownlint/blob/main/doc/Rules.md)
- [ansible-lint Documentation](https://ansible.readthedocs.io/projects/lint/)
- [Conventional Commits](https://www.conventionalcommits.org/)
- [pre-commit Documentation](https://pre-commit.com/)

## Questions?

See [CONTRIBUTING.md](CONTRIBUTING.md) for general contribution guidelines.
