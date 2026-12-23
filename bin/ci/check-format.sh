#!/bin/bash

#
# Copyright 2026 Signal Messenger, LLC
# SPDX-License-Identifier: AGPL-3.0-only
#

# Checks Rust and TypeScript formatting.

set -euo pipefail

# shellcheck source=bin/ci/check-helpers.sh
. "$(dirname "$0")"/check-helpers.sh

cd "$(dirname "$0")"/../..

check_typescript_format() {
    require_node_modules && (cd src/node && npm run --silent check-format)
}

run_step "Rust format" \
    "run 'cargo +nightly fmt'" \
    cargo +nightly fmt -- --check
run_step "TypeScript format" \
    "run 'npm run format' in src/node" \
    check_typescript_format

finish_steps
