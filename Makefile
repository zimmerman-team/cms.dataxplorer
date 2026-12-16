# CMS-DX: the same commands as every DX repo (`make help`).
# `make setup` once, then `make dev` runs Strapi on this machine, with SQLite by
# default. To run the whole DX stack, in Docker or not, use infra.dx.

IMAGE ?= dx-cms:local

# `make audit` runs the scan that .github/workflows/security.yaml runs: with
# trivy if it's installed, otherwise with Trivy's image, pinned by digest.
TRIVY_IMAGE := ghcr.io/aquasecurity/trivy:0.77.0@sha256:6c905f47039ccead7e05e9c452b9a880e02d5a410d7eb6b70fa71fd9f7f54a36
TRIVY := $(or $(shell command -v trivy),docker run --rm -v "$(CURDIR):/src:ro" -w /src -v trivy-cache:/root/.cache/trivy $(TRIVY_IMAGE))

.DEFAULT_GOAL := help
.PHONY: help setup dev build audit node-version

help: ## List the commands
	@grep -E '^[a-z-]+:.*## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*## "} {printf "  %-10s %s\n", $$1, $$2}'

setup: node-version ## Install dependencies, create .env
	yarn install
	@[ -f .env ] || { cp .env.example .env && echo "Created .env from .env.example"; }

dev: ## Run Strapi on http://localhost:1337 (admin at /admin), reloading on changes
	@[ -f .env ] || { echo "No .env yet: run make setup." >&2; exit 1; }
	yarn develop

build: ## Build the Docker image, as CI does
	docker build -t $(IMAGE) .

audit: ## Check the lock files for known high and critical vulnerabilities, as CI does
	$(TRIVY) fs --scanners vuln --severity HIGH,CRITICAL --ignore-unfixed --ignorefile .trivyignore.yaml --exit-code 1 .

node-version:
	@want="$$(cut -d. -f1 .nvmrc)"; have="$$(node --version 2>/dev/null | sed 's/^v//; s/\..*//')"; \
	[ "$$want" = "$$have" ] || echo "Note: this repo uses Node $$(cat .nvmrc) (.nvmrc) and you have $$(node --version 2>/dev/null || echo none). Run: nvm use"
