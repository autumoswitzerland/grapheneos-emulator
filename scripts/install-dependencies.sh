#!/usr/bin/env bash
set -euo pipefail

# Installs build dependencies for GrapheneOS emulator builds on Ubuntu.
# Intended for GitHub Actions Ubuntu x86_64 runners (ubuntu-22.04/ubuntu-24.04).
# The package list follows GrapheneOS build documentation and common AOSP
# host requirements.

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=/dev/null
source "${SCRIPT_DIR}/../config/build.env"

export DEBIAN_FRONTEND=noninteractive

echo "==> Installing GrapheneOS build dependencies"
sudo apt-get update

# Core tools required by GrapheneOS build docs / repo / AOSP.
PKGS=(
  bc
  bison
  build-essential
  ccache
  curl
  flex
  fontconfig
  g++-multilib
  gcc-multilib
  git
  git-lfs
  gnupg
  gperf
  lib32ncurses-dev
  lib32readline-dev
  lib32z1-dev
  libc6-dev-i386
  libelf-dev
  libfontconfig1
  libfreetype6
  libgl1-mesa-dev
  libncurses5
  libncurses6
  libssl-dev
  libx11-dev
  libxml2-utils
  lz4
  lzop
  openjdk-17-jdk-headless
  openssh-client
  python3
  python3-pip
  rsync
  unzip
  x11proto-core-dev
  xsltproc
  zip
  zlib1g-dev
  zstd
)

# Install packages, skipping unavailable ones (Ubuntu version differences).
AVAILABLE=()
MISSING=()
for pkg in "${PKGS[@]}"; do
  if apt-cache show "$pkg" >/dev/null 2>&1; then
    AVAILABLE+=("$pkg")
  else
    MISSING+=("$pkg")
  fi
done

if [ ${#MISSING[@]} -gt 0 ]; then
  echo "==> Skipping unavailable packages: ${MISSING[*]}"
fi

sudo apt-get install -y --no-install-recommends "${AVAILABLE[@]}"

# repo tool: prefer distro package, fall back to upstream standalone.
if ! command -v repo >/dev/null 2>&1; then
  echo "==> Installing repo tool"
  sudo apt-get install -y --no-install-recommends repo || {
    mkdir -p "$HOME/.local/bin"
    curl -fsSL https://storage.googleapis.com/git-repo-downloads/repo -o "$HOME/.local/bin/repo"
    chmod a+x "$HOME/.local/bin/repo"
    echo "$HOME/.local/bin" >> "${GITHUB_PATH:-/dev/null}" || true
    export PATH="$HOME/.local/bin:$PATH"
  }
fi

# Ensure git identity exists (repo requires it).
if ! git config --global user.name >/dev/null 2>&1; then
  git config --global user.name "GrapheneOS Emulator Build"
fi
if ! git config --global user.email >/dev/null 2>&1; then
  git config --global user.email "builder@localhost"
fi

# Configure git for non-interactive large syncs.
git config --global color.ui false
# Do not enable strict fsck globally: some upstream AOSP objects may fail strict checks.
git config --global transfer.fsckObjects false || true
git config --global fetch.fsckObjects false || true
git config --global receive.fsckObjects false || true

echo "==> Dependency versions"
python3 --version
git --version
repo --version || true
java -version || true
ccache --version || true

echo "==> Dependencies installed"
