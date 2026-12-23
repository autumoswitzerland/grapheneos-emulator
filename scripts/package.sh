#!/usr/bin/env bash
set -euo pipefail

# Packages GrapheneOS emulator build artifacts into a distributable archive.
# Collects runtime images and metadata from the product output directory.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORKSPACE="${WORKSPACE:-$(pwd)}"
BUILD_ENV_FILE="${WORKSPACE}/.build-env"

if [ ! -f "${BUILD_ENV_FILE}" ]; then
  echo "ERROR: ${BUILD_ENV_FILE} not found. Run configure-build.sh first." >&2
  exit 1
fi

# shellcheck source=/dev/null
source "${BUILD_ENV_FILE}"

if [ ! -d "${PRODUCT_OUT}" ]; then
  echo "ERROR: Product output directory not found: ${PRODUCT_OUT}" >&2
  exit 1
fi

DIST_NAME="grapheneos-emulator-${BUILD_TARGET}-${BUILD_VARIANT}-${BUILD_ID_DATE}"
STAGE_DIR="${DIST_DIR}/${DIST_NAME}"
ARCHIVE_PATH="${DIST_DIR}/${DIST_NAME}.tar.zst"

rm -rf "${STAGE_DIR}"
mkdir -p "${STAGE_DIR}"

echo "==> Collecting artifacts from ${PRODUCT_OUT}"

# Copy top-level emulator/runtime images.
shopt -s nullglob
IMAGES=("${PRODUCT_OUT}"/*.img)
shopt -u nullglob
if [ ${#IMAGES[@]} -eq 0 ]; then
  echo "ERROR: No .img files found in ${PRODUCT_OUT}. Build may have failed or output layout changed." >&2
  exit 1
fi
for f in "${IMAGES[@]}"; do
  cp -a "$f" "${STAGE_DIR}/"
done

# Kernels and boot-related files used by the Android emulator / ranchu.
for name in kernel-ranchu kernel-ranchu-64; do
  if [ -f "${PRODUCT_OUT}/${name}" ]; then
    cp -a "${PRODUCT_OUT}/${name}" "${STAGE_DIR}/"
  fi
done

# Configuration and metadata files.
for name in \
  advancedFeatures.ini \
  config.ini \
  build.prop \
  android-info.txt \
  emulator-info.txt \
  source.properties \
  VerifiedBootParams.textproto \
  MiscInfo.txt; do
  if [ -f "${PRODUCT_OUT}/${name}" ]; then
    cp -a "${PRODUCT_OUT}/${name}" "${STAGE_DIR}/"
  fi
done

# Include any generated source.properties in common locations.
if [ ! -f "${STAGE_DIR}/source.properties" ]; then
  found_source_props="$(find "${PRODUCT_OUT}" -maxdepth 3 -name source.properties -type f 2>/dev/null | head -n 1 || true)"
  if [ -n "${found_source_props}" ]; then
    cp -a "${found_source_props}" "${STAGE_DIR}/source.properties"
  fi
fi

# Ensure we have a source.properties; Android Studio/avdmanager expect it for system images.
if [ ! -f "${STAGE_DIR}/source.properties" ]; then
  API_LEVEL=""
  BUILD_ID_PROP=""
  if [ -f "${STAGE_DIR}/build.prop" ]; then
    API_LEVEL="$(grep -m1 '^ro.build.version.sdk=' "${STAGE_DIR}/build.prop" | cut -d= -f2- || true)"
    BUILD_ID_PROP="$(grep -m1 '^ro.build.display.id=' "${STAGE_DIR}/build.prop" | cut -d= -f2- || true)"
  fi
  : "${API_LEVEL:=0}"
  : "${BUILD_ID_PROP:=${BUILD_ID_DATE}}"
  cat > "${STAGE_DIR}/source.properties" <<PROP
Pkg.Desc=GrapheneOS emulator image (${BUILD_TARGET}, ${BUILD_VARIANT}) ${BUILD_ID_PROP}
Pkg.Revision=1
Pkg.Dependencies=emulator
AndroidVersion.ApiLevel=${API_LEVEL}
SystemImage.Abi=x86_64
SystemImage.TagId=grapheneos
SystemImage.TagDisplay=GrapheneOS
Addon.VendorId=grapheneos
Addon.VendorDisplay=GrapheneOS
PROP
  echo "==> Generated fallback source.properties (ApiLevel=${API_LEVEL})"
fi

echo "==> Packaged files:"
ls -lh "${STAGE_DIR}"

mkdir -p "${DIST_DIR}"
echo "==> Creating archive ${ARCHIVE_PATH}"
tar --zstd -cf "${ARCHIVE_PATH}" -C "${DIST_DIR}" "${DIST_NAME}"

# Also create a zip for Windows/Android Studio users.
ZIP_PATH="${DIST_DIR}/${DIST_NAME}.zip"
echo "==> Creating archive ${ZIP_PATH}"
(cd "${DIST_DIR}" && zip -qr "${ZIP_PATH}" "${DIST_NAME}")

cat > "${DIST_DIR}/artifact-name.txt" <<EOF
${DIST_NAME}
EOF

echo "==> Packaging complete"
echo "    tar.zst: ${ARCHIVE_PATH}"
echo "    zip:     ${ZIP_PATH}"
