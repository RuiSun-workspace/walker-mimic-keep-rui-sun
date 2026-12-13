#!/usr/bin/env bash
# scripts/make-tryout-package.sh <output-folder>
# Builds the A9 tryout package from the COMMITTED state of HEAD (git archive, so uncommitted edits and
# Godot caches never leak in). It holds only what a tryout participant may see:
#   teach/starter/, teach/TUTORIAL.md, teach/DEBUGGING.md, teach/LICENSE.md, scripts/run-test.sh,
#   the participant brief as README-TRYOUT.md, and the self-filled record form as TRYOUT-RECORD.md.
# It never contains teach/solution/ (the answers) or the game. Run from the repository root.
set -euo pipefail
out="${1:?usage: scripts/make-tryout-package.sh <output-folder>}"
if [ -e "$out" ]; then echo "refusing: $out already exists" >&2; exit 1; fi
mkdir -p "$out"
git archive HEAD teach/starter teach/TUTORIAL.md teach/DEBUGGING.md teach/LICENSE.md scripts/run-test.sh \
	| tar -x -C "$out"
git show HEAD:evidence/a9-human/tryout-participant-brief.md > "$out/README-TRYOUT.md"
git show HEAD:evidence/a9-human/tryout-record-zh.md > "$out/TRYOUT-RECORD.md"
printf 'Tryout package built from commit %s on %s\n' "$(git rev-parse --short HEAD)" "$(date +%F)" > "$out/VERSION.txt"
if [ -e "$out/teach/solution" ]; then echo "ERROR: solution leaked into the package" >&2; exit 1; fi
echo "built $out from $(git rev-parse --short HEAD):"
find "$out" -type f | sed "s#^$out/##" | sort
