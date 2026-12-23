#!/bin/bash

#
# Copyright 2026 Signal Messenger, LLC
# SPDX-License-Identifier: AGPL-3.0-only
#

# Runs the CI checks and lists the ones that failed.

set -euo pipefail

# shellcheck source=bin/ci/check-helpers.sh
. "$(dirname "$0")"/check-helpers.sh

cd "$(dirname "$0")"/../..

ALL_CHECKS=(format shell shell-extensions python acknowledgments ffi-header ffi-version swift-package clippy node tests)

usage() {
    echo "usage: $0 [CHECK...]

Runs the given checks, or all of them: ${ALL_CHECKS[*]}

Each runs a script:
    format           bin/ci/check-format.sh           rustfmt and prettier
    shell            bin/ci/lint-shell.sh             ShellCheck
    shell-extensions bin/ci/lint-shell-extensions.sh  checks shell extensions
    python           bin/ci/lint-python.sh            flake8 and mypy
    acknowledgments  bin/ci/check-acknowledgments.sh  acknowledgments/ is up to date
    ffi-header       bin/generate-ffi-header.sh --verify
    ffi-version      bin/check-ffi-version.sh
    swift-package    bin/check-swift-package.sh
    clippy           bin/ci/clippy.sh
    node             bin/ci/lint-node.sh              oxlint and src/node/package.json
    tests            src/rust/scripts/run-tests.sh"
}

run_tests() {
    (cd src/rust && ./scripts/run-tests.sh)
}

run_check() {
    local check=$1
    case "${check}" in
        format)           run_step "${check}" "" bin/ci/check-format.sh ;;
        shell)            run_step "${check}" "" bin/ci/lint-shell.sh ;;
        shell-extensions) run_step "${check}" "" bin/ci/lint-shell-extensions.sh ;;
        python)           run_step "${check}" "" bin/ci/lint-python.sh ;;
        acknowledgments)  run_step "${check}" "" bin/ci/check-acknowledgments.sh ;;
        ffi-header)       run_step "${check}" "" bin/generate-ffi-header.sh --verify ;;
        ffi-version)      run_step "${check}" "" bin/check-ffi-version.sh ;;
        swift-package)    run_step "${check}" "" bin/check-swift-package.sh ;;
        clippy)           run_step "${check}" "" bin/ci/clippy.sh ;;
        node)             run_step "${check}" "" bin/ci/lint-node.sh ;;
        tests)            run_step "${check}" "" run_tests ;;
        *)
            echo "error: unknown check: ${check}" >&2
            usage >&2
            exit 1
            ;;
    esac
}

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
    usage
    exit
fi

CHECKS=("$@")
if [[ ${#CHECKS[@]} -eq 0 ]]; then
    CHECKS=("${ALL_CHECKS[@]}")
fi

for check in "${CHECKS[@]}"; do
    run_check "${check}"
done

finish_steps
