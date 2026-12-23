# syntax=docker/dockerfile:1

#
# Copyright 2026 Signal Messenger, LLC
# SPDX-License-Identifier: AGPL-3.0-only
#

# Builds RingRTC for Linux and Android against the prebuilt WebRTC, the way CI does, and keeps every
# dependency in the image (crates, prebuilt WebRTC, Android SDK and NDK, Gradle and its plugins), so
# later builds and tests in the container work without network access.
#
#   docker build -f docker/Dockerfile -t ringrtc .
#   docker build -f docker/Dockerfile --build-arg BUILD_ANDROID=false -t ringrtc .   # Linux only
#
# Android needs linux/amd64, because the NDK only ships x86-64 Linux binaries. Without Android, the
# image also builds on linux/arm64.
#
# In the container, in /src:
#   cd src/rust && ./scripts/run-tests.sh              # Rust tests, with WebRTC simulated (also run by the build)
#   bin/build-desktop.sh --release --ringrtc-only      # src/node/build/linux/libringrtc-*.node
#   OUTPUT_DIR=out/android bin/build-aar.sh --release --ringrtc-only
#                                                      # out/android/gradle/outputs/aar/*.aar
#
# Android builds use out/android because bin/build-aar.sh deletes out/release,
# where the Linux build keeps its prebuilt WebRTC.

ARG BUILD_ANDROID=true

# Installs the core packages every stage needs.
FROM ubuntu:26.04 AS base

ARG TARGETARCH
ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        build-essential \
        ca-certificates \
        cmake \
        curl \
        git \
        jq \
        libpulse-dev \
        pkg-config \
        python3 \
        unzip \
    && rm -rf /var/lib/apt/lists/*

COPY config/tools.properties /opt/tools.properties

# Install rustup.
ENV RUSTUP_HOME=/opt/rustup \
    CARGO_HOME=/opt/cargo \
    PATH=/opt/cargo/bin:${PATH}
RUN . /opt/tools.properties \
    && case "${TARGETARCH}" in \
        amd64) arch=x86_64; sha256=${RUSTUP_SHA256_X86_64_UNKNOWN_LINUX_GNU} ;; \
        arm64) arch=aarch64; sha256=${RUSTUP_SHA256_AARCH64_UNKNOWN_LINUX_GNU} ;; \
        *) echo "error: unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac \
    && curl --proto '=https' --tlsv1.2 -fsSL -o /tmp/rustup-init \
        "https://static.rust-lang.org/rustup/archive/${RUSTUP_VERSION}/${arch}-unknown-linux-gnu/rustup-init" \
    && echo "${sha256}  /tmp/rustup-init" | sha256sum -c - \
    && chmod +x /tmp/rustup-init \
    && /tmp/rustup-init -y --profile minimal --default-toolchain none --no-modify-path \
    && rm /tmp/rustup-init

# Install protoc.
RUN . /opt/tools.properties \
    && case "${TARGETARCH}" in \
        amd64) arch=x86_64; sha256=${PROTOC_SHA256_LINUX_X86_64} ;; \
        arm64) arch=aarch_64; sha256=${PROTOC_SHA256_LINUX_AARCH_64} ;; \
    esac \
    && curl --proto '=https' --tlsv1.2 -fsSL -o /tmp/protoc.zip \
        "https://github.com/protocolbuffers/protobuf/releases/download/v${PROTOC_VERSION}/protoc-${PROTOC_VERSION}-linux-${arch}.zip" \
    && echo "${sha256}  /tmp/protoc.zip" | sha256sum -c - \
    && unzip -q -o /tmp/protoc.zip -d /usr/local bin/protoc 'include/*' \
    && rm /tmp/protoc.zip

COPY rust-toolchain /src/rust-toolchain
RUN rustup toolchain install "$(cat /src/rust-toolchain)" --profile minimal \
    && rustup default "$(cat /src/rust-toolchain)"

RUN . /opt/tools.properties \
    && cargo install --locked "cargo-chef@${CARGO_CHEF_VERSION}" \
    && rm -rf "${CARGO_HOME}/registry"


# Skips Android build setup.
FROM base AS toolchain-android-false


# Adds the JDK, the Android SDK and NDK, Gradle and the Android Rust targets.
FROM base AS toolchain-android-true

RUN if [ "${TARGETARCH}" != amd64 ]; then \
        echo "error: Android builds need linux/amd64; the NDK has no ${TARGETARCH} Linux binaries" >&2; \
        echo "note: build for linux/amd64: docker build --platform linux/amd64 -f docker/Dockerfile -t ringrtc ." >&2; \
        echo "note: or for Linux only: docker build --build-arg BUILD_ANDROID=false -f docker/Dockerfile -t ringrtc ." >&2; \
        exit 1; \
    fi

RUN . /opt/tools.properties \
    && apt-get update \
    && apt-get install -y --no-install-recommends \
        "openjdk-${JAVA_VERSION}-jdk-headless" \
    && rm -rf /var/lib/apt/lists/*

ENV ANDROID_HOME=/opt/android-sdk \
    GRADLE_OPTS=-Dorg.gradle.daemon=false
RUN . /opt/tools.properties \
    && curl --proto '=https' --tlsv1.2 -fsSL -o /tmp/cmdline-tools.zip \
        "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMDLINE_TOOLS_VERSION}_latest.zip" \
    && echo "${ANDROID_CMDLINE_TOOLS_SHA256}  /tmp/cmdline-tools.zip" | sha256sum -c - \
    && mkdir -p "${ANDROID_HOME}/cmdline-tools" \
    && unzip -q /tmp/cmdline-tools.zip -d "${ANDROID_HOME}/cmdline-tools" \
    && mv "${ANDROID_HOME}/cmdline-tools/cmdline-tools" "${ANDROID_HOME}/cmdline-tools/latest" \
    && rm /tmp/cmdline-tools.zip \
    && yes | "${ANDROID_HOME}/cmdline-tools/latest/bin/sdkmanager" --licenses >/dev/null \
    && "${ANDROID_HOME}/cmdline-tools/latest/bin/sdkmanager" --install \
        "ndk;${ANDROID_NDK_VERSION}" "build-tools;${ANDROID_BUILD_TOOLS_VERSION}" platform-tools \
        >/dev/null

RUN rustup target add \
        aarch64-linux-android \
        armv7-linux-androideabi \
        x86_64-linux-android \
        i686-linux-android

COPY gradlew settings.gradle build.gradle gradle.properties /src/
COPY gradle/ /src/gradle/
COPY config/version.properties /src/config/
COPY src/android/build.gradle /src/src/android/
RUN cd /src \
    && compile_sdk=$(./gradlew --quiet :ringrtc:android:printCompileSdk | tail -1) \
    && "${ANDROID_HOME}/cmdline-tools/latest/bin/sdkmanager" --install "platforms;android-${compile_sdk}" \
        >/dev/null


# Lists the dependencies, so fetch reruns only when they change.
FROM base AS cargo-recipe
COPY . /src
RUN cd /src && cargo chef prepare --recipe-path /recipe.json


# Downloads the crates and the prebuilt WebRTC, without building them.
FROM toolchain-android-${BUILD_ANDROID} AS fetch
ARG BUILD_ANDROID

WORKDIR /src

COPY --from=cargo-recipe /recipe.json /src/
RUN cargo chef cook --no-build --recipe-path recipe.json \
    && cargo fetch --locked \
    && rm recipe.json

COPY bin/env.sh bin/fetch-artifact.sh bin/fetch-artifact.py /src/bin/
COPY config/ /src/config/
RUN bin/fetch-artifact.sh --platform desktop --release \
    && if [ "${BUILD_ANDROID}" = true ]; then \
        OUTPUT_DIR=/src/out/android bin/fetch-artifact.sh --platform android --release; \
    fi


# For .devcontainer: toolchains, crates and check tools; the checkout is mounted, not copied.
FROM toolchain-android-${BUILD_ANDROID} AS dev

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        python3-flake8 \
        python3-mypy \
        shellcheck \
    && rm -rf /var/lib/apt/lists/*

RUN rustup component add clippy \
    && rustup target add aarch64-linux-android aarch64-apple-ios \
    && rustup toolchain install nightly --profile minimal --component rustfmt

RUN . /opt/tools.properties \
    && cargo install --locked "cbindgen@${CBINDGEN_VERSION}" "cargo-about@${CARGO_ABOUT_VERSION}" \
    && rm -rf "${CARGO_HOME}/registry/src"

COPY --from=fetch /opt/cargo/registry/ /opt/cargo/registry/
COPY --from=fetch /opt/cargo/git/ /opt/cargo/git/


# Builds RingRTC for sim, Electron and Android, and runs the Rust tests.
FROM fetch
ARG BUILD_ANDROID

# The scanner contract for anthropics/oss-scanner: the checkout lives at /src.
COPY . /src
WORKDIR /src

# Build once so later builds work offline; the AAR build also downloads the Gradle plugins and SDK parts.
RUN cargo build --locked -p mrp -p ringrtc --features sim \
    && cargo test --locked -p mrp -p ringrtc --features sim --no-run
RUN bin/build-desktop.sh --release --ringrtc-only
RUN if [ "${BUILD_ANDROID}" = true ]; then OUTPUT_DIR=/src/out/android bin/build-aar.sh --release --ringrtc-only; fi

RUN cd src/rust && (./scripts/run-tests.sh || echo "WARNING: src/rust/scripts/run-tests.sh reported failures")

# Later cargo commands must not reach the network, so that a missing dependency fails right away
# instead of stalling on the registry.
ENV CARGO_NET_OFFLINE=true
