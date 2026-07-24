#!/usr/bin/env bash
# Copyright 2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

set -Eeuo pipefail

repo_root="$(git rev-parse --show-toplevel)"
cache_chart="${repo_root}/local/infra/scripts/cache-helm-chart.sh"
cache_file="${repo_root}/local/infra/scripts/cache-http-file.sh"

"${cache_chart}" gateway-crds-helm-v1.8.3.tgz \
  oci://docker.io/envoyproxy/gateway-crds-helm v1.8.3
"${cache_chart}" gateway-helm-v1.8.3.tgz \
  oci://docker.io/envoyproxy/gateway-helm v1.8.3
"${cache_chart}" metrics-server-3.13.0.tgz \
  metrics-server 3.13.0 https://kubernetes-sigs.github.io/metrics-server/
"${cache_chart}" metallb-0.15.2.tgz \
  metallb 0.15.2 https://metallb.github.io/metallb
"${cache_chart}" kube-prometheus-stack-86.1.0.tgz \
  kube-prometheus-stack 86.1.0 https://prometheus-community.github.io/helm-charts
"${cache_chart}" \
  prometheus-operator-crds-30.0.1.tgz \
  prometheus-operator-crds \
  30.0.1 \
  https://prometheus-community.github.io/helm-charts
"${cache_file}" \
  manifests/gateway-api-experimental-v1.5.1.yaml \
  https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.5.1/experimental-install.yaml \
  64ec76609a6ac885e0405dea79ca509c229fa019d342f0857aa8b6bdc8b8ba92
"${cache_file}" manifests/cert-manager-v1.16.2.yaml \
  https://github.com/cert-manager/cert-manager/releases/download/v1.16.2/cert-manager.yaml \
  1d51cdecd442f1f5f89783e9e0169b95d372724da203cc75dd7a5c4e50a10ce6
"${cache_file}" manifests/keycloak/keycloaks.k8s.keycloak.org-v1-26.0.7.yaml \
  https://raw.githubusercontent.com/keycloak/keycloak-k8s-resources/26.0.7/kubernetes/keycloaks.k8s.keycloak.org-v1.yml \
  f8cf7e76df7ae348aa01ed834adf0e84922d56f71aa4260c4a895cd550833a11
"${cache_file}" manifests/keycloak/keycloakrealmimports.k8s.keycloak.org-v1-26.0.7.yaml \
  https://raw.githubusercontent.com/keycloak/keycloak-k8s-resources/26.0.7/kubernetes/keycloakrealmimports.k8s.keycloak.org-v1.yml \
  cc6944ccd61f02446145598ce88c6c0da47655891357bed9945fe7cf37bef7f4
"${cache_file}" manifests/keycloak/operator-26.0.7.yaml \
  https://raw.githubusercontent.com/keycloak/keycloak-k8s-resources/26.0.7/kubernetes/kubernetes.yml \
  d626a9418695007acb517f21a91fb9f5a76da498068a0f6afb69f34e72e1e5d6
