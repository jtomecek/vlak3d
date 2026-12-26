# Shell and save data

Covers `src/shell/`: the autoloads, title and level select screens, difficulty, overlays, and the save file.

Related: [level-data.md](level-data.md), [game-loop.md](game-loop.md), [flows/play-a-level.md](flows/play-a-level.md)

## Autoloads

Registered in `project.godot` in this order:

| Name | Script | Holds |
|---|---|---|
| `Save` | `src/shell/save_data.gd` | `completed`, `difficulty_index` |
| `LevelsDb` | `src/shell/levels_db.gd` | `levels`, `load_error`; its `_ready` calls `Save.setup(level count)` |
| `Session` | `src/shell/session.gd` | `level_index`, zero-based, not saved |

`Save` has no `_ready`. Until `LevelsDb` calls `setup`, `completed` is empty and nothing has been read from disk.

## Save file

`Save` owns `user://save.json`. Its keys, defaults and compatibility rules are in [../interfaces/files.md](../interfaces/files.md#save-file).

- `setup` reads the file; `mark_complete` and `set_difficulty` rewrite it.
- `is_unlocked`: level 1 is always open; any other level needs the one before it completed.
- A corrupt file gives fresh progress, with no message to the player.

## Difficulty

`src/shell/difficulty.gd` holds three tiers; their values and the default are in [../KNOWLEDGE.md](../KNOWLEDGE.md#configuration). The save stores the **index**. The choice applies from the next load of the game scene.

## Screens

- **Title** (`src/shell/title.gd`): PLAY and speed buttons, or only the level data error.
- **Level select** (`src/shell/level_select.gd`): sets `Session.level_index` and opens the game scene. Completed levels are tinted green.
- **Overlay** (`src/shell/overlay.gd`): `GameOverlay.make(message, actions)` builds a message with buttons. Used for pause, crash and completion.

## Traps

- **The difficulty tiers are pinned by `tests/test_difficulty.gd`**, which also ties the last tier to `TrainSim.TICK_SECONDS`. Their order is part of the save format.
- **`LevelsDb` depends on `Save` being an autoload**, because its `_ready` looks it up by path. The order of the two does not matter: with them swapped, a saved game still loaded (verified 2026-12-26 via a headless run on Godot 4.7.1). Item 6 of `docs/superpowers/vlak3d-followups.md` says otherwise.
- **The write is not atomic.** `_persist` truncates the file and then writes, so a crash in between can leave a corrupt save, which loads as fresh progress.
- **Fewer levels means lost progress.** `setup` cuts `completed` to the level count, and the next write stores the shorter list.
- **Android Back must be handled per screen**, because `project.godot` sets `quit_on_go_back=false`. Level select and `Game` handle it; the title screen does not, so Back does nothing there.
- **Keep buttons away from screen edges.** Android's edge gestures swallow taps there; level select insets its Back button with `_safe_top_left`.
