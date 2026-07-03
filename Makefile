# Developer entrypoints. The gate runs on your workstation so CI is just a backstop.
# `make check` runs exactly what CI runs.
.DEFAULT_GOAL := help
ENV ?= dev

.PHONY: help setup fmt check check-fast check-push validate plan ami

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | \
	  awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

setup: ## Install pre-commit git hooks (one-time)
	pip3 install --upgrade pre-commit
	pre-commit install --install-hooks

fmt: ## Auto-format everything
	terraform fmt -recursive
	terragrunt hclfmt
	packer fmt packer/ || true

check: ## Run the FULL gate (same as CI): all hooks, all files
	pre-commit run --all-files
	pre-commit run --all-files --hook-stage pre-push

check-fast: ## Run only the fast commit-stage hooks on all files
	pre-commit run --all-files

check-push: ## Run only the heavier pre-push hooks on all files
	pre-commit run --all-files --hook-stage pre-push

validate: ## terraform validate every module (no backend, no creds)
	@for m in modules/*/; do echo "== $$m =="; \
	  terraform -chdir="$$m" init -backend=false -input=false >/dev/null && \
	  terraform -chdir="$$m" validate; done

plan: ## Plan an environment against AWS (ENV=dev|staging|prod)
	cd infrastructure/$(ENV) && terragrunt run-all plan --terragrunt-non-interactive

ami: ## Build the golden AMIs (needs AWS creds)
	packer init packer/ && packer build -only='amazon-ebs.*' packer/
