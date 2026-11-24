# Entry point for the common tasks. `make help` lists them.
# Written for GNU Make 3.81, which is what macOS ships.

.DEFAULT_GOAL := help
SHELL := /bin/bash

# The local VM and the stack's environment name (infra/scripts/deploy.sh <target> <env>).
VM  ?= dilki-dev
ENV ?= local

.PHONY: help doctor check check-docs check-terms check-shell check-compose check-workflows check-secrets \
        mobile-check design-init stack-up stack-urls

help: ## List the commands
	@awk 'BEGIN { FS = ":.*## " } /^[a-zA-Z0-9_-]+:.*## / { printf "  %-16s %s\n", $$1, $$2 }' $(MAKEFILE_LIST)

doctor: ## Show which tools you have and which you still need
	@tools/doctor.sh

check: check-docs check-terms check-shell check-compose check-workflows check-secrets ## Run every repository check

check-docs: ## docs/ holds Markdown and images only, names are unique, links resolve
	@tools/check-docs.sh

check-terms: ## New code says Dilki and diamonds, not Frndu and coins
	@tools/check-terms.sh

check-shell: ## ShellCheck every shell script
	@tools/check-shell.sh

check-compose: ## The Compose stack parses (skipped when docker compose is missing)
	@tools/check-compose.sh

check-workflows: ## The GitHub Actions workflow files are valid
	@tools/check-workflows.sh

check-secrets: ## No secrets in the git history
	@tools/check-secrets.sh

mobile-check: ## The app: pub get, localization, analyze, content gate, tests
	@tools/check-mobile.sh

design-init: ## Fetch the design set, a Git submodule (only the design tools need it)
	git submodule update --init design

stack-up: ## Deploy PostgreSQL and Valkey to the local VM (VM=dilki-dev ENV=local)
	infra/scripts/deploy.sh lima:$(VM) $(ENV)

stack-urls: ## Print the connection strings for the local stack. Shows passwords
	infra/scripts/deploy.sh urls $(ENV)
