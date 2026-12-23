# GrapheneOS Emulator

Automated builds of [GrapheneOS](https://grapheneos.org/) emulator images for the Android Emulator / Android Studio.

This project builds the official GrapheneOS `sdk_phone64_x86_64` emulator target in GitHub Actions and publishes packaged artifacts as GitHub Releases. It exists to make GrapheneOS app testing accessible without a physical Pixel device and without a local Linux AOSP build environment.

> **Unofficial community builds.** This project is not affiliated with or endorsed by the GrapheneOS project. The published images are built from official GrapheneOS source code, but they are not official GrapheneOS releases.

## What this project does

- Syncs the official GrapheneOS source tree from [`GrapheneOS/platform_manifest`](https://github.com/GrapheneOS/platform_manifest).
- Builds the official emulator target: `sdk_phone64_x86_64` (device product: `emu64x`).
- Packages emulator runtime images and metadata into downloadable archives.
- Generates SHA-256 checksums and a JSON build manifest.
- Publishes build artifacts through GitHub Actions and GitHub Releases.

## Why it exists

Building GrapheneOS locally requires a Linux environment, large disk space, substantial RAM/CPU, and time. This project moves that cost to GitHub Actions and provides reproducible, auditable build artifacts for emulator-based testing.

## Build target and limitations

- **Target:** `sdk_phone64_x86_64` (x86_64 Android Emulator image)
- **Supported build variants:** `userdebug` (default), `eng`
- **Not supported by this project:** Pixel device images, `user` production device builds, ARM-only emulator packaging

The GrapheneOS emulator target is intended for development/testing. It does **not** include the full hardware-backed security model of supported Pixel devices (no Titan M / secure element hardware, no hardware attestation equivalent to a real device, no verified boot chain on physical hardware, etc.). Emulator testing is useful for app compatibility and behavior checks, not for validating device security guarantees.

## Download

Download the latest archive from the repository's **GitHub Releases** page:

- `grapheneos-emulator-sdk_phone64_x86_64-<variant>-<date>.zip` (Windows/Android Studio friendly)
- `grapheneos-emulator-sdk_phone64_x86_64-<variant>-<date>.tar.zst` (Linux/macOS)
- `SHA256SUMS.txt`
- `build-manifest.json`

Verify checksums before use:

```sh
sha256sum -c SHA256SUMS.txt
```

## Quick start (Android SDK Emulator)

1. Install Android SDK command-line tools, platform-tools, and the Android Emulator.
2. Download and verify a release archive.
3. Extract the archive.
4. Start the emulator with the extracted images (see [docs/INSTALL.md](docs/INSTALL.md)).

Example (Linux/macOS, after extracting):

```sh
emulator -sysdir ./grapheneos-emulator-sdk_phone64_x86_64-userdebug-YYYY.MM.DD \
  -data ./grapheneos-avd-userdata.img \
  -no-snapshot
```

See [docs/INSTALL.md](docs/INSTALL.md) for detailed Android Studio / AVD setup, ADB usage, and APK installation.

## Manual build (GitHub Actions)

Builds are triggered **manually only** (`workflow_dispatch`). No push or scheduled builds are configured.

1. Open the **Actions** tab.
2. Select **Build GrapheneOS Emulator**.
3. Click **Run workflow**.
4. Choose (defaults are predefined):
   - `grapheneos_ref`: pinned tag (recommended, e.g. `refs/tags/2026121600`) or branch (`17-qpr2`); empty uses `config/build.env` default
   - `build_variant`: `userdebug` (default) or `eng`
   - `runner`: Linux x86_64 runner label with enough RAM/disk (default: `ubuntu-24.04`; usually too small for a full AOSP/GrapheneOS build)
   - `build_jobs`: `auto` (default) or a positive integer
   - `create_release`: `false` (default) / `true` to publish a GitHub Release after success

## Configuration

Default build settings are in [`config/build.env`](config/build.env):

- `GRAPHENEOS_REF` - pinned GrapheneOS manifest tag/branch
- `BUILD_TARGET` - emulator target (`sdk_phone64_x86_64`)
- `BUILD_VARIANT` - `userdebug` or `eng`
- `BUILD_RELEASE` - lunch release (`cur`)
- `BUILD_JOBS` - `auto` or integer
- `REPO_SYNC_JOBS` - repo sync concurrency
- `CCACHE_MAX_SIZE` - ccache size

## How the automated build works

The workflow performs:

1. Runner resource check and disk cleanup.
2. Dependency installation (`scripts/install-dependencies.sh`).
3. GrapheneOS source sync (`scripts/sync-sources.sh`).
4. Build configuration (`scripts/configure-build.sh`).
5. Compilation (`scripts/compile.sh`, `m -j<N>` in a GrapheneOS build environment).
6. Artifact packaging (`scripts/package.sh`).
7. Checksum/validation (`scripts/verify.sh`).
8. Manifest generation (`scripts/generate-manifest.py`).
9. Artifact upload and optional GitHub Release publication (only when `create_release=true`).

## Hardware/resource requirements

AOSP/GrapheneOS emulator builds are heavy. Practical CI requirements:

- Linux x86_64
- 32 GB RAM minimum (more is safer)
- 200+ GB free disk for sources + build output
- Long build time (often several hours on suitable runners)

Standard GitHub-hosted runners may not have enough disk/RAM for a full build. Use a larger runner (self-hosted or GitHub larger runner) for reliable builds. The workflow exposes the runner label as an input.

## Security

See [docs/SECURITY.md](docs/SECURITY.md).

- Builds use official GrapheneOS source repositories.
- Source ref/manifest commit is recorded in `build-manifest.json`.
- SHA-256 checksums are published.
- Workflows use least-privilege permissions.
- No telemetry, analytics, or undocumented network services are added by this project.
- These are **unofficial** builds; verify artifacts and understand emulator limitations.

## Repository layout

```text
.
├── .github/workflows/
│   ├── build.yml
│   ├── release.yml
│   └── upstream-check.yml
├── config/
│   └── build.env
├── scripts/
│   ├── install-dependencies.sh
│   ├── sync-sources.sh
│   ├── configure-build.sh
│   ├── compile.sh
│   ├── package.sh
│   ├── verify.sh
│   └── generate-manifest.py
├── docs/
│   ├── BUILD.md
│   ├── INSTALL.md
│   ├── TROUBLESHOOTING.md
│   └── SECURITY.md
├── LICENSE
└── README.md
```

## Legal / attribution

GrapheneOS is a project of the GrapheneOS Foundation. This repository contains build automation and documentation only; it does not redistribute GrapheneOS source code. Built images are derived from GrapheneOS source and remain subject to their upstream licenses.

## Status

This repository provides the build/package/release automation and documentation. A full emulator image build has not been executed in this environment. Real build validation requires a suitable Linux x86_64 runner with sufficient disk and memory.
