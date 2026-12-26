# Add a test

The suite uses its own small runner, not GUT or another framework. Its limits are in
[test-harness.md](../internals/test-harness.md); the command is in
[jobs.md](../interfaces/jobs.md#tests).

**Model change:** the regression test for near misses on the pause button (commit `86f9835`),
`test_near_miss_on_pause_does_not_steer` in `tests/test_minimap.gd`.

## Steps

1. **Pick the file.** Add to the existing `tests/test_<area>.gd`. HUD tests are in
   `tests/test_minimap.gd`; the rules are in `tests/test_sim_items.gd`,
   `tests/test_sim_movement.gd` and `tests/test_sim_turns.gd`. A new file needs only the right
   name and `extends TestCase`; the runner finds it.

2. **Choose how to reach the code:**

   | Under test | How |
   |---|---|
   | A rule | `TrainSim.new()`, `load_level()`, then `tick()` by hand |
   | A UI decision | Call the `static func` directly, for example `Hud.tap_is_dead(...)` |
   | The tick loop | `Game.new()` and `start_level(ld)`, not added to the tree |
   | An autoload script | `load("res://src/shell/save_data.gd").new()`, a fresh instance |

3. **Build the level** from `TestLevels.bordered()` and change only what matters:

   ```gdscript
   var ld := TestLevels.bordered()
   ld.walls[Vector2i(6, 5)] = true
   ```

4. **Drive `Game` with `_process(delta)`.** The first call covers the start delay. Add a small
   epsilon so a float does not land just short of a tick:

   ```gdscript
   const EPS := 0.0001  # keeps float accumulation off the >= boundary

   func test_one_tick_advances_one_cell() -> void:
   	var g := _game()
   	g._process(Game.START_DELAY + TrainSim.TICK_SECONDS + EPS)
   	assert_eq(g.sim.segments[0], Vector2i(6, 5))
   	g.free()
   ```

   One call runs at most three ticks. For more, call it several times.

5. **Give file tests their own path**, such as `user://test_save.json`, and remove the file
   first if the test needs a fresh start.

6. **Assert at least once, and `free()` every node.** Neither omission fails the run. Do not
   print the text `SCRIPT ERROR`: the wrapper fails the run when it sees it.

7. **For a bug fix, see the test fail first.** Run it without the fix, then with it. The runner
   has no filter, so look for `FAIL <file>.<method>` in the output.

## Done when

Rule numbers are from [ARCHITECTURE.md](../ARCHITECTURE.md#hard-rules).

- [ ] `./run_tests.sh` exits 0, and its output lists the new test as `ok` (rule 2).
- [ ] No level or solution was edited to make a test pass (rule 3).
- [ ] No `tests/test_sim_*.gd` test was removed (rule 4).
- [ ] A shell script the test instantiates reaches autoloads with `get_node("/root/...")` (rule 8).
- [ ] `tests/test_helpers.gd` was checked before adding a helper (rule 20).
- [ ] [test-harness.md](../internals/test-harness.md) is updated if the harness changed (rule 19).
