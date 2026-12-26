# Game loop

Covers `src/game/game.gd` (`Game`): tick timing, countdown, pause, and what happens when a level ends.

Related: [simulation.md](simulation.md), [world-and-train.md](world-and-train.md), [hud-and-input.md](hud-and-input.md), [audio.md](audio.md), [shell-and-save.md](shell-and-save.md), [flows/play-a-level.md](flows/play-a-level.md)

`Game` is the root of `src/game/game.tscn`. It owns the `TrainSim` and creates the world, train view, HUD and sound in code. It also reads and writes shell state (`Session`, `LevelsDb`, `Save`) and changes scenes, which breaks the intended layering; see [../ARCHITECTURE.md](../ARCHITECTURE.md#layers-as-they-are-today).

## Timing

| Name | Value | Role |
|---|---|---|
| `tick_seconds` | From the chosen difficulty | Seconds per cell; read once in `_ready` |
| `START_DELAY` | `COUNTDOWN_STEPS` x `COUNTDOWN_STEP_SECONDS` | Countdown, independent of difficulty |
| `_accum` | Starts at `-START_DELAY` | Accumulated time; the first tick fires at `START_DELAY + tick_seconds` |
| `tick_alpha` | 0 to 1 | Progress through the current tick; the train view interpolates with it |
| `prev_segments`, `prev_heading` | Snapshot before each tick | The interpolation starting point |

`_process` limits the backlog to three ticks per frame, so a long stall cannot run many ticks without input. The added `0.000001` stops float rounding from losing the third tick.

`countdown_number` only reads `_accum`. Turns are already accepted during the countdown and wait in the queue.

## One step

`Game::_step` takes the snapshot, calls `sim.tick()`, updates item and gate visibility in `_sync_world`, emits `ticked`, and plays a pickup sound if the item count fell. When the phase is no longer `RUNNING` it sets `_done` and emits `finished(won)` once. On a win it also sets `tick_alpha` to 1, so the train settles on the gate cell.

## Pause

`_notification` calls `show_pause` on app pause, focus loss (application or window) and Android Back. `show_pause` does nothing when the level is over or a pause overlay exists. The overlay runs with `PROCESS_MODE_ALWAYS`, because the rest of the tree is paused.

## Level end

`_ready` connects two handlers to `finished`. `_record_result` saves a win at once. `_on_finished` shakes the train view on a crash, waits 0.8 s, then adds a `GameOverlay`. Restart and Next level reload the scene; they do not call `start_level` again.

## Traps

- **Keep both guards in `show_pause`.** Without `_done`, the finish overlay appears in a paused tree with dead buttons. Without the `_pause_overlay` check, Android's paired notifications stack two overlays. `_resume` must keep setting `_pause_overlay` to `null`, or pause works only once.
- **Unpause before leaving the scene.** The Level select button in the pause overlay sets `paused = false` before changing scene.
- **Keep the save out of `_on_finished`.** Anything after its 0.8 s wait is lost if the app closes in that gap.
- **Back does nothing once the level is over**, because `show_pause` returns early on `_done`.
- **Use `get_node("/root/...")` for autoloads in this file**, through `_session`, `_levels_db` and `_save`. `Game`, `TrainView` and `Hud` refer to each other's types, and bare autoload names then fail to resolve in the headless tests. The shell screens (`title.gd`, `level_select.gd`) do use bare names; do not copy that here.
- **Tests call `start_level` without `_ready`.** Anything that needs autoloads or a live tree belongs in `_ready`. `start_level` must also stay safe to call twice.
- **`_sync_world` finds items by node name** (`item_<x>_<y>`) and the gate by the name `gate`. Renaming them in `WorldBuilder` breaks it.
