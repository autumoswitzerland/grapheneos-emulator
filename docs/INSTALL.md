# Install and Run

This guide explains how to run a GrapheneOS Emulator build produced by this project.

> **Unofficial community build.** Not an official GrapheneOS release. Emulator images are for development/testing only.

## Prerequisites

### Host requirements

- Linux, macOS, or Windows x86_64 host with hardware virtualization
- Android Emulator (from Android SDK)
- Android SDK Platform-Tools (`adb`)
- At least 8 GB RAM available for the emulator (more recommended)
- Hardware acceleration:
  - Linux: KVM (`/dev/kvm` accessible)
  - macOS: Hypervisor Framework
  - Windows: WHPX / AEHD (per Android Emulator docs)

### Install Android SDK components

Using Android Studio:

1. Install [Android Studio](https://developer.android.com/studio).
2. Open **SDK Manager**.
3. Install:
   - **Android SDK Platform-Tools**
   - **Android Emulator**
   - An Android SDK platform matching the build's API level (optional but useful)

Using command-line tools (`sdkmanager`):

```sh
sdkmanager "platform-tools" "emulator"
```

Make sure `emulator` and `adb` are on your `PATH`.

## Download and verify

1. Download the release archive (`.zip` or `.tar.zst`), `SHA256SUMS.txt`, and `build-manifest.json`.
2. Verify checksums:

```sh
sha256sum -c SHA256SUMS.txt
```

3. Extract the archive:

```sh
# Linux/macOS
mkdir -p ~/grapheneos-emulator
tar --zstd -xf grapheneos-emulator-sdk_phone64_x86_64-userdebug-YYYY.MM.DD.tar.zst -C ~/grapheneos-emulator

# Windows (PowerShell)
Expand-Archive .\grapheneos-emulator-sdk_phone64_x86_64-userdebug-YYYY.MM.DD.zip -DestinationPath $HOME\grapheneos-emulator
```

The extracted directory contains emulator images (`*.img`), `kernel-ranchu`, `build.prop`, and metadata files.

## Option A: Run directly with the Android Emulator (recommended)

This method uses the SDK emulator binary but points it at the extracted GrapheneOS image directory.

Linux/macOS:

```sh
SYSIMG="$HOME/grapheneos-emulator/grapheneos-emulator-sdk_phone64_x86_64-userdebug-YYYY.MM.DD"
DATA="$HOME/grapheneos-emulator/grapheneos-userdata.qcow2"

emulator \
  -sysdir "$SYSIMG" \
  -data "$DATA" \
  -no-snapshot \
  -memory 4096 \
  -gpu auto
```

Windows (PowerShell):

```powershell
$SysImg = "$HOME\grapheneos-emulator\grapheneos-emulator-sdk_phone64_x86_64-userdebug-YYYY.MM.DD"
$Data = "$HOME\grapheneos-emulator\grapheneos-userdata.qcow2"

emulator `
  -sysdir $SysImg `
  -data $Data `
  -no-snapshot `
  -memory 4096 `
  -gpu auto
```

Notes:

- The first boot can take several minutes.
- `-no-snapshot` is recommended for first boot troubleshooting.
- If your emulator binary is old, update the Android Emulator SDK component.
- On Wayland Linux hosts, the AOSP emulator binary may have compatibility issues; X11/XWayland may work better.

## Option B: Create an AVD for Android Studio

Android Studio expects system images in a specific SDK layout. Because this is an unofficial custom image, manual setup may be required.

1. Locate your Android SDK directory (Android Studio > SDK Manager shows the path). Common defaults:
   - Linux: `~/Android/Sdk`
   - macOS: `~/Library/Android/sdk`
   - Windows: `%LOCALAPPDATA%\Android\Sdk`

2. Create a system image directory:

```sh
SDK="$HOME/Android/Sdk"
DEST="$SDK/system-images/grapheneos-sdk_phone64_x86_64/grapheneos/x86_64"
mkdir -p "$DEST"
```

3. Copy the extracted image contents into `DEST` (the files like `system.img`, `vendor.img`, `kernel-ranchu`, `source.properties`, etc. should be directly inside `x86_64/`).

4. Ensure `source.properties` exists in `DEST`. The package includes one when possible. If Android Studio does not recognize the image, adjust `source.properties` fields (especially `AndroidVersion.ApiLevel`, `SystemImage.Abi=x86_64`, and `SystemImage.TagId`) to match your installed SDK platform.

5. Create an AVD:

```sh
avdmanager create avd -n GrapheneOS-Emu -k "system-images;grapheneos-sdk_phone64_x86_64;grapheneos;x86_64" -d pixel_6
```

If `avdmanager` does not list the custom package, use Option A or create the AVD with Android Studio using a standard system image, then edit the AVD's `config.ini` to point `image.sysdir.1` to the extracted directory.

## Option C: Run from a local GrapheneOS build

If you built GrapheneOS locally (see [BUILD.md](BUILD.md)), run from the source tree after `lunch`:

```sh
source build/envsetup.sh
lunch sdk_phone64_x86_64-cur-userdebug
emulator
```

## Using ADB

After the emulator boots:

```sh
adb devices
adb shell getprop ro.build.fingerprint
adb shell getprop ro.product.model
```

The emulator usually appears as `emulator-5554`.

## Installing APKs

```sh
adb install path/to/app.apk
```

For split APKs:

```sh
adb install-multiple base.apk split_config.en.apk split_config.x86_64.apk
```

To uninstall:

```sh
adb uninstall com.example.app
```

## Troubleshooting

See [docs/TROUBLESHOOTING.md](TROUBLESHOOTING.md).
