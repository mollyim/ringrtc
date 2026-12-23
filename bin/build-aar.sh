#!/bin/sh

#
# Copyright 2019-2021 Signal Messenger, LLC
# SPDX-License-Identifier: AGPL-3.0-only
#

set -e

# shellcheck source=bin/env.sh
. "$(dirname "$0")"/env.sh
# shellcheck source=config/tools.properties
. "${PROJECT_DIR}/config/tools.properties"

BUILD_WHAT_FLAG=""
if [ "${BUILD_WHAT}" = "ringrtc" ]; then
  BUILD_WHAT_FLAG="--ringrtc-only"
fi

"$(dirname "$0")/build-aar.py"             \
    --build-dir="${OUTPUT_DIR}"            \
    --webrtc-src-dir="${WEBRTC_SRC_DIR}"   \
    --gradle-dir="${PROJECT_DIR}"          \
    --publish-version="${PROJECT_VERSION}" \
    --webrtc-version="${WEBRTC_VERSION}"   \
    --ndk-version="${ANDROID_NDK_VERSION}" \
    ${BUILD_WHAT_FLAG}                     \
    "$@"
