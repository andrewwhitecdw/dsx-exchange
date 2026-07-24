#!/usr/bin/env bash
# Copyright 2026 NVIDIA CORPORATION & AFFILIATES. All rights reserved.
# SPDX-License-Identifier: Apache-2.0

set -Eeuo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
rm -rf \
  "${script_dir}/keys" \
  "${script_dir}/nsc" \
  "${script_dir}/certs" \
  "${script_dir}/secrets"
