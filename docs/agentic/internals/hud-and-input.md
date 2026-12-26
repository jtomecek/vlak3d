# HUD and input

Covers the overlay in `src/game/hud.gd` (`Hud`), the minimap, and how taps and keys become turns.

Related: [game-loop.md](game-loop.md), [simulation.md](simulation.md), [world-and-train.md](world-and-train.md), [flows/steer-and-tick.md](flows/steer-and-tick.md)

## Input

| Source | Path |
|---|---|
| Tap or left click | `Hud::_on_touch`: left half turns left, right half turns right, with an edge flash |
| Left/A, Right/D keys | `Game::_unhandled_input`, no flash |
| Pause button | Emits `Game.pause_requested`, handled by `LevelScreen::show_pause` |

Both turn paths call `sim.queue_turn` directly, so a new input rule must be added in two places.

`_on_touch` applies two filters:

1. `accepts_tap` takes touch presses, and left clicks only when Godot is not emulating the mouse from touch.
2. `tap_is_dead` ignores taps on the pause button or within 48 px of it (`PAUSE_DEAD_ZONE`).

## Display

`Hud::setup` creates the children in draw and input order: minimap, label, tap catcher, flash, pause button, countdown, arrow hints. `Hud::_process` refreshes them each frame.

- **Countdown:** the digit comes from `Game::countdown_number`. "GO!" stays 0.3 s and does not delay the train.
- **Arrow hints:** shown during the countdown on levels 1 to 3 (`HINT_MAX_LEVEL`).
- **Pause button:** offset by the display's safe area in `_safe_pause_offset`. The level label has a fixed offset and no such handling.
- **Minimap** (`src/game/minimap.gd`): 7 px per cell, north up, redrawn every frame directly from the sim. Item colours come from `WorldBuilder.ITEM_STYLES`; the rest from `map_color`.

## Traps

- **One touch arrives as two events** (touch and emulated click). Accepting both queues two turns and drives the train into itself. Keep `accepts_tap`.
- **Anything full-screen added after the catcher must use `MOUSE_FILTER_IGNORE`**, or it swallows taps. The countdown and the hints both do.
- **The pause button must be added after the catcher** to receive its own taps.
- **`PRESET_CENTER` does not centre content**; it moves only the anchors. Use a full-rect `CenterContainer`, as the countdown and overlays do.
- **The viewport is null in headless tests.** Put logic in static functions such as `_turn_for_tap` and `tap_is_dead`. HUD tests live in `tests/test_minimap.gd`.
