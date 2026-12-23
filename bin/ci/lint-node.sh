#!/bin/bash

#
# Copyright 2026 Signal Messenger, LLC
# SPDX-License-Identifier: AGPL-3.0-only
#

# Lints src/node and checks its package.json.

set -euo pipefail

# shellcheck source=bin/ci/check-helpers.sh
. "$(dirname "$0")"/check-helpers.sh

cd "$(dirname "$0")"/../..

require_jq() {
    require_command jq "install jq"
}

lint_typescript() {
    require_node_modules && (cd src/node && npm run --silent oxlint)
}

check_prebuild_checksum() {
    require_jq || return
    checksum=$(jq -r .config.prebuildChecksum src/node/package.json) || return
    if [[ -n "${checksum}" ]]; then
        echo "error: src/node/package.json has config.prebuildChecksum ${checksum}" >&2
        return 1
    fi
}

check_lock_version() {
    require_jq || return
    package=$(jq -r .version src/node/package.json) || return
    lock=$(jq -r .version src/node/package-lock.json) || return
    if [[ "${package}" != "${lock}" ]]; then
        echo "error: src/node/package.json has version ${package} but src/node/package-lock.json has ${lock}" >&2
        return 1
    fi
}

run_step "oxlint" \
    "fix the lint errors above" \
    lint_typescript
run_step "prebuildChecksum" \
    "set config.prebuildChecksum to \"\" in src/node/package.json" \
    check_prebuild_checksum
run_step "package-lock.json version" \
    "run 'npm install --package-lock-only' in src/node" \
    check_lock_version

finish_steps
