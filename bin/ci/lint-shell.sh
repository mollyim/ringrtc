#!/bin/bash

#
# Copyright 2026 Signal Messenger, LLC
# SPDX-License-Identifier: AGPL-3.0-only
#

# Runs ShellCheck on every shell script, found by .sh extension.

set -euo pipefail

# shellcheck source=bin/ci/check-helpers.sh
. "$(dirname "$0")"/check-helpers.sh

cd "$(dirname "$0")"/../..

lint_shell() {
    require_command shellcheck "install ShellCheck" \
        && require_command git "install git" \
        && require_git_checkout \
        || return

    git ls-files -z -- '*.sh' | xargs -0 shellcheck config/tools.properties
}

run_step "ShellCheck" \
    "fix the warnings above" \
    lint_shell

finish_steps
