#!/bin/bash

#
# Copyright 2026 Signal Messenger, LLC
# SPDX-License-Identifier: AGPL-3.0-only
#

# Checks that acknowledgments/ is up to date.

set -euo pipefail

# shellcheck source=bin/ci/check-helpers.sh
. "$(dirname "$0")"/check-helpers.sh

cd "$(dirname "$0")"/../..

check_acknowledgments() {
    require_git_checkout || return
    ./bin/regenerate_acknowledgments.sh || return
    changes=$(git status --porcelain -- acknowledgments) || return
    if [[ -n "${changes}" ]]; then
        echo "error: the generated acknowledgments differ from the committed ones:" >&2
        echo "${changes}" >&2
        return 1
    fi
}

run_step "Acknowledgments" \
    "commit the regenerated files in acknowledgments/" \
    check_acknowledgments

finish_steps
