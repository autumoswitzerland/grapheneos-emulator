# Security Notes

## Scope

This project builds **unofficial community** GrapheneOS emulator images from official GrapheneOS source code. It is intended for development and app compatibility testing.

It is **not** an official GrapheneOS release and must not be represented as one.

## What this project does

- Downloads source code from official GrapheneOS repositories (`https://github.com/GrapheneOS/...`).
- Builds the official emulator target (`sdk_phone64_x86_64`).
- Packages resulting artifacts.
- Publishes SHA-256 checksums and a JSON build manifest.

## Integrity measures

- **Pinned source refs:** Builds should use pinned manifest tags (`refs/tags/...`) for reproducibility.
- **Manifest commit recorded:** The build manifest records the GrapheneOS manifest commit used.
- **Checksums:** SHA-256 checksums are generated for release archives.
- **Build manifest:** `build-manifest.json` records target, variant, ref, commit, and artifact hashes.
- **No bundled secrets:** Workflows do not require repository secrets for building.
- **Least-privilege workflows:** Build jobs use read-only `contents` permission; release publishing is isolated to a job/workflow with `contents: write`.
- **No untrusted PR release path:** Release publishing is not triggered from untrusted pull request code.

## Limitations

### Not an official GrapheneOS release

Official GrapheneOS releases are built and signed by the GrapheneOS project. Community builds produced by this project:

- are built by third-party CI infrastructure;
- are not signed with official GrapheneOS release keys;
- may differ in build environment/tooling details;
- should be treated as untrusted until you verify the source ref and checksums.

### Emulator security limitations

GrapheneOS emulator images do **not** provide the same security properties as supported Pixel devices. Missing/limited properties include:

- hardware-backed keystore and security chip protections
- verified boot on real hardware
- hardware attestation guarantees
- device-specific firmware/hardware security features
- full GrapheneOS production device hardening surface

Use emulator builds for app testing and development, not as a security assurance target.

### Supply chain considerations

Trust depends on:

- the GitHub repository and workflow definitions
- GitHub Actions runner infrastructure
- Ubuntu package mirrors and AOSP/GrapheneOS dependencies
- the upstream GrapheneOS source ref selected

Review the workflow and scripts before using produced images.

## Reporting issues

For issues in this build automation repository, open an issue in this repository.

For GrapheneOS OS vulnerabilities or upstream security issues, follow GrapheneOS's official security reporting channels.
