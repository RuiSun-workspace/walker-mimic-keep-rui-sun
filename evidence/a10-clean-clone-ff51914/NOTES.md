# Clean clone of ff51914 (documents after the freeze), 2026-12-20 22:33-23:01

- Cloned the local repository at `ff51914` into an empty folder (`../a10-clean-ff51914`); game source equals `d356dd0`
  (`git diff --stat d356dd0 ff51914 -- godot/ scripts/ teach/` lists nothing).
- `./scripts/import.sh`: exit 0, no ERROR line (`import.log`).
- `git status --short` after the import: empty (`git-status-after-import.txt`).
- `./scripts/run-all.sh`: exit 0; 99 rows, "not as expected: 0", including teach/solution and teach/starter
  (`run-all.txt`). The run rewrites the tracked logs under `logs/`, as every run does.
- Not shown here: a clone from GitHub. Commits after `ff51914` change documents and evidence only.
