# Copyright 2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

SHELL := /bin/bash
.SHELLFLAGS := -euo pipefail -c

MISE ?= mise
SKAFFOLD ?= skaffold
SKAFFOLD_FLAGS ?= --cleanup=false --digest-source=tag --iterative-status-check=true --label=skaffold.dev/run-id=local-e2e
SKAFFOLD_BUILD_MIRROR_REGISTRY ?= localhost:5001
empty :=
space := $(empty) $(empty)
comma := ,
DETECTED_DSX_COMPONENTS := $(strip $(if $(wildcard ../auth-callout),event-bus) $(if $(wildcard ../dsx-agentgateway-bridge),agent-gateway))
DSX_COMPONENTS ?= $(DETECTED_DSX_COMPONENTS)
DSX_COMPONENTS_CSV := $(subst $(space),$(comma),$(DSX_COMPONENTS))

ifeq ($(MULTI_CLUSTER),1)
ifneq ($(filter agent-gateway,$(DSX_COMPONENTS)),)
$(error MULTI_CLUSTER=1 does not support agent-gateway yet; set DSX_COMPONENTS=event-bus)
endif
endif

.PHONY: clean install-e2e-prereqs prepare-local-dependencies setup-clusters skaffold-dev skaffold-render skaffold-run test test-dev

install-e2e-prereqs:
	cd .. && MISE_LOCKED=1 "$(MISE)" install --locked

prepare-local-dependencies:
	./infra/scripts/prepare-local-dependencies.sh

setup-clusters:
	./infra/scripts/setup-clusters.sh

skaffold-run: install-e2e-prereqs prepare-local-dependencies setup-clusters
	cd .. && DSX_COMPONENTS="$(DSX_COMPONENTS_CSV)" SKAFFOLD_BUILD_MIRROR_REGISTRY="$(SKAFFOLD_BUILD_MIRROR_REGISTRY)" "$(SKAFFOLD)" run -f skaffold.yaml --module local-stack $(SKAFFOLD_FLAGS)

skaffold-dev: install-e2e-prereqs prepare-local-dependencies setup-clusters
	cd .. && DSX_COMPONENTS="$(DSX_COMPONENTS_CSV)" SKAFFOLD_BUILD_MIRROR_REGISTRY="$(SKAFFOLD_BUILD_MIRROR_REGISTRY)" "$(SKAFFOLD)" dev -f skaffold.yaml --module local-stack $(SKAFFOLD_FLAGS)

skaffold-render: install-e2e-prereqs prepare-local-dependencies
	cd .. && DSX_COMPONENTS="$(DSX_COMPONENTS_CSV)" SKAFFOLD_BUILD_MIRROR_REGISTRY="$(SKAFFOLD_BUILD_MIRROR_REGISTRY)" "$(SKAFFOLD)" render -f skaffold.yaml --module local-stack --digest-source=tag >/dev/null

test: skaffold-run
	$(MAKE) -C .. test-dev

test-dev:
	$(MAKE) -C .. test-dev

clean:
	./infra/scripts/cleanup.sh
	for script in */clean.sh; do [[ ! -x "$$script" ]] || "$$script"; done
