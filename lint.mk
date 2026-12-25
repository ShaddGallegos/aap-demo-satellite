# Makefile for aap-demo linting and quality checks

VALIDATION_TOOLS_DIR ?= $(if $(XDG_DATA_HOME),$(XDG_DATA_HOME),$(HOME)/.local/share)/aap-demo/validation-tools
VALIDATION_TOOLS_BIN ?= $(VALIDATION_TOOLS_DIR)/bin
PROJECT_VENV ?= $(CURDIR)/.venv
PROJECT_PYTHON ?= $(PROJECT_VENV)/bin/python
export PATH := $(VALIDATION_TOOLS_BIN):$(PATH)

.PHONY: lint-help install-hooks validation-tools project-dependencies lint lint-shell lint-shell-format lint-yaml lint-markdown lint-ansible verify-prerequisites verify-ansible format test test-python test-dashboard scenario-contracts validate-manifests check-secrets clean-lint pre-commit verify ci update-hooks

validation-tools: ## Install pinned user-local shfmt and kubeconform when absent
	@AAP_DEMO_VALIDATION_TOOLS_DIR="$(VALIDATION_TOOLS_DIR)" bash ./scripts/install-validation-tools.sh

project-dependencies: ## Create and reconcile the declared Python development dependencies
	@AAP_DEMO_VENV_DIR="$(PROJECT_VENV)" bash ./scripts/ensure-project-dependencies.sh --dev

lint-help: ## Show linting help
	@echo ""
	@echo "Linting and Quality Targets:"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | grep -E '(lint|format|test|check|clean|pre-commit|ci|hooks)' | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-25s\033[0m %s\n", $$1, $$2}'
	@echo ""

install-hooks: ## Install pre-commit hooks
	@echo "Installing pre-commit hooks..."
	@command -v pre-commit >/dev/null 2>&1 || { echo "Installing pre-commit..."; pip install pre-commit; }
	@pre-commit install --hook-type pre-commit --hook-type commit-msg
	@echo "✓ Pre-commit hooks installed"

lint: lint-shell lint-shell-format lint-yaml lint-markdown lint-ansible ## Run all linters

lint-shell: ## Lint shell scripts with shellcheck
	@echo "Running shellcheck..."
	@set -e; git ls-files '*.sh' ':!.github/**' ':!docs/**' ':!*.zsh' | while IFS= read -r file; do shellcheck --severity=warning "$$file"; done
	@echo "✓ ShellCheck passed"

lint-shell-format: validation-tools ## Check shell formatting with shfmt
	@echo "Running shfmt..."
	@command -v shfmt >/dev/null 2>&1 || { \
		echo "ERROR: shfmt is required for shell formatting checks." >&2; \
		echo "Install it with ./scripts/setup-linting.sh, or see docs/LINTING-SETUP.md." >&2; \
		exit 127; \
	}
	@git ls-files '*.sh' -z | xargs -0 -r -n 50 shfmt -d -i 2 -ci -bn
	@echo "✓ shfmt passed"

lint-yaml: ## Lint YAML files with yamllint
	@echo "Running yamllint..."
	@set -e; git ls-files '*.yml' '*.yaml' | while IFS= read -r file; do yamllint -c .yamllint "$$file"; done
	@echo "✓ yamllint passed"

lint-markdown: ## Lint Markdown files with markdownlint
	@echo "Running markdownlint..."
	@git ls-files '*.md' ':!.claude/**' ':!.github/**' -z | xargs -0 -r -n 50 markdownlint --config .markdownlint.json
	@echo "✓ markdownlint passed"

lint-ansible: ## Lint Ansible content with ansible-lint
	@echo "Running ansible-lint..."
	@ansible-lint --force-color --offline
	@echo "✓ ansible-lint passed"

verify-ansible: lint-ansible ## Run dependency-bound Ansible lint after installing required collections

format: ## Auto-format shell scripts and markdown
	@echo "Formatting shell scripts with shfmt..."
	@command -v shfmt >/dev/null 2>&1 || { \
		echo "ERROR: shfmt is required for shell formatting." >&2; \
		echo "Install it with ./scripts/setup-linting.sh, or see docs/LINTING-SETUP.md." >&2; \
		exit 127; \
	}
	@shfmt -w -i 2 -ci -bn .
	@echo "Formatting markdown files..."
	@markdownlint --fix .
	@echo "✓ Formatting complete"

test: project-dependencies ## Run syntax checks and non-live unit tests
	@echo "Running shell syntax checks..."
	@set -e; git ls-files '*.sh' | while IFS= read -r file; do bash -n "$$file"; done
	@echo "✓ Syntax checks passed"
	@echo "Running non-live unit tests..."
	@AAP_DEMO_PYTHON="$(PROJECT_PYTHON)" ./test/run-unit-tests.sh
	@echo "✓ Unit tests passed"

test-python: project-dependencies ## Run Python unit tests for the packaged CLI
	@echo "Running Python unit tests..."
	@$(PROJECT_PYTHON) -m pytest tests/unit fleet-reporting/reporting fleet-reporting/triage -q
	@$(PROJECT_PYTHON) test/test-fleet-reporting.py
	@echo "✓ Python unit tests passed"

test-dashboard: ## Run browser-free dashboard route tests
	@echo "Running dashboard route tests..."
	@node test/test-dashboard-routes.js
	@echo "✓ Dashboard route tests passed"

scenario-contracts: project-dependencies ## Verify all public addon contracts with non-live planning
	@echo "Validating public addon scenario contracts..."
	@report="$$(mktemp "$${TMPDIR:-/tmp}/aap-demo-scenarios.XXXXXX.json")"; \
	trap 'rm -f "$$report"' EXIT; \
		$(PROJECT_PYTHON) scripts/scenario-harness.py --strict --json --output "$$report"
	@echo "✓ Addon scenario contracts passed"

validate-manifests: validation-tools ## Validate Kubernetes manifests with kubeconform
	@echo "Validating Kubernetes manifests..."
	@git ls-files 'config/manifests/**.yaml' 'config/manifests/**.yml' 'config/crs/**.yaml' 'config/crs/**.yml' -z \
		| xargs -0 -r kubeconform --ignore-missing-schemas -summary
	@echo "✓ Manifest validation complete"

check-secrets: ## Scan for secrets with detect-secrets 1.5.0 (read-only)
	@echo "Scanning for secrets..."
	@./scripts/check-secrets.sh
	@echo "✓ No secrets detected"

verify-prerequisites: project-dependencies validation-tools ## Check tools required by the complete non-live validation gate
	@missing=0; \
	for tool in shellcheck shfmt yamllint markdownlint node kubeconform detect-secrets; do \
		if ! command -v "$$tool" >/dev/null 2>&1; then \
			echo "ERROR: Required validation tool is missing: $$tool" >&2; \
			missing=1; \
		fi; \
	done; \
	if ! $(PROJECT_PYTHON) -m pytest --version >/dev/null 2>&1; then \
		echo "ERROR: Required Python validation module is missing from $(PROJECT_VENV): pytest" >&2; \
		missing=1; \
	fi; \
	if [ "$$missing" -ne 0 ]; then \
		echo "Install prerequisites with ./scripts/setup-linting.sh, then activate .venv-lint if applicable." >&2; \
		exit 127; \
	fi; \
	echo "✓ Complete validation prerequisites are available"

clean-lint: ## Clean linting caches and temporary files
	@echo "Cleaning linting caches..."
	@find . -type f -name "*.log" -delete
	@find . -type f -name "*~" -delete
	@find . -type d -name "__pycache__" -exec rm -rf {} + 2>/dev/null || true
	@echo "✓ Cleanup complete"

pre-commit: ## Run pre-commit on all files
	@echo "Running pre-commit on all files..."
	@pre-commit run --all-files
	@echo "✓ Pre-commit checks passed"

verify: verify-prerequisites lint-shell lint-shell-format lint-yaml lint-markdown test test-python test-dashboard scenario-contracts validate-manifests check-secrets ## Run the complete non-live validation suite
	@echo "✓ Complete non-live validation passed"

ci: verify ## Backward-compatible alias for the complete local validation suite
	@echo "✓ All CI checks passed"

update-hooks: ## Update pre-commit hooks to latest versions
	@echo "Updating pre-commit hooks..."
	@pre-commit autoupdate
	@echo "✓ Hooks updated"
