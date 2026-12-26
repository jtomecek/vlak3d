# Change the train, cab or scenery

For adding or reshaping 3D parts. There are no model files: everything is built from
primitive meshes in code. Background and traps:
[world-and-train.md](../internals/world-and-train.md).

**Model change:** the train shapes (commit `c431c5f`), in `src/game/train_view.gd`. Read its
follow-up `1704e2e` too: the new chimney blocked the cab view and no test noticed.

## Steps

1. **Find the builder.**

   | Part | Where |
   |---|---|
   | Wagon | `TrainView::_build_wagon` in `src/game/train_view.gd` |
   | Locomotive | `TrainView::_build_loco`; parts added elsewhere show up in the cab view |
   | Cab, as seen by the player | `TrainView::setup`, as children of `_camera` |
   | Ground, walls, light, gate | `WorldBuilder::build` and `_build_gate` in `src/game/world_builder.gd` |

2. **Name the size** as a constant at the top of the script, in metres. A cell is 2 m
   (`WorldBuilder.CELL_SIZE`), so a wagon must stay narrower than that.

   ```gdscript
   const LOCO_BODY_SIZE := Vector3(1.15, 0.55, 1.7)
   ```

3. **Add the part with the shared helpers.** A new colour needs a new material key:

   ```gdscript
   var rod_mat := _material("loco_rod", Color("d8b400"))          # yellow coupling rod
   _add_box(loco, Vector3(LOCO_WHEEL_WIDTH * 0.6, 0.06, LOCO_BODY_SIZE.z * 0.7),
   		Vector3(sx * (LOCO_CHASSIS_SIZE.x / 2.0 + 0.02), chassis_y, 0.0), rod_mat)
   ```

   Forward is -Z, so the front of the train has negative `z`. For one-off scenery use
   `WorldBuilder._colored`. For anything repeated per cell, share the mesh and material.

4. **Place scenery with `WorldBuilder.cell_center`.** Do not start its node name with `item_`:
   `Game::_sync_world` treats every such child of the world as a pickup and hides it.

5. **If a wall or gate colour changed**, change `Minimap::map_color` in `src/game/minimap.gd`
   to match. Item dots use `WorldBuilder.ITEM_STYLES`.

6. **Ride it** with `godot --path .`. The tests cannot see the picture. Check the view straight
   ahead, a corner with several wagons, and the gate. Phones use a different renderer from the
   desktop, so check a visible change on a device or emulator as well:
   [sideloading](../../../RELEASE.md#sideloading-a-test-apk).

## Done when

Rule numbers are from [ARCHITECTURE.md](../ARCHITECTURE.md#hard-rules).

- [ ] `./run_tests.sh` exits 0 (rule 2).
- [ ] The view only reads the sim (rule 7).
- [ ] Wagons are still counted from `segment_items` (rule 13).
- [ ] Items are still named `item_<x>_<y>` and the gate `gate` (rule 14).
- [ ] The corridor ahead is still visible from the cab.
- [ ] [building-blocks.md](../building-blocks.md) was checked, and lists any new helper (rules 19 and 20).
- [ ] [world-and-train.md](../internals/world-and-train.md) matches the change (rule 19).
