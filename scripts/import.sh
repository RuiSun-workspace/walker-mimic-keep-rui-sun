#!/usr/bin/env bash
# scripts/import.sh [log-file]: godot --headless --path godot --import with the scratch user:// folder.
source "$(dirname "$0")/scratch-env.sh"
if [ -n "$1" ]; then godot --headless --path godot --import > "$1" 2>&1; else godot --headless --path godot --import; fi
