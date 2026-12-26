# Flow: steer and tick

Covers one tap, from the touch event to the train visibly turning.

Related: [play-a-level.md](play-a-level.md), [../hud-and-input.md](../hud-and-input.md), [../simulation.md](../simulation.md), [../game-loop.md](../game-loop.md), [../world-and-train.md](../world-and-train.md)

1. **Tap.** `src/game/hud.gd::_on_touch` filters duplicates and taps near the pause button, then picks a side with `_turn_for_tap`. Keys enter through `src/game/game.gd::_unhandled_input` instead.
2. **Queue.** `src/sim/train_sim.gd::queue_turn` stores the turn. The train does not turn yet.
3. **Clock.** `Game::_process` adds the frame time and calls `_step` for each full `tick_seconds`.
4. **Tick.** `Game::_step` saves the previous cells and heading, then calls `TrainSim::tick`, which applies one turn and moves one cell.
5. **World.** `Game::_sync_world` hides collected items and opens the gate.
6. **Sound.** The `ticked` signal plays the step sound; a pickup, win or crash adds its own.
7. **Picture.** Over the next tick, `src/game/train_view.gd::_process` moves the camera, locomotive and wagons from the previous cells to the new ones.

The logical move happens at the **start** of the visible movement. The minimap reads the sim directly, so it shows the new cell while the 3D view is still travelling to it.

Two quick taps turn on two consecutive ticks, which makes a U-turn through two cells.

## On failure

| Case | Result |
|---|---|
| Third tap while two are queued | Dropped, but the edge flash still shows |
| Tap after a crash or win | Ignored by `queue_turn`, but the edge flash still shows |
| Turn into a wall | Crash on that tick: the train stays in its cell with the new heading |
| Frame longer than three ticks | Three ticks run; the rest of the time is discarded |
