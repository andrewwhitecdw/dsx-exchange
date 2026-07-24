# Copyright 2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

CHECK_TARGETS += event-bus-check
UNIT_TEST_TARGETS += event-bus-unit-test
E2E_TEST_TARGETS += event-bus-e2e
E2E_FULL_TARGETS += event-bus-e2e
THIRD_PARTY_LICENSE_CHECK_TARGETS += event-bus-third-party-license-check
THIRD_PARTY_LICENSE_FIX_TARGETS += event-bus-third-party-license-fix

PERFORMANCE_E2E_ENV ?= PERF_TEST_PAIRS=1 PERF_TEST_DURATION=2s PERF_TEST_WARMUP=1s PERF_PUBLISH_DELAY=5ms PERF_MIN_SUCCESS_RATE=99
FUNCTIONAL_E2E_TIMEOUT ?= 3m
CSC_BROKER_URL ?= tcp://172.18.200.1:1883

.PHONY: dummy-bms event-bus-check event-bus-e2e event-bus-third-party-license-check event-bus-third-party-license-fix event-bus-unit-test

event-bus-check:
	$(MISE_EXEC) helm lint auth-callout/deploy
	$(MISE_EXEC) helm template nats-event-bus deploy/nats-event-bus >/dev/null
	$(MISE_EXEC) helm lint deploy/nats-event-bus

event-bus-unit-test:
	$(MISE_EXEC) $(MAKE) -C auth-callout test
	cd auth-callout/tests && $(MISE_EXEC) go test -short ./...
	cd local/mqtt-client && $(MISE_EXEC) go test ./pkg/... ./internal/... ./cmd/...
	cd local/mqttbs && $(MISE_EXEC) go test ./...

event-bus-e2e:
	cd local/mqtt-client && $(MISE_EXEC) go test -count=1 -v ./tests/functional/ -timeout $(FUNCTIONAL_E2E_TIMEOUT)
	cd local/mqtt-client && $(MISE_EXEC) env $(PERFORMANCE_E2E_ENV) go test -count=1 -v ./tests/performance/ -timeout 10m

event-bus-third-party-license-check:
	$(MISE_EXEC) env GO_MODULE_DIRS="auth-callout local/mqtt-client local/mqttbs" THIRD_PARTY_LICENSES_OUTPUT="THIRD_PARTY_LICENSES.csv" bash scripts/third-party-licenses.sh check

event-bus-third-party-license-fix:
	$(MISE_EXEC) env GO_MODULE_DIRS="auth-callout local/mqtt-client local/mqttbs" THIRD_PARTY_LICENSES_OUTPUT="THIRD_PARTY_LICENSES.csv" bash scripts/third-party-licenses.sh fix

dummy-bms: ## Publish looping dummy BMS data to the local CSC MQTT broker
	cd local/mqtt-client && $(MISE_EXEC) go run ./cmd/dummy-bms --broker "$(CSC_BROKER_URL)" --csv examples/dsx_exemplar.csv --schema ../../schemas/asyncapi/bms/bms.yaml
