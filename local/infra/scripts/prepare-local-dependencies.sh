#!/usr/bin/env bash
# Copyright 2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

set -Eeuo pipefail

repo_root="$(git rev-parse --show-toplevel)"

for script in "${repo_root}"/local/*/prepare-local-dependencies.sh; do
  [[ ! -x "${script}" ]] || "${script}"
done
