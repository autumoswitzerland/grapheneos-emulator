#!/usr/bin/env bash
set -euo pipefail

# Determines build parameters and writes them to a build environment file.
# The output file is sourced by compile/package/manifest scripts.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/../config/build.env"

WORKSPACE="${WORKSPACE:-$(pwd)}"
SOURCE_PATH="${WORKSPACE}/${SOURCE_DIR}"
BUILD_ENV_FILE="${WORKSPACE}/.build-env"
REF="${GRAPHENEOS_REF}"
MANIFEST_URL="${GRAPHENEOS_MANIFEST_URL}"

# Validate variant.
case "${BUILD_VARIANT}" in
  userdebug|eng) ;;
  *)
    echo "ERROR: Unsupported BUILD_VARIANT '${BUILD_VARIANT}'. Supported: userdebug, eng" >&2
    exit 1
    ;;
esac

# Validate target.
if [ "${BUILD_TARGET}" != "sdk_phone64_x86_64" ]; then
  echo "ERROR: Unsupported BUILD_TARGET '${BUILD_TARGET}'. This project currently supports: sdk_phone64_x86_64" >&2
  exit 1
fi

# Resolve parallel jobs.
if [ "${BUILD_JOBS}" = "auto" ]; then
  CPUS="$(nproc 2>/dev/null || sysctl -n hw.ncpu 2>/dev/null || echo 4)"
  MEM_GB="$(awk '/MemTotal/ {printf "%d", $2/1024/1024}' /proc/meminfo 2>/dev/null || echo 0)"
  # Conservative heuristic: ~1 job per 4GB RAM, at least 1, at most CPUs-2.
  JOBS_BY_CPU=$((CPUS > 2 ? CPUS - 2 : 1))
  if [ "${MEM_GB}" -gt 0 ]; then
    JOBS_BY_MEM=$((MEM_GB / 4))
    [ "${JOBS_BY_MEM}" -lt 1 ] && JOBS_BY_MEM=1
    if [ "${JOBS_BY_MEM}" -lt "${JOBS_BY_CPU}" ]; then
      JOBS="${JOBS_BY_MEM}"
    else
      JOBS="${JOBS_BY_CPU}"
    fi
  else
    JOBS="${JOBS_BY_CPU}"
  fi
else
  JOBS="${BUILD_JOBS}"
fi

if ! [[ "${JOBS}" =~ ^[0-9]+$ ]] || [ "${JOBS}" -lt 1 ]; then
  echo "ERROR: BUILD_JOBS resolved to invalid value '${JOBS}'" >&2
  exit 1
fi

# Record source manifest revision if available.
SOURCE_MANIFEST_REV="unknown"
if [ -d "${SOURCE_PATH}/.repo/manifests/.git" ]; then
  SOURCE_MANIFEST_REV="$(git -C "${SOURCE_PATH}/.repo/manifests" rev-parse HEAD 2>/dev/null || echo unknown)"
fi

BUILD_DATE_UTC="$(date -u +%Y-%m-%dT%H:%M:%SZ)"
BUILD_ID_DATE="$(date -u +%Y.%m.%d)"

cat > "${BUILD_ENV_FILE}" <<EOF
export WORKSPACE='${WORKSPACE}'
export SOURCE_PATH='${SOURCE_PATH}'
export BUILD_TARGET='${BUILD_TARGET}'
export BUILD_VARIANT='${BUILD_VARIANT}'
export BUILD_RELEASE='${BUILD_RELEASE}'
export BUILD_JOBS='${JOBS}'
export BUILD_DATE_UTC='${BUILD_DATE_UTC}'
export BUILD_ID_DATE='${BUILD_ID_DATE}'
export GRAPHENEOS_REF='${REF}'
export GRAPHENEOS_MANIFEST_URL='${MANIFEST_URL}'
export SOURCE_MANIFEST_REV='${SOURCE_MANIFEST_REV}'
export DIST_DIR='${WORKSPACE}/${DIST_DIR}'
export CCACHE_MAX_SIZE='${CCACHE_MAX_SIZE}'
# Emulator product device name for sdk_phone64_x86_64.
export DEVICE_NAME='emu64x'
export PRODUCT_OUT='${SOURCE_PATH}/out/target/product/emu64x'
EOF

echo "==> Build configuration"
cat "${BUILD_ENV_FILE}"
echo "==> Wrote ${BUILD_ENV_FILE}"
