# Vlak 3D: system map

What the project is and how it fits together from the outside.

## What it is

Vlak 3D is an offline, single-player, first-person remake of the 1993 DOS puzzle game *Vlak*,
built in Godot 4.7 with GDScript. The player steers a train that never stops through a 20 x 12
grid; each collected item adds a wagon, and collecting the last item opens the exit gate.
Hitting a wall, the closed gate or the train itself ends the attempt. All 50 original levels
ship with it. The target is Android; an iOS export preset exists but is not complete.

Main entities:

| Entity | Where | What it is |
|---|---|---|
| Level | `src/sim/level_data.gd::LevelData` | Walls, items (letters A-S), start, heading, gate, original solution and password |
| Train run | `src/sim/train_sim.gd::TrainSim` | One attempt at a level, advanced by `tick()`; `RUNNING`, `CRASHED` or `COMPLETE` |
| Progress | `src/shell/save_data.gd` | Which levels are complete, and the chosen speed; completing a level unlocks the next |
| Speed tier | `src/shell/difficulty.gd::Difficulty` | How many seconds one tick takes |

## Repositories and components

One repository, one deployable: the game. There is no server, and no CI workflow in the repo.

| Part | Directory | How it starts |
|---|---|---|
| Game | `src/`, `assets/`, `data/` | `project.godot` sets the main scene to `src/shell/title.tscn` and autoloads `Save`, `LevelsDb`, `Session`, in that order |
| Level extractor | `tools/extract_levels.py` | By hand; turns the original `VLAK.SCN` into `data/levels.json` |
| Sprite extractor | `tools/extract_sprites.py` | By hand; turns the original `VLAK.PNG` into `assets/items/`, `assets/train/` and the icons. Needs Pillow, which no requirements file declares |
| Test suite | `tests/` | `run_tests.sh` |

Inside the game, `src/sim/` holds the rules, `src/game/` the 3D view, HUD and sound, and
`src/shell/` the menus, saves and autoloads. The screens run title -> level select -> game.
The README calls the layering strictly one-way, but the code does not hold to it; see
[ARCHITECTURE.md](ARCHITECTURE.md#layers-as-they-are-today).

The original game files are not in the repo. The [README](../../README.md) says how to fetch
them into the gitignored `tools/original/`.

## Storage

No database and no cache. Two JSON files, described key by key in
[interfaces/files.md](interfaces/files.md):

| File | Access | Content |
|---|---|---|
| `data/levels.json` | Read at start by `src/shell/levels_db.gd::load_levels` | All 50 levels. Generated: change the extractor, not the file. |
| `user://save.json` | Read and written by `src/shell/save_data.gd` | Completed levels and the chosen speed. Lives in Godot's per-user data directory on the device; a missing or corrupt file means a fresh start |

## Inbound

Nothing calls in over a network. The inputs are:

| Input | Handled in |
|---|---|
| Tap on the left or right half of the screen; pause button | `src/game/hud.gd::_on_touch`, `src/game/hud.gd::setup` |
| Arrow keys, or A and D | `src/game/game.gd::_unhandled_input` |
| Android Back, loss of focus, app paused | `src/game/game.gd::_notification` (pauses); `src/shell/level_select.gd::_notification` (Back returns to the title) |

Back never quits the app by itself; see
[shell-and-save.md](internals/shell-and-save.md#traps).

## Outbound

The game calls no external service: `src/` contains no HTTP, socket, analytics or ad code.
The exported APK requests no Android permissions, so it has no `INTERNET` permission either
(verified 2026-12-26 via `aapt dump permissions` on the local `build/vlak3d.apk`).

## Hosting and schedules

Nothing is hosted and nothing runs on a timer. Releases are exported by hand; the steps, the
signing key and the store assets are in [RELEASE.md](../../RELEASE.md). Presets in
`export_presets.cfg`:

| Preset | Output | State |
|---|---|---|
| `Android` | `build/vlak3d.apk` | For sideloading; the documented command makes a debug-signed build |
| `Android AAB` | `build/vlak3d.aab` (RELEASE.md writes `build/vlak3d-release.aab`) | For Google Play; Gradle build, needs the gitignored `android/` template |
| `iOS` | `build/ios/vlak3d.xcodeproj` | `application/app_store_team_id` is empty, and RELEASE.md says the export fails without it. The `.ipa` must be built on macOS |

Both Android presets build `arm64-v8a` and `x86_64`, under the ID `cz.tomecek.vlak3d`.

- **Store status:** RELEASE.md records that Google Play rejected a first, debug-signed upload.
  Whether a later one was accepted is unverified.
  <!-- unconfirmed: whether the app is live on Google Play; the repo has no record of it -->
- **Old local builds contain store files:** the APK and release AAB in `build/` predate the
  `build/*` export filter and hold `build/store/` import files and store-listing translations
  (verified 2026-12-26 via `unzip -l`). Export again before uploading.
- **Version code:** the Android presets set no version. The local APK has `versionCode` 1 and
  `versionName` 1.0.0 (verified 2026-12-26 via `aapt dump badging`).

## Configuration

There are no feature flags, and the game reads no environment variables. The settings that
change behaviour:

| Setting | Where | Default |
|---|---|---|
| Speed tier, chosen on the title screen | `src/shell/difficulty.gd::TIERS`, `DEFAULT_INDEX` | Normal, 0.20 s per cell (Relaxed 0.28, Original 0.165) |
| Countdown before a level | `src/game/game.gd::COUNTDOWN_STEPS`, `COUNTDOWN_STEP_SECONDS` | 3 steps of 0.6 s |
| Renderer | `project.godot`, `[rendering]` | `mobile` on desktop, `gl_compatibility` on all mobile platforms, iOS included |
| Release signing | `GODOT_ANDROID_KEYSTORE_RELEASE_*` environment variables, read by Godot at export | Unset; see [RELEASE.md](../../RELEASE.md) |

## Dev setup and tests

Needs `godot` 4.7 or newer on the `PATH`. Android exports also need the Android SDK and Godot's
export templates.

```bash
./run_tests.sh     # the whole suite, headless; must exit 0
godot --path .     # run the game
```

Always test through `run_tests.sh`; why, and how it fails, is in
[jobs.md](interfaces/jobs.md#tests). What the suite can and cannot prove is in
[test-harness.md](internals/test-harness.md).
