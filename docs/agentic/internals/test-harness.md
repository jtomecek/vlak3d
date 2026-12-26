# Test harness

Covers `run_tests.sh`, the custom runner in `tests/run_tests.gd`, and what the tests can and cannot prove.

Related: [simulation.md](simulation.md), [level-data.md](level-data.md), [game-loop.md](game-loop.md)

The command, its failure conditions and the reason for the wrapper are in [../interfaces/jobs.md](../interfaces/jobs.md#tests). It needs `godot` on the `PATH`.

The runner calls each `test_*` method on a new instance of its file's class.

The base class and the ready-made test level are in [../building-blocks.md](../building-blocks.md#tests).

## The fidelity test

`tests/test_solutions_replay.gd` replays the original author's solution for all 50 levels on `TrainSim` directly. It does not involve `Game`, so it proves nothing about real-time speed. Its other blind spots are listed in [simulation.md](simulation.md).

## Traps

- **A runtime error ends the test method early without a failed check.** GDScript has no exceptions, so the runner prints `ok`; only the wrapper's output scan catches it.
- **A test with no assertions passes.** The runner does not check for that.
- **There is no setup, teardown or `await`.** Methods are called synchronously, and nodes must be freed by hand.
- **Nodes in tests are not in a scene tree.** `_ready` does not run and `get_tree()` cannot be used. `tests/test_level_screen.gd` overrides the few methods that need a tree, so pause and saving run on the real wiring. The delayed end overlay, its buttons and scene changes have no automated test.
- **Drive `Game` in several `_process` calls.** One call runs at most three ticks.
- **Use a separate `user://` path in save tests**, as the existing ones do, so they do not touch real progress.
