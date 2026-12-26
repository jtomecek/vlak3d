# Commands

Every command a person or an agent runs against this repo. All are run by hand from a
shell: the repo holds no CI workflow, cron file or worker.

| Command | What it does | Writes | Fails when |
|---|---|---|---|
| `./run_tests.sh` | Editor scan to build the class cache, then the headless suite `tests/run_tests.gd` | `.godot/`; `.import` files for new images; `user://test_*.json` | The scan fails, a check fails, a test file does not load or has no `test_*` method, or the output contains `SCRIPT ERROR` or `Failed to load script` |
| `godot --path .` | Runs the game from the main scene `src/shell/title.tscn` | The player's save, see [files.md](files.md#save-file) | - |
| `python3 tools/extract_levels.py <VLAK.SCN> <out.json>` | Rebuilds `data/levels.json` from the 1993 scene file | The output file, overwritten | The input breaks a rule in [files.md](files.md#original-game-files) |
| `python3 tools/extract_sprites.py <VLAK.PNG> <assets dir>` | Cuts 19 item and 4 locomotive sprites, builds 4 icons. Needs Pillow | PNGs under the directory, overwritten | The sheet is not palettised or not 320x200, or a sprite cell is empty |
| `godot --headless --path . --export-debug "Android" build/vlak3d.apk` | Debug-signed APK for sideloading | `build/` | - |
| `godot --headless --path . --export-release "Android AAB" build/vlak3d-release.aab` | Release bundle for Google Play | `build/` | - |
| `godot --headless --path . --export-release "iOS" build/ios/vlak3d.xcodeproj` | Xcode project only; the build itself happens on a Mac | `build/ios/` | The Team ID in the preset is empty, as it is in the repo |

## Tests

- Use `run_tests.sh`, not `godot -s tests/run_tests.gd`. The wrapper builds the class
  cache a fresh clone lacks, and it catches runtime script errors that the runner itself
  would report as `ok` (`run_tests.sh:4`).
- There are no arguments and no filter: every `tests/test_*.gd` runs, except the two
  helpers in `tests/run_tests.gd:4`.
- Exit code 0 means pass.

## Extractors

- Neither script has a dry run or an argument check: missing arguments end in an
  `IndexError`.
- `extract_levels.py` checks everything before it opens the output, so a rejected input
  leaves the old file intact. `extract_sprites.py` saves as it goes, so a failure can leave
  a mix of new and old PNGs.
- The original game is not in the repo (`tools/original/` is gitignored). [README.md](../../../README.md)
  has the download steps.
- After `extract_levels.py`, run `./run_tests.sh`: it validates all 50 levels and replays
  their solutions.

## Exports

Presets are in `export_presets.cfg`. The names in quotes above are the preset names and
must match exactly. Signing, environment variables, bundle verification and the Mac steps
are in [RELEASE.md](../../../RELEASE.md).

The state of each preset, its default output and the version code are in
[KNOWLEDGE.md](../KNOWLEDGE.md#hosting-and-schedules).

- An output path on the command line replaces the preset's default.
- Changing a preset, or keeping files out of the app:
  [change-export-presets.md](../howto/change-export-presets.md).
