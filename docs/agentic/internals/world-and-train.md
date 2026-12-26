# World and train view

Covers the 3D scene: the maze built by `WorldBuilder`, the gate, and the camera, locomotive and wagons in `TrainView`.

Related: [game-loop.md](game-loop.md), [simulation.md](simulation.md), [hud-and-input.md](hud-and-input.md), [level-data.md](level-data.md)

Everything is built in code; `src/game/game.tscn` holds only the root node.

## World (`src/game/world_builder.gd`)

`WorldBuilder::build` returns a node with ground, light, environment, one box per wall, one billboard per item and the gate. It runs once per level; later changes only toggle visibility.

- `cell_center` maps grid `(x, y)` to world `(2x, 0, 2y)`. Use it for every placement.
- Items are camera-facing quads with the original pixel art. `make_item_sprite` serves both pickups and wagon cargo, and shares one texture and one material per letter.
- `ITEM_STYLES` colours are used only by the minimap.
- The gate is built by `_build_gate` with `src/game/gate_view.gd` attached; `set_open` hides the child named `bar`.

## Train (`src/game/train_view.gd`)

Every frame, `TrainView::_process` interpolates between `Game.prev_segments` and `sim.segments` using `tick_alpha`:

- **Camera:** at the head, 1.5 m up. Yaw is smoothed between headings, with a small roll in corners (`LEAN`).
- **Locomotive:** follows the head on visual layer 2, which the cab camera does not draw. The player sits inside it, and its chimney blocked the view.
- **Wagons:** `_sync_wagon_count` adds or removes nodes to match the cargo list. A new wagon appears in place, because it has no previous cell.

`yaw_for` defines forward as world -Z. Meshes and materials are static and shared by all wagons.

## Traps

- **The gate has one fixed orientation.** Its posts stand on the Z sides, so it reads as an arch only when entered left or right. In 22 of the 50 official solutions the train enters it vertically and passes through a post. This is visual only.
- **`_material` caches by key alone.** Reusing a key with another colour returns the first material.
- **Shared materials are shared everywhere.** Changing the one from `item_material("A")` changes every A pickup and its cargo.
- **New locomotive parts must be added inside `_build_loco`.** `setup` assigns the layer after it returns; parts added later will show in the cab view.
- **Keep the clamp in `_sync_wagon_count`.** Without it, every frame after a win reads past the cargo list ([simulation.md](simulation.md)).
- **Each wall creates its own mesh and material.** Levels have up to 172 walls, so look here first if frames drop.
- **The crash shake moves the whole `TrainView`**, including the camera. Code that sets its `position` will conflict with the tween in `Game::_on_finished`.
