# Vlak 3D — known follow-ups

Carried out of the task-by-task and whole-branch reviews. Nothing here blocks
play; the branch merged with 64 tests green and the 50-level fidelity gate
passing. Ordered roughly by value.

## 1. `Game` reaches into the shell layer (architectural, do this first)

`src/game/game.gd` pulls the level from `LevelsDb`/`Session`, writes progress via
`Save`, and drives scene transitions to `res://src/shell/*.tscn`. That inverts
the intended one-way direction (shell → presentation → sim) and makes `Game` a
god object: fixed-tick loop, world sync, input, pause UI, crash animation, save
persistence and scene routing in one file.

It is also the *root cause* of two other symptoms:

- **Circular static typing.** `Game` holds typed refs to `TrainView`/`Hud`, which
  hold typed refs back to `Game`. This breaks bare autoload identifiers in
  `game.gd` under the headless test bootstrap — deterministically: 17 script
  errors and 39 assertions silently skipped.
- **Two conventions for one operation.** `game.gd` therefore reaches autoloads
  via `get_node("/root/...")` helpers while `src/shell/*.gd` uses bare
  identifiers. A contributor copying the wrong one silently reintroduces the
  breakage.

**Fix:** `Game` already declares a `finished(won)` signal. Have it emit and stop
there; move save/unlock/scene-routing into a shell-owned controller. That removes
the shell dependency, the circular typing and the convention split in one change.
Prefer this over the narrower "extract a read-only context object" — that treats
the symptom.

## 2. `LevelsDb` validates document shape but not per-level shape

`src/shell/levels_db.gd` checks the parsed document is a Dictionary with a
`levels` Array, but not that each element is a Dictionary with well-formed
`walls`/`items`/`start`/`heading`/`gate`. A malformed element trips a static type
mismatch at `LevelData.from_dict` instead of setting `load_error`, so the title
screen still offers PLAY. Only reachable with a hand-corrupted `levels.json`.
`tests/test_levels_db.gd` covers the top-level cases and is the place to extend.

## 3. Pause reentrancy is guarded but not fully tested

`show_pause()` now early-returns on `_done` or an existing `_pause_overlay`, and
`_resume()` clears the reference. The regression test seeds `_pause_overlay`
directly rather than driving two real lifecycle notifications, because an
unparented `Game` cannot call `get_tree()`. The real Android double-notification
sequence (`APPLICATION_FOCUS_OUT` + `APPLICATION_PAUSED` co-firing) is unverified
off-device — worth confirming on hardware.

## 4. Rendering and perf (pull these first if the device test shows frame drops)

- `src/game/world_builder.gd` creates a fresh `BoxMesh` **and** a fresh
  `StandardMaterial3D` per wall. A ~120-wall level is ~120 unique resources,
  defeating instancing and batching. Hoisting one shared mesh + material out of
  the loop is a few lines.
- `src/game/minimap.gd` calls `queue_redraw()` every frame rather than per sim
  tick. `Game` already declares a `ticked` signal with **zero subscribers** —
  connecting the minimap to it fixes the redraw cost and gives the dead signal a
  purpose.
- `src/game/game.gd` `_sync_world` re-parses `item_%d_%d` node names back into
  `Vector2i` every tick, scanning all world children. Have `WorldBuilder.build`
  return a `{Vector2i: Node3D}` item map instead.

## 5. Input routing

Two entry points mutate the sim directly: keyboard in `game.gd` and taps in
`hud.gd`. Any new input rule has to be written twice, and `Hud` — a presentation
leaf — has unmediated write access to sim state. Add `Game.turn(dir)` and route
both through it.

## 6. Smaller items

- `src/game/world_builder.gd` attaches `gate_view.gd` via a hardcoded
  `load()` path and it has no `class_name`, so `game.gd` makes an untyped
  duck-typed `set_open()` call. Give it `class_name GateView`.
- `LevelsDb._ready()` calls `Save.setup()`, an undocumented ordering dependency
  on the autoload list in `project.godot`. Reordering those lines silently breaks
  progress. Have `Save` size itself lazily, or make the dependency explicit.
- `minimap.gd` keeps its own wall/gate palette while sourcing item colours from
  `WorldBuilder.ITEM_STYLES`. Walls are defined twice, in slightly different
  browns.
- HUD tests live in `tests/test_minimap.gd`; there is no `test_hud.gd`.
  `Minimap._draw` is untested, and `test_map_colors_defined` is close to vacuous.
- `tests/run_tests.gd` sums checks globally but never asserts a test method made
  at least one — a method that stops asserting still prints `ok`.
- `run_tests.sh` fails the run on any output containing `SCRIPT ERROR`; a test
  asserting on that literal string would false-trip it. Worth a comment warning
  future authors.
- `tools/extract_levels.py` `main()` has no CLI usage guard (bare `IndexError`).
- `src/shell/save_data.gd` `is_unlocked(0)` returns true even when `completed` is
  empty; the `i > 0` in the following return is unreachable-redundant.
- `src/game/hud.gd` `_label` uses a fixed `-220` offset with no width clamp
  ("Level 50    Items left: 34" is near that budget), and there is no safe-area
  inset handling for notched devices. The tap-feedback flash is 60px wide but the
  real turn zone is the full half-screen — the affordance misrepresents the hit
  area.
- `export_presets.cfg` hardcodes `/home/adray/.android/debug.keystore` and
  debug-signs. Fine for sideloading, not portable, and there is no release-signing
  path — this APK cannot go to Play as-is. Also `screen/orientation=0` (landscape)
  in the preset vs `window/handheld/orientation=4` (sensor landscape) in
  `project.godot`.

## Open decision for the user

`TrainView.LEAN = 0.12` gives roughly 11° of camera roll per corner. A reviewer
recommended reducing it to 0.03–0.05 for mobile motion comfort; the decision was
to keep it and judge it on a real device first. One constant, `src/game/train_view.gd`.

## Known limit of the fidelity gate (documented, not a defect)

`tests/test_solutions_replay.gd` replays all 50 of the original's own solution
macros and requires every level to complete. Verified by mutation testing: it
does **not** catch an inverted tail-exclusion rule, nor a gate that opens one item
early — the original's solutions never enter those situations. The sim unit tests
in `tests/test_sim_*.gd` are the sole guard for those rules. **Do not delete them
as "covered by the replay."**
