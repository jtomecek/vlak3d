# Building blocks

What to reuse instead of writing a second copy. Layers and hard rules are in
[ARCHITECTURE.md](ARCHITECTURE.md).

## Simulation

- **`TrainSim`** (`src/sim/train_sim.gd`): run a level without any rendering, using `load_level()`, `queue_turn()` and `tick()`; read `phase`, `segments`, `segment_items` and `gate_open`.
- **`TrainSim.rotated`** (`src/sim/train_sim.gd`): turn a grid direction left or right.
- **`LevelData.from_dict` and `validate`** (`src/sim/level_data.gd`): parse one level and get an error string, empty when it is valid. `WIDTH` and `HEIGHT` are the grid size.

## Game view

- **`WorldBuilder.cell_center`** (`src/game/world_builder.gd`): convert a grid cell to a world position.
- **`WorldBuilder.make_item_sprite`** (`src/game/world_builder.gd`): show an item letter as a billboard, in the corridor or on a wagon; shares its mesh and material.
- **`WorldBuilder.ITEM_STYLES`** (`src/game/world_builder.gd`): the colour of each item letter, used by the minimap.
- **`WorldBuilder._colored`** (`src/game/world_builder.gd`): wrap a mesh in a new plain-coloured material; use for one-off scenery.
- **`TrainView._material`, `_add_box`, `_add_wheel`** (`src/game/train_view.gd`): build train parts from shared unit meshes and materials. The material cache looks up by `key` alone, so a new colour needs a new key.
- **`TrainView.yaw_for`** (`src/game/train_view.gd`): convert a grid heading to a rotation; forward is -Z.
- **`TrainView._set_layer_recursive`** (`src/game/train_view.gd`): move a whole assembly to one visual layer, so a camera can hide it.
- **`Game.ticked`, `Game.finished` and `Game.pause_requested`** (`src/game/game.gd`): signals for reacting to each tick, the end of a level, or the pause button.
- **`Game.countdown_number`** (`src/game/game.gd`): the 3-2-1 number before the start, 0 once it is over.

## HUD and input

- **`Hud.accepts_tap`** (`src/game/hud.gd`): decide whether an input event counts as one tap.
- **`Hud.tap_is_dead`** (`src/game/hud.gd`): test whether a tap falls on a button or in the margin around it.
- **`Hud._safe_pause_offset`** (`src/game/hud.gd`): place a top-right control clear of the notch.
- **`_safe_top_left`** (`src/shell/level_select.gd`): the same job for a top-left control.
- **`Minimap.map_color`** (`src/game/minimap.gd`): minimap colours for walls, gate, head and wagons.

## Sound

- **`Sfx._build_stream`** (`src/game/sfx.gd`): render a list of PC-speaker divisors to an `AudioStreamWAV`. A new sound adds a divisor list, a `build_*_stream()` and a player.
- **`Sfx.stop_all`** (`src/game/sfx.gd`): silence every sound before leaving or restarting a level.

## Shell

- **`GameOverlay.make`** (`src/shell/overlay.gd`): a dimmed message with buttons, from a dictionary of label to `Callable`. When the tree is paused, set `process_mode` to `PROCESS_MODE_ALWAYS`, as `LevelScreen._start` does.
- **`Save`** (`src/shell/save_data.gd`, autoload): completed levels, unlocking and speed; `mark_complete()` and `set_difficulty()` write the file.
- **`LevelsDb`** (`src/shell/levels_db.gd`, autoload): the validated levels by 0-based index; check `load_error` first.
- **`Session`** (`src/shell/session.gd`, autoload): the selected level index, kept across scene changes.
- **`Difficulty`** (`src/shell/difficulty.gd`): speed tiers; `sanitize_index()` makes any stored value safe.

## Tests

- **`TestCase`** (`tests/test_case.gd`): base class with `assert_eq` and `assert_true`.
- **`TestLevels.bordered`** (`tests/test_helpers.gd`): an empty walled level with the train at (5, 5) heading right and the gate at (18, 5); add items or walls as needed.
- **`run_tests.sh`** (`run_tests.sh`): the only supported way to run the suite.

## Scripts

- **`parse_scn` and `build_level`** (`tools/extract_levels.py`): decode the original scene file and stop on anything ambiguous.
- **`cell` and `with_transparent_background`** (`tools/extract_sprites.py`): cut a sprite from the original sheet. Needs Pillow.
- **`fitted`** (`tools/extract_sprites.py`): centre and scale pixel art on an icon canvas.

## Same job, more than one copy

These exist today; a change to one usually needs the others.

| Job | Copies |
|---|---|
| Safe-area inset | `Hud._safe_pause_offset`, `_safe_top_left` in `src/shell/level_select.gd` |
| Coloured material | `WorldBuilder._colored` (new each time), `TrainView._material` (cached) |
| Full-screen centring with `CenterContainer` | `src/shell/title.gd`, `src/shell/level_select.gd`, `src/shell/overlay.gd`, `src/game/hud.gd` |
| Wall and gate colours | `src/game/world_builder.gd`, `src/game/minimap.gd` |
| Item letters A-S | `LevelData.validate`, `WorldBuilder.ITEM_STYLES`, `tools/extract_levels.py`, `tools/extract_sprites.py` |
| The 0.165 s tick | `TrainSim.TICK_SECONDS`, `Difficulty.TIERS`, `tools/extract_levels.py` and its output `data/levels.json` (the game does not read that one) |
