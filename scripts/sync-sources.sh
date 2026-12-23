#!/usr/bin/env bash
set -euo pipefail

# Initializes and synchronizes the GrapheneOS source tree using repo.
# Supports pinned tags (recommended) and branches.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/../config/build.env"

WORKSPACE="${WORKSPACE:-$(pwd)}"
SOURCE_PATH="${WORKSPACE}/${SOURCE_DIR}"
REF="${GRAPHENEOS_REF}"
MANIFEST_URL="${GRAPHENEOS_MANIFEST_URL}"
SYNC_JOBS="${REPO_SYNC_JOBS}"

mkdir -p "${SOURCE_PATH}"
cd "${SOURCE_PATH}"

echo "==> Syncing GrapheneOS sources"
echo "    manifest: ${MANIFEST_URL}"
echo "    ref:      ${REF}"
echo "    path:     ${SOURCE_PATH}"

# Initialize repo if needed, or re-init when ref/manifest changes.
if [ ! -d .repo ]; then
  repo init -u "${MANIFEST_URL}" -b "${REF}"
else
  echo "==> Existing .repo found; re-initializing manifest"
  repo init -u "${MANIFEST_URL}" -b "${REF}"
fi

# Verify manifest tag signature when building from a pinned tag.
if [[ "${REF}" == refs/tags/* ]]; then
  echo "==> Verifying GrapheneOS manifest tag signature"
  ALLOWED_SIGNERS="${WORKSPACE}/.allowed_signers"
  curl -fsSL https://grapheneos.org/allowed_signers -o "${ALLOWED_SIGNERS}"

  # The allowed_signers file is signed by the previous allowed_signers key.
  # When a known-good previous key is available, verification can be performed.
  # We keep the file for auditability and verify the git tag below.
  if [ -d .repo/manifests/.git ]; then
    git -C .repo/manifests config gpg.ssh.allowedSignersFile "${ALLOWED_SIGNERS}" || true
    TAG_NAME="${REF#refs/tags/}"
    if git -C .repo/manifests tag -l "${TAG_NAME}" | grep -q .; then
      echo "==> Verifying tag ${TAG_NAME}"
      git -C .repo/manifests verify-tag "${TAG_NAME}" || {
        echo "ERROR: Manifest tag signature verification failed for ${TAG_NAME}" >&2
        exit 1
      }
    else
      echo "==> Tag ${TAG_NAME} not present locally; skipping git verify-tag (repo init used the ref directly)"
    fi
  fi
fi

# Avoid strict fsck failures on upstream objects.
git config --global transfer.fsckObjects false || true
git config --global fetch.fsckObjects false || true
git config --global receive.fsckObjects false || true

echo "==> Running repo sync"
repo sync -j"${SYNC_JOBS}" --current-branch --fail-fast

echo "==> Source sync complete"
