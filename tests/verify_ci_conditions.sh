#!/usr/bin/env bash
# Verifies the slack-notify CI job is suppressed when a workflow run is
# cancelled. This is a regression test for the cancelled-run notification fix.

set -euo pipefail

workflow=".github/workflows/ci.yml"

if [[ ! -f "$workflow" ]]; then
    echo "ERROR: $workflow not found" >&2
    exit 1
fi

condition=$(awk '/^  slack-notify:/{p=1; next} p && /^  [a-zA-Z0-9_-]+:/{exit} p && /^    if:/{print; exit}' "$workflow")

if [[ -z "$condition" ]]; then
    echo "ERROR: could not find slack-notify 'if' condition" >&2
    exit 1
fi

if [[ "$condition" != *'!cancelled()'* ]]; then
    echo "ERROR: slack-notify 'if' must include '!cancelled()' to skip cancelled runs" >&2
    echo "Found: $condition" >&2
    exit 1
fi

if [[ "$condition" != *'always()'* ]]; then
    echo "ERROR: slack-notify 'if' should retain 'always()' to notify on failure" >&2
    echo "Found: $condition" >&2
    exit 1
fi

echo "OK: slack-notify is guarded against cancelled runs"
