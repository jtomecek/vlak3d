# Add a HUD element

For anything drawn over a running level: a label, a hint, a button. Menus and overlays are
not covered. How the HUD works today and its traps:
[hud-and-input.md](../internals/hud-and-input.md).

**Model change:** the tap-zone arrow hints (commit `a319aa4`), in `src/game/hud.gd` and
`tests/test_minimap.gd`. The countdown (`d2f5acb`) is the model when the element needs new
state from `Game`.

## Steps

1. **Constants and field**, top of `src/game/hud.gd`. Say in a comment why the value is
   what it is.

   ```gdscript
   const HINT_MAX_LEVEL := 3
   const HINT_ALPHA := 0.35
   ```

2. **Get the data.** Read `_game` and `_game.sim`; never write to them. If the value does not
   exist yet, add a read-only function to `src/game/game.gd`, as `Game::countdown_number` does.

3. **Create the node in `Hud::setup`**, after the tap catcher. Anything that is not a button
   must ignore the mouse, children included, or it swallows taps:

   ```gdscript
   _hints = ArrowHints.new()
   _hints.set_anchors_preset(Control.PRESET_FULL_RECT)
   _hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
   add_child(_hints)  # after catcher, so it draws above the tap zones too
   ```

   `setup` also runs in headless tests, where `get_viewport()` is null. Guard for that, as
   `Hud::_safe_pause_offset` does.

4. **If it is a button**, also:
   - size it for a finger (`PAUSE_SIZE` is 96 x 96)
     and keep it inside the safe area;
   - add its own `Hud.tap_is_dead` check in `Hud::_on_touch`. The existing check covers only
     `_pause`, so near misses on a new button would steer the train.

5. **Put the decision in a `static func`** so it can be tested without a viewport:

   ```gdscript
   static func hints_enabled_for_level(level_number: int) -> bool:
   	return level_number <= HINT_MAX_LEVEL
   ```

6. **Refresh it in `Hud::_process`**, after the `_game == null` guard.

7. **Test the static function** in `tests/test_minimap.gd`, where the HUD tests live, and any
   new `Game` function in `tests/test_game.gd`. See [add-a-test.md](add-a-test.md).

8. **Look at it** with `godot --path .`. The suite does not check layout or drawing. Tap on
   and around the element while the train is moving.

## Done when

Rule numbers are from [ARCHITECTURE.md](../ARCHITECTURE.md#hard-rules).

- [ ] `./run_tests.sh` exits 0 (rule 2).
- [ ] The element does not write sim state, except through `queue_turn()` (rule 7).
- [ ] Any autoload is reached with `get_node("/root/...")` (rule 8).
- [ ] One tap still queues one turn, through `Hud.accepts_tap()` (rule 10).
- [ ] A tap on or near the pause button, or your new button, does not steer (rule 11).
- [ ] If it can pause: `show_pause()` and `_resume()` keep their guards (rule 12).
- [ ] [building-blocks.md](../building-blocks.md) was checked before adding a helper (rule 20).
- [ ] [hud-and-input.md](../internals/hud-and-input.md) lists the element (rule 19).
