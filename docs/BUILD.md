# Build Guide

This document describes how the GrapheneOS Emulator build is produced.

## Upstream sources

- GrapheneOS source: https://github.com/GrapheneOS
- GrapheneOS platform manifest: https://github.com/GrapheneOS/platform_manifest
- Official build instructions: https://grapheneos.org/build

This project does **not** fork or modify GrapheneOS source. It automates the official emulator build flow.

## Build target

The emulator target is the official GrapheneOS SDK emulator target:

- Product: `sdk_phone64_x86_64`
- Device: `emu64x`
- Lunch format: `sdk_phone64_x86_64-<release>-<variant>` (this project uses `cur` release)

Supported variants in this project:

- `userdebug` (default, recommended for development/testing)
- `eng`

The official GrapheneOS build docs state:

> We recommend using the `sdk_phone64_x86_64` target in either the userdebug or eng variant for most development work.

## Local build (Linux)

A local build requires a supported Linux environment and substantial resources.

### Dependencies

See GrapheneOS build docs for the authoritative list. On Ubuntu, the helper script installs common dependencies:

```sh
bash scripts/install-dependencies.sh
```

### Sync sources

```sh
export GRAPHENEOS_REF=refs/tags/2026121600   # or 17-qpr2
bash scripts/sync-sources.sh
```

### Configure and build

```sh
bash scripts/configure-build.sh
bash scripts/compile.sh
```

`compile.sh` performs the equivalent of:

```sh
source build/envsetup.sh
lunch sdk_phone64_x86_64-cur-userdebug
m -j<N>
```

Per GrapheneOS docs, emulator builds should use the default `m` development build target.

### Package and verify

```sh
bash scripts/package.sh
bash scripts/verify.sh
python3 scripts/generate-manifest.py
```

Artifacts are written to `dist/`.

## GitHub Actions build

The main workflow is `.github/workflows/build.yml`.

### Trigger

- `workflow_dispatch` (manual only)

No push or scheduled builds are configured.

### Inputs (manual)

- `grapheneos_ref`: GrapheneOS manifest ref
- `build_variant`: `userdebug` or `eng`
- `runner`: runner label
- `build_jobs`: `auto` or integer
- `create_release`: create GitHub Release on success

### Runner sizing

The default `ubuntu-24.04` GitHub-hosted runner is usually insufficient for a full GrapheneOS build (RAM/disk/time). Use a larger Linux x86_64 runner.

Recommended starting point:

- 16+ CPU cores
- 64+ GB RAM
- 300+ GB disk

The workflow cleans up unused preinstalled SDKs on GitHub runners to reclaim disk space.

## Caching

The workflow caches:

- `.repo` metadata (best effort; source trees are still large)
- `ccache`

Cache size limits on GitHub-hosted runners may reduce effectiveness. Self-hosted runners can provide persistent caches.

## Output artifacts

The packaging script collects top-level emulator runtime images from:

```text
out/target/product/emu64x/
```

Typical files include:

- `system.img`, `vendor.img`, `product.img`, `system_ext.img` (as produced)
- `userdata.img`
- `ramdisk*.img`, `vendor_boot.img` (as produced)
- `kernel-ranchu`
- `advancedFeatures.ini`, `build.prop`, `source.properties` (generated fallback if missing)

The exact set depends on the GrapheneOS/AOSP build output for the selected ref.

## Reproducibility notes

- Source is pinned by manifest ref/tag.
- `build-manifest.json` records the manifest commit.
- Build timestamps and some toolchain/runtime details can vary by environment.
- This project does not claim full bit-for-bit reproducibility across different runner environments.
