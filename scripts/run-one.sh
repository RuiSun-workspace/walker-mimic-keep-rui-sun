#!/usr/bin/env bash
# scripts/run-one.sh <test-file.gd> <fps|realtime> [timeout-seconds]
# One test through scripts/run-test.sh (unchanged), with the scratch user:// folder of scratch-env.sh.
# Use this, not run-test.sh directly, for every single rerun (A10 run 5).
source "$(dirname "$0")/scratch-env.sh"
exec "$(dirname "$0")/run-test.sh" "$@"
