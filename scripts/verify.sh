#!/usr/bin/env bash
set -euo pipefail

# Verifies packaged artifacts and generates SHA-256 checksums.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE="${WORKSPACE:-$(pwd)}"
BUILD_ENV_FILE="${WORKSPACE}/.build-env"

if [ ! -f "${BUILD_ENV_FILE}" ]; then
  echo "ERROR: ${BUILD_ENV_FILE} not found. Run configure-build.sh first." >&2
  exit 1
fi

# shellcheck source=/dev/null
source "${BUILD_ENV_FILE}"

DIST_NAME="$(cat "${DIST_DIR}/artifact-name.txt")"
STAGE_DIR="${DIST_DIR}/${DIST_NAME}"

if [ ! -d "${STAGE_DIR}" ]; then
  echo "ERROR: Staged artifact directory not found: ${STAGE_DIR}" >&2
  exit 1
fi

echo "==> Verifying required emulator artifacts"
REQUIRED_FILES=(
  "system.img"
  "vendor.img"
  "build.prop"
)

MISSING=0
for f in "${REQUIRED_FILES[@]}"; do
  if [ ! -f "${STAGE_DIR}/${f}" ]; then
    echo "ERROR: Required file missing: ${f}" >&2
    MISSING=1
  fi
done

# Kernel may be named kernel-ranchu or kernel-ranchu-64 depending on build layout.
if [ ! -f "${STAGE_DIR}/kernel-ranchu" ] && [ ! -f "${STAGE_DIR}/kernel-ranchu-64" ]; then
  echo "ERROR: Required kernel missing (kernel-ranchu or kernel-ranchu-64)" >&2
  MISSING=1
fi

if [ "${MISSING}" -ne 0 ]; then
  echo "ERROR: Artifact verification failed" >&2
  exit 1
fi

echo "==> Generating SHA-256 checksums"
(
  cd "${DIST_DIR}"
  : > SHA256SUMS.txt
  for artifact in "${DIST_NAME}.tar.zst" "${DIST_NAME}.zip"; do
    if [ -f "${artifact}" ]; then
      if command -v sha256sum >/dev/null 2>&1; then
        sha256sum "${artifact}" >> SHA256SUMS.txt
      else
        shasum -a 256 "${artifact}" >> SHA256SUMS.txt
      fi
    fi
  done
)

echo "==> Checksums"
cat "${DIST_DIR}/SHA256SUMS.txt"

echo "==> Verification complete"
