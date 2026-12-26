# Game loop

Covers `src/game/game.gd` (`Game`): tick timing and countdown; and `src/shell/level_screen.gd` (`LevelScreen`): pause and what happens when a level ends.

Related: [simulation.md](simulation.md), [world-and-train.md](world-and-train.md), [hud-and-input.md](hud-and-input.md), [audio.md](audio.md), [shell-and-save.md](shell-and-save.md), [flows/play-a-level.md](flows/play-a-level.md)

`LevelScreen` is the root of `src/shell/level_screen.tscn`. Its `_start` creates a `Game`, gives it the level number, speed and level, and listens to `finished` and `pause_requested`. `Game` owns the `TrainSim` and creates the world, train view, HUD and sound in code. It knows nothing about the shell.

## Timing

| Name | Value | Role |
|---|---|---|
| `tick_seconds` | Set by `LevelScreen` from the chosen difficulty | Seconds per cell |
| `START_DELAY` | `COUNTDOWN_STEPS` x `COUNTDOWN_STEP_SECONDS` | Countdown, independent of difficulty |
| `_accum` | Starts at `-START_DELAY` | Accumulated time; the first tick fires at `START_DELAY + tick_seconds` |
| `tick_alpha` | 0 to 1 | Progress through the current tick; the train view interpolates with it |
| `prev_segments`, `prev_heading` | Snapshot before each tick | The interpolation starting point |

`_process` limits the backlog to three ticks per frame, so a long stall cannot run many ticks without input. The added `0.000001` stops float rounding from losing the third tick.

`countdown_number` only reads `_accum`. Turns are already accepted during the countdown and wait in the queue.

## One step

`Game::_step` takes the snapshot, calls `sim.tick()`, updates item and gate visibility in `_sync_world`, emits `ticked`, and plays a pickup sound if the item count fell. When the phase is no longer `RUNNING` it sets `_done` and emits `finished(won)` once. On a win it also sets `tick_alpha` to 1, so the train settles on the gate cell.

## Pause

`LevelScreen::_notification` calls `show_pause` on app pause, focus loss (application or window) and Android Back; the HUD button reaches it through `pause_requested`. `show_pause` does nothing when the level is over. It pauses the tree and shows an overlay that `_start` built hidden; `_resume` hides it again. The overlay runs with `PROCESS_MODE_ALWAYS`, because the rest of the tree is paused.

## Level end

`LevelScreen::_on_finished` saves a win at once. `_show_result_after_pause` then shakes the cab on a crash, waits `RESULT_DELAY` (0.8 s) and adds a `GameOverlay`. Restart and Next level reload the scene; they do not call `start_level` again.

## Traps

- **Never create the pause overlay inside `show_pause`.** The engine reports lost focus and Back through `propagate_notification`, and a node refuses `add_child` while that runs. Version 1.0.0 did this, so the game paused with no overlay and could not be resumed.
- **Keep the `is_over` guard in `show_pause`.** Without it, the finish overlay appears in a paused tree with dead buttons.
- **Unpause before leaving the scene.** `_to_level_select` does it before changing scene.
- **Save before the 0.8 s wait.** Anything after it is lost if the app closes in that gap.
- **Back does nothing once the level is over**, because `show_pause` returns early on `is_over`.
- **Keep the autoload lookups in `LevelScreen`** (`_session`, `_levels_db`, `_save`). They use `get_node("/root/...")`, and the tests override them.
- **Tests call `start_level` without a live tree.** Anything that needs the tree belongs in `LevelScreen`, or in a method it calls, such as `Game::shake`. `start_level` must also stay safe to call twice.
- **`_sync_world` finds items by node name** (`item_<x>_<y>`) and the gate by the name `gate`. Renaming them in `WorldBuilder` breaks it.
