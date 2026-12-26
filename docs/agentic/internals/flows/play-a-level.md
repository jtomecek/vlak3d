# Flow: play a level

Covers the path from app start to a finished level and saved progress.

Related: [steer-and-tick.md](steer-and-tick.md), [../shell-and-save.md](../shell-and-save.md), [../game-loop.md](../game-loop.md), [../level-data.md](../level-data.md)

1. **Start.** `src/shell/levels_db.gd::_ready` loads and validates `data/levels.json`, then calls `Save.setup`, which reads `user://save.json`.
2. **Title.** `src/shell/title.gd::_ready` offers PLAY, which opens `src/shell/level_select.tscn`.
3. **Level select.** `src/shell/level_select.gd::_ready` enables buttons with `Save.is_unlocked`. A press sets `Session.level_index` and opens `src/shell/level_screen.tscn`.
4. **Level screen.** `src/shell/level_screen.gd::_start` reads the level and speed from the autoloads, creates the `Game`, connects its signals and calls `start_level`.
5. **Level setup.** `Game::start_level` loads the sim and creates the world (`WorldBuilder::build`), `TrainView`, `Hud` and `Sfx`. The countdown begins.
6. **Play.** Ticks run until the sim crashes or completes; see [steer-and-tick.md](steer-and-tick.md).
7. **End.** `Game::_step` emits `finished(won)`. On a win, `LevelScreen::_on_finished` calls `src/shell/save_data.gd::mark_complete`, which writes the save at once. `LevelScreen::_show_result_after_pause` then waits 0.8 s and adds an overlay.
   - **Won:** the overlay offers Next level (except after the last) and Level select.
   - **Crashed:** the overlay offers Restart and Level select. Nothing is saved.
8. **Next level or Restart.** Next level increments `Session.level_index`; both reload the scene, which returns to step 4.

## On failure

| Failure | Result |
|---|---|
| Level file missing or a level invalid | `load_error` is set, `Save.setup` is skipped, and the title shows the error without PLAY |
| Save missing or corrupt | Fresh progress, no message |
| Save cannot be written | `push_error` only. Progress lasts until the app closes; the player is not told |
| App loses focus or Back is pressed during play | Pause overlay. The level continues only on Resume |
| App is killed during a level | The level is lost; only completed levels are saved |
