#!/usr/bin/env python3
"""Generate a JSON build manifest for a GrapheneOS emulator build."""

from __future__ import annotations

import datetime as dt
import glob
import hashlib
import json
import os
from pathlib import Path


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def read_prop(path: Path, key: str) -> str | None:
    if not path.exists():
        return None
    prefix = key + "="
    with path.open("r", encoding="utf-8", errors="replace") as f:
        for line in f:
            line = line.strip()
            if line.startswith(prefix):
                return line[len(prefix):]
    return None


def main() -> int:
    workspace = Path(os.environ.get("WORKSPACE", os.getcwd()))
    dist_dir = Path(os.environ.get("DIST_DIR", str(workspace / "dist")))
    artifact_name_path = dist_dir / "artifact-name.txt"
    if not artifact_name_path.exists():
        raise SystemExit(f"Missing {artifact_name_path}; run package.sh first")
    artifact_name = artifact_name_path.read_text(encoding="utf-8").strip()
    stage_dir = dist_dir / artifact_name

    build_prop = stage_dir / "build.prop"
    source_path = Path(os.environ.get("SOURCE_PATH", ""))
    manifest_rev = os.environ.get("SOURCE_MANIFEST_REV", "unknown")

    # Try to read manifest git revision directly if env is missing.
    if manifest_rev == "unknown" and source_path:
        manifests_git = source_path / ".repo" / "manifests"
        if manifests_git.exists():
            try:
                import subprocess

                manifest_rev = subprocess.check_output(
                    ["git", "-C", str(manifests_git), "rev-parse", "HEAD"],
                    text=True,
                ).strip()
            except Exception:
                pass

    files = []
    for p in sorted(stage_dir.iterdir()):
        if p.is_file():
            files.append(
                {
                    "name": p.name,
                    "size_bytes": p.stat().st_size,
                    "sha256": sha256(p),
                }
            )

    archives = []
    for ext in ("tar.zst", "zip"):
        p = dist_dir / f"{artifact_name}.{ext}"
        if p.exists():
            archives.append(
                {
                    "name": p.name,
                    "size_bytes": p.stat().st_size,
                    "sha256": sha256(p),
                }
            )

    manifest = {
        "schema_version": 1,
        "project": "grapheneos-emulator",
        "build_type": "community-unofficial",
        "built_at_utc": os.environ.get("BUILD_DATE_UTC")
        or dt.datetime.now(dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
        "grapheneos": {
            "manifest_url": os.environ.get(
                "GRAPHENEOS_MANIFEST_URL",
                "https://github.com/GrapheneOS/platform_manifest.git",
            ),
            "ref": os.environ.get("GRAPHENEOS_REF", "unknown"),
            "manifest_commit": manifest_rev,
        },
        "build": {
            "target": os.environ.get("BUILD_TARGET", "sdk_phone64_x86_64"),
            "device": os.environ.get("DEVICE_NAME", "emu64x"),
            "variant": os.environ.get("BUILD_VARIANT", "unknown"),
            "release": os.environ.get("BUILD_RELEASE", "cur"),
            "jobs": os.environ.get("BUILD_JOBS", "unknown"),
        },
        "android": {
            "build_id": read_prop(build_prop, "ro.build.id"),
            "build_display_id": read_prop(build_prop, "ro.build.display.id"),
            "build_version_release": read_prop(build_prop, "ro.build.version.release"),
            "build_version_sdk": read_prop(build_prop, "ro.build.version.sdk"),
            "build_fingerprint": read_prop(build_prop, "ro.build.fingerprint"),
            "build_date_utc": read_prop(build_prop, "ro.build.date.utc"),
        },
        "artifacts": {
            "name": artifact_name,
            "archives": archives,
            "files": files,
        },
        "notes": [
            "Unofficial community build. Not an official GrapheneOS release.",
            "Emulator images lack hardware-backed security features of Pixel devices.",
        ],
    }

    out_path = dist_dir / "build-manifest.json"
    out_path.write_text(json.dumps(manifest, indent=2, sort_keys=False) + "\n", encoding="utf-8")
    print(f"Wrote {out_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
