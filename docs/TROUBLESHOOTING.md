# Troubleshooting

## Build issues

### Runner runs out of disk

Symptoms: `No space left on device` during `repo sync` or `m`.

Fixes:

- Use a larger runner (300+ GB disk recommended).
- Ensure the workflow's disk cleanup step ran.
- Avoid building multiple variants in the same workspace.
- Clean old caches/artifacts on self-hosted runners.

### Runner runs out of memory

Symptoms: compiler killed, `Killed signal terminated program`, ninja errors.

Fixes:

- Reduce `build_jobs` (manual workflow input).
- Use a runner with more RAM (64 GB+ recommended).
- Keep `BUILD_JOBS=auto` (the script applies a conservative CPU/RAM heuristic).

### `repo sync` fails intermittently

`repo` can fail on transient network errors.

Fixes:

- Re-run the workflow.
- Reduce `REPO_SYNC_JOBS` in `config/build.env`.
- Use a self-hosted runner with a warm source cache.

### `source build/envsetup.sh` or lunch fails

The build environment requires bash/zsh. The scripts use bash and run from the source root.

Check:

- `GRAPHENEOS_REF` exists in the official manifest.
- `BUILD_TARGET` is `sdk_phone64_x86_64`.
- `BUILD_VARIANT` is `userdebug` or `eng`.

### Build output missing expected images

The packaging script fails if no `.img` files are found. This usually means the build did not complete successfully or the product output layout changed.

Check:

- Build logs for the first real error (not the final ninja failure).
- `out/target/product/emu64x/` contents.
- Whether upstream changed the emulator product layout.

## Emulator/runtime issues

### `emulator: command not found`

Install Android SDK Emulator and add it to `PATH`.

Typical locations:

- Linux: `~/Android/Sdk/emulator/emulator`
- macOS: `~/Library/Android/sdk/emulator/emulator`
- Windows: `%LOCALAPPDATA%\Android\Sdk\emulator\emulator.exe`

### "No AVD specified"

Use `-sysdir` and `-data` (see INSTALL.md), or create an AVD. Running `emulator` without `-avd` outside an AOSP build environment usually requires explicit image paths.

### Emulator starts but shows black screen / crashes

Try:

```sh
emulator -sysdir <extracted-dir> -data ./userdata.qcow2 -no-snapshot -gpu swiftshader_indirect -memory 4096
```

Also:

- Update the Android Emulator SDK component.
- Ensure hardware acceleration is available (KVM/WHPX/HVF).
- On Linux Wayland, try running under XWayland/X11.

### Missing `kernel-ranchu` or image path errors

Ensure you extracted the full archive and are pointing `-sysdir` to the directory containing the `.img` files and `kernel-ranchu`.

### Android Studio does not recognize the system image

Custom images can be finicky in Android Studio. Verify:

- `source.properties` is present in the system image directory.
- `SystemImage.Abi=x86_64`
- `AndroidVersion.ApiLevel` matches the build.
- The directory layout matches SDK expectations.

If Studio still rejects it, use the direct `emulator -sysdir` method.

### ADB does not see the emulator

```sh
adb kill-server
adb start-server
adb devices
```

If the emulator booted but ADB is offline, wait for boot to complete and check `adb logcat`.

### APK installation fails

Check ABI and min SDK:

```sh
adb shell getprop ro.product.cpu.abi
adb shell getprop ro.build.version.sdk
```

This image is x86_64 only. ARM-only APKs will not run unless they include x86_64 support.

## Security/expectation issues

### "Is this the same as GrapheneOS on a Pixel?"

No. The emulator target is useful for app testing, but it does not provide the hardware-backed security properties of a supported Pixel device running official GrapheneOS.

### Network/update behavior

The build is configured as an emulator development image. It is not configured to use the official GrapheneOS OTA updater for Pixel devices. Do not point a custom build at the official GrapheneOS update server.
