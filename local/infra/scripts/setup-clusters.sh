#!/usr/bin/env bash
# Copyright 2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0


set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
runtime_dir="$(mktemp -d)"
trap 'rm -rf "${runtime_dir}"' EXIT

# Check prerequisites
command -v kind >/dev/null 2>&1 || { echo "ERROR: kind is required but not installed" >&2; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo "ERROR: kubectl is required but not installed" >&2; exit 1; }
command -v docker >/dev/null 2>&1 || { echo "ERROR: docker is required but not installed" >&2; exit 1; }
command -v jq >/dev/null 2>&1 || { echo "ERROR: jq is required but not installed" >&2; exit 1; }
if [[ -n "${KIND_DIND_SERVICE_HOST:-}" ]]; then
  command -v yq >/dev/null 2>&1 || { echo "ERROR: yq is required for Kind in Docker CI" >&2; exit 1; }
fi

# Ensure Kind Docker network uses 172.18.0.0/16 subnet
echo "Configuring Kind Docker network..."
KIND_NETWORK_EXISTS=false
if docker network inspect kind >/dev/null 2>&1; then
  KIND_NETWORK_EXISTS=true
  CURRENT_SUBNET=$(docker network inspect kind | jq -r '.[0].IPAM.Config[] | select(.Subnet | contains(".")) | .Subnet' 2>/dev/null || echo "")

  if [ "$CURRENT_SUBNET" != "172.18.0.0/16" ]; then
    echo "WARNING: Existing Kind network uses ${CURRENT_SUBNET}, but 172.18.0.0/16 is required"
    EXISTING_CLUSTERS=$(kind get clusters 2>/dev/null | wc -l | tr -d ' ')
    if [ "$EXISTING_CLUSTERS" -gt 0 ]; then
      echo "ERROR: Cannot change network subnet while clusters exist. Please delete clusters first:" >&2
      kind get clusters | sed 's/^/  - /' >&2
      exit 1
    fi
    echo "Removing existing Kind network..."
    docker network rm kind
    KIND_NETWORK_EXISTS=false
  else
    echo "Kind network already configured with 172.18.0.0/16"
  fi
fi

if [ "$KIND_NETWORK_EXISTS" = false ]; then
  echo "Creating Kind network with subnet 172.18.0.0/16..."
  docker network create \
    --driver bridge \
    --subnet=172.18.0.0/16 \
    --gateway=172.18.0.1 \
    kind
fi

create_cluster() {
  local cluster_name=$1
  local config_file=$2
  local kubeconfig="${runtime_dir}/${cluster_name}.kubeconfig"

  if [ ! -f "${config_file}" ]; then
    echo "ERROR: Kind config not found: ${config_file}" >&2
    exit 1
  fi

  if kind get clusters | grep -q "^${cluster_name}$"; then
    echo "${cluster_name} already exists, skipping"
  else
    echo "Creating ${cluster_name}..."
    if [[ -z "${KIND_DIND_SERVICE_HOST:-}" ]]; then
      kind create cluster --config "${config_file}" --kubeconfig "${kubeconfig}"
    else
      kind create cluster --kubeconfig "${kubeconfig}" --config=<(yq eval '
        .networking.apiServerAddress = "0.0.0.0" |
        (.nodes[] | select(.role == "control-plane").kubeadmConfigPatches) += [
          "kind: ClusterConfiguration\napiServer:\n  certSANs:\n    - " +
          strenv(KIND_DIND_SERVICE_HOST) + "\n"
        ]
      ' "${config_file}")
    fi
  fi
}

wait_for_jobs() {
  local failed=false

  for pid in "$@"; do
    if ! wait "${pid}"; then
      failed=true
    fi
  done

  [[ "${failed}" == "false" ]]
}

if [[ "${MULTI_CLUSTER:-0}" == "1" ]]; then
  clusters=(csc cpc-1 cpc-2)
else
  clusters=(dsx-exchange)
fi

while IFS= read -r existing_cluster; do
  [[ -z "${existing_cluster}" ]] && continue
  selected=false
  for cluster in "${clusters[@]}"; do
    if [[ "${existing_cluster}" == "${cluster}" ]]; then
      selected=true
      break
    fi
  done
  if [[ "${selected}" == "false" ]]; then
    echo "ERROR: Kind cluster '${existing_cluster}' conflicts with the selected topology" >&2
    echo "Run 'make clean' before switching topology." >&2
    exit 1
  fi
done < <(kind get clusters 2>/dev/null || true)

pids=()
for cluster in "${clusters[@]}"; do
  create_cluster "${cluster}" "${PROJECT_ROOT}/infra/kind/${cluster}.yaml" &
  pids+=("$!")
done
wait_for_jobs "${pids[@]}"

for cluster in "${clusters[@]}"; do
  kind export kubeconfig --name "${cluster}" >/dev/null
  if [[ -n "${KIND_DIND_SERVICE_HOST:-}" ]]; then
    api_port="$(yq -er '.networking.apiServerPort' "${PROJECT_ROOT}/infra/kind/${cluster}.yaml")"
    kubectl config set-cluster "kind-${cluster}" \
      --server="https://${KIND_DIND_SERVICE_HOST}:${api_port}" >/dev/null
  fi
done

pids=()
for cluster in "${clusters[@]}"; do
  kubectl wait --for=condition=Ready nodes --all --timeout=2m --context "kind-${cluster}" &
  pids+=("$!")
done
wait_for_jobs "${pids[@]}"

echo "Clusters created successfully"
KIND_CLUSTERS="${clusters[*]}" "${SCRIPT_DIR}/setup-local-registry.sh"
