#!/usr/bin/env bash
set -euo pipefail

# Compiles the GrapheneOS emulator image.
# Must run in bash (AOSP/GrapheneOS envsetup is not compatible with other shells).

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE="${WORKSPACE:-$(pwd)}"
BUILD_ENV_FILE="${WORKSPACE}/.build-env"

if [ ! -f "${BUILD_ENV_FILE}" ]; then
  echo "ERROR: ${BUILD_ENV_FILE} not found. Run configure-build.sh first." >&2
  exit 1
fi

# shellcheck source=/dev/null
source "${BUILD_ENV_FILE}"

cd "${SOURCE_PATH}"

echo "==> Build environment"
echo "    target:  ${BUILD_TARGET}-${BUILD_RELEASE}-${BUILD_VARIANT}"
echo "    jobs:    ${BUILD_JOBS}"
echo "    source:  ${SOURCE_PATH}"

# Enable ccache when available.
export USE_CCACHE=1
export CCACHE_DIR="${CCACHE_DIR:-${WORKSPACE}/.ccache}"
export CCACHE_MAXSIZE="${CCACHE_MAX_SIZE}"
mkdir -p "${CCACHE_DIR}"
if command -v ccache >/dev/null 2>&1; then
  ccache -M "${CCACHE_MAXSIZE}" || true
  ccache -z || true
fi

# Set up the AOSP/GrapheneOS build environment.
# envsetup.sh and some build scripts expect unset variables; relax -u temporarily.
set +u
# shellcheck disable=SC1091
source build/envsetup.sh

# Select the emulator build target.
# GrapheneOS recommends userdebug or eng for emulator/development use.
lunch "${BUILD_TARGET}-${BUILD_RELEASE}-${BUILD_VARIANT}"

echo "==> Starting build (m -j${BUILD_JOBS})"
# For emulator builds, GrapheneOS docs recommend the default build target (m).
m -j"${BUILD_JOBS}"
set -u

if command -v ccache >/dev/null 2>&1; then
  echo "==> ccache stats"
  ccache -s || true
fi

echo "==> Build completed"
