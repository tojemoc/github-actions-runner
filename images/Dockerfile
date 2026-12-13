FROM ghcr.io/falcondev-oss/actions-runner:latest@sha256:45492c3e7f1490f1607282283dfee5c41d61728ca1d13b46f06b80ada585fd7a

USER root

ARG TARGETARCH=amd64
ARG NODE_VERSION=26.14.0
ARG TOOL_CACHE_NODE_VERSION=22.23.5
ARG GH_VERSION=2.106.0
ARG ANDROID_CMDLINE_TOOLS_VERSION=17093898

ENV RUNNER_TOOL_CACHE=/opt/hostedtoolcache
ENV ANDROID_HOME=/usr/local/lib/android/sdk
ENV ANDROID_SDK_ROOT=/usr/local/lib/android/sdk
ENV PATH="${ANDROID_HOME}/cmdline-tools/latest/bin:${ANDROID_HOME}/platform-tools:${PATH}"
ENV BASH_ENV=/usr/local/share/auto-apt-env

RUN apt-get update \
  && apt-get install -y --no-install-recommends \
    build-essential \
    command-not-found \
    openjdk-21-jre-headless \
    pkg-config \
    python3-pip \
    python3-venv \
    ripgrep \
    xz-utils \
    zip \
  && apt-get update \
  && test -s /var/lib/command-not-found/commands.db \
  && rm -rf /var/lib/apt/lists/*

# Node.js + npm/npx
RUN set -eux; \
  case "${TARGETARCH}" in \
    amd64) node_arch=x64 ;; \
    arm64) node_arch=arm64 ;; \
    *) echo "unsupported arch: ${TARGETARCH}"; exit 1 ;; \
  esac; \
  curl -fsSLO "https://nodejs.org/download/release/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${node_arch}.tar.xz"; \
  curl -fsSLO "https://nodejs.org/download/release/v${NODE_VERSION}/SHASUMS256.txt"; \
  grep " node-v${NODE_VERSION}-linux-${node_arch}.tar.xz\$" SHASUMS256.txt | sha256sum -c -; \
  tar -xJf "node-v${NODE_VERSION}-linux-${node_arch}.tar.xz" --strip-components=1 -C /usr/local; \
  rm -f node-v*.tar.xz SHASUMS256.txt

# Actions tool-cache Node.js for setup-node cache hits.
RUN set -eux; \
  case "${TARGETARCH}" in \
    amd64) node_arch=x64 ;; \
    arm64) node_arch=arm64 ;; \
    *) echo "unsupported arch: ${TARGETARCH}"; exit 1 ;; \
  esac; \
  curl -fsSLO "https://nodejs.org/download/release/v${TOOL_CACHE_NODE_VERSION}/node-v${TOOL_CACHE_NODE_VERSION}-linux-${node_arch}.tar.gz"; \
  curl -fsSLO "https://nodejs.org/download/release/v${TOOL_CACHE_NODE_VERSION}/SHASUMS256.txt"; \
  grep " node-v${TOOL_CACHE_NODE_VERSION}-linux-${node_arch}.tar.gz\$" SHASUMS256.txt | sha256sum -c -; \
  mkdir -p "${RUNNER_TOOL_CACHE}/node/${TOOL_CACHE_NODE_VERSION}/${node_arch}"; \
  tar -xzf "node-v${TOOL_CACHE_NODE_VERSION}-linux-${node_arch}.tar.gz" --strip-components=1 -C "${RUNNER_TOOL_CACHE}/node/${TOOL_CACHE_NODE_VERSION}/${node_arch}"; \
  touch "${RUNNER_TOOL_CACHE}/node/${TOOL_CACHE_NODE_VERSION}/${node_arch}.complete"; \
  chown -R runner:docker "${RUNNER_TOOL_CACHE}"; \
  rm -f node-v*.tar.gz SHASUMS256.txt

# GitHub CLI
RUN set -eux; \
  case "${TARGETARCH}" in \
    amd64) gh_arch=amd64 ;; \
    arm64) gh_arch=arm64 ;; \
    *) echo "unsupported arch: ${TARGETARCH}"; exit 1 ;; \
  esac; \
  curl -fsSLO "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_linux_${gh_arch}.tar.gz"; \
  curl -fsSLO "https://github.com/cli/cli/releases/download/v${GH_VERSION}/gh_${GH_VERSION}_checksums.txt"; \
  grep "gh_${GH_VERSION}_linux_${gh_arch}.tar.gz\$" "gh_${GH_VERSION}_checksums.txt" | sha256sum -c -; \
  tar -xzf "gh_${GH_VERSION}_linux_${gh_arch}.tar.gz"; \
  install -m 0755 "gh_${GH_VERSION}_linux_${gh_arch}/bin/gh" /usr/local/bin/gh; \
  rm -rf gh_*

# Android SDK for the React Native/Expo builds. Current command-line tools
# deprecate sdkmanager in favor of the non-interactive Android CLI.
RUN set -eux; \
  mkdir -p "${ANDROID_HOME}/cmdline-tools"; \
  curl -fsSL -o /tmp/android-cmdline-tools.zip \
    "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMDLINE_TOOLS_VERSION}_latest.zip"; \
  unzip -q /tmp/android-cmdline-tools.zip -d "${ANDROID_HOME}/cmdline-tools"; \
  mv "${ANDROID_HOME}/cmdline-tools/cmdline-tools" \
     "${ANDROID_HOME}/cmdline-tools/latest"; \
  "${ANDROID_HOME}/cmdline-tools/latest/bin/android" --sdk="${ANDROID_HOME}" \
    sdk install \
    platform-tools \
    platforms/android-35 \
    platforms/android-36 \
    platforms/android-37.0 \
    build-tools/37.0.0 \
    cmake/3.30.5 \
    ndk/27.1.12297006; \
  chown -R runner:runner "${ANDROID_HOME}"; \
  rm -f /tmp/android-cmdline-tools.zip

COPY auto-apt-env /usr/local/share/auto-apt-env
COPY start-runner.sh /usr/local/bin/start-runner
COPY watchtower-pre-update.sh /usr/local/bin/watchtower-pre-update
COPY cleanup-job.sh /usr/local/bin/cleanup-job.sh

USER runner
