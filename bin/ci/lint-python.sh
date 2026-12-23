#!/bin/bash

#
# Copyright 2026 Signal Messenger, LLC
# SPDX-License-Identifier: AGPL-3.0-only
#

# Runs flake8 and mypy on bin/.

set -euo pipefail

# shellcheck source=bin/ci/check-helpers.sh
. "$(dirname "$0")"/check-helpers.sh

cd "$(dirname "$0")"/../..

# Not written in flake8 style; try not to add more.
FLAKE8_EXCLUDE=measure-cpu.py
# W503 contradicts W504; E501 is line length.
FLAKE8_IGNORE=W503,E501

# Only typed scripts.
MYPY_FILES=(
    bin/convert_webrtc_acknowledgments.py
    bin/fetch-artifact.py
)

check_flake8() {
    require_python_module flake8 \
        && python3 -m flake8 bin --exclude "${FLAKE8_EXCLUDE}" --ignore="${FLAKE8_IGNORE}"
}

check_mypy() {
    require_python_module mypy && python3 -m mypy --python-version 3.13 --strict "${MYPY_FILES[@]}"
}

run_step "flake8" "fix the style errors above" check_flake8
run_step "mypy" "fix the type errors above" check_mypy

finish_steps
