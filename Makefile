# Copyright 2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

SHELL := /bin/bash
.SHELLFLAGS := -euo pipefail -c

MISE ?= mise
export MISE_LOCKED := 1
MISE_EXEC := $(MISE) exec --

CHECK_TARGETS :=
UNIT_TEST_TARGETS :=
E2E_TEST_TARGETS :=
E2E_FULL_TARGETS :=
THIRD_PARTY_LICENSE_CHECK_TARGETS :=
THIRD_PARTY_LICENSE_FIX_TARGETS :=
include $(wildcard local/*/component.mk)

.PHONY: add-license-headers check check-license-headers clean clean-e2e e2e e2e-full help install-e2e-prereqs license-check license-fix local-up preflight prepare-local-dependencies rebuild skaffold-dev skaffold-render test test-dev third-party-license-check third-party-licenses up

preflight: ## Install the locked repository toolchain
	$(MISE) install --locked

add-license-headers: ## Add SPDX license headers across repository sources
	$(MISE_EXEC) bash scripts/license.sh fix

check-license-headers: ## Verify SPDX license headers across repository sources
	$(MISE_EXEC) bash scripts/license.sh check

license-check: check-license-headers $(THIRD_PARTY_LICENSE_CHECK_TARGETS)

license-fix: add-license-headers $(THIRD_PARTY_LICENSE_FIX_TARGETS)

prepare-local-dependencies:
	$(MISE_EXEC) bash local/infra/scripts/prepare-local-dependencies.sh

check: prepare-local-dependencies license-check $(CHECK_TARGETS) ## Run static validation checks

clean: ## Delete local Kind clusters and generated e2e artifacts
	$(MISE_EXEC) $(MAKE) -C local clean

clean-e2e: clean

local-up: ## Deploy the available components to the local Kind topology
	$(MISE_EXEC) $(MAKE) -C local skaffold-run

up: local-up

rebuild: clean local-up

e2e: local-up $(E2E_TEST_TARGETS) ## Deploy the local stack and run live validation

e2e-full: local-up $(E2E_FULL_TARGETS) ## Run the complete local live-validation suite

install-e2e-prereqs: preflight

test: check $(UNIT_TEST_TARGETS) e2e ## Run the full validation suite

test-dev: $(E2E_TEST_TARGETS) ## Run live validation against an existing local stack

skaffold-dev: ## Run Skaffold dev for the complete local stack
	$(MISE_EXEC) $(MAKE) -C local skaffold-dev

skaffold-render: ## Render the complete local stack without applying it
	$(MISE_EXEC) $(MAKE) -C local skaffold-render

third-party-licenses: $(THIRD_PARTY_LICENSE_FIX_TARGETS) ## Regenerate third-party license inventories

help: ## Show available repository targets
	@grep -hE '^[a-zA-Z0-9_.-]+:.*?## .*$$' Makefile local/*/component.mk 2>/dev/null | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-28s %s\n", $$1, $$2}'
