#!/usr/bin/env bash
# Sourced by run-all.sh, run-one.sh and import.sh (A10 run 5, Claude). Points APPDATA, and so Godot's
# user:// on Windows, at ../scratch-home next to the repository, and remembers the real user data
# folder in REAL_APPDATA so a test can check (read-only) that it was not touched. Verified on Windows 11:
# evidence/a10-run5/appdata-override-check.md. The value must be a Windows path (pwd -W).
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
mkdir -p "$repo_root/../scratch-home"
if [ -z "$REAL_APPDATA" ]; then export REAL_APPDATA="$APPDATA"; fi
export APPDATA="$(cd "$repo_root/../scratch-home" && pwd -W)"
