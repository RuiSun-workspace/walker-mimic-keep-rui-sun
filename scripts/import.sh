#!/usr/bin/env bash
# scripts/import.sh [log-file]: imports the game (godot/) and both A9 teaching projects (teach/solution,
# teach/starter) headless, with the scratch user:// folder. Run once per fresh clone before any test.
# A10 run 9: the clean-clone rehearsal showed the teach/ checks fail with "Could not find base class" until their
# projects are imported (their class cache lives in the git-ignored .godot/ folders).
source "$(dirname "$0")/scratch-env.sh"
run() {
	godot --headless --path godot --import
	godot --headless --path teach/solution --import
	godot --headless --path teach/starter --import
}
if [ -n "$1" ]; then run > "$1" 2>&1; else run; fi
