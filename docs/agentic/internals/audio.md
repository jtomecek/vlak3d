# Audio

Covers `src/game/sfx.gd` (`Sfx`): PC-speaker sounds generated in code from the original's divisor tables.

Related: [game-loop.md](game-loop.md), [simulation.md](simulation.md)

There are no audio files. `Sfx::_ready` renders four 16-bit mono square-wave streams at 22050 Hz, each with its own player, so sounds can overlap.

| Sound | Trigger in `Game` | Length |
|---|---|---|
| Step | `ticked` signal | 3 DOS ticks, about 0.165 s |
| Pickup | Item count fell in `_step` | 18 DOS ticks, about 1 s |
| Complete | Phase `COMPLETE` | 1 s |
| Crash | Phase `CRASHED` | 36 DOS ticks, about 2 s |

Frequency is `1193182 / divisor`. The crash shortens the original 120 steps to 36 but still covers the full pitch range. Its random jitter is drawn once per `Sfx` instance; pass a seeded generator to `crash_divisors` in tests.

## Traps

- **The step sound just fits the fastest speed.** A longer step sound, or a speed faster than 0.165 s per cell, would cut it off on every tick.
- **`ticked` also fires on the final tick**, so the step sound plays together with the crash or complete sound.
- **Overlay buttons call `stop_all` before changing scene.** Do the same in any new exit from a level.
- **Rendering runs in GDScript on every load of the game scene**, including each restart: about 91,000 samples. Longer sounds add to load time.
- **Divisor tables are pinned by `tests/test_sfx.gd`** as copies of the original assembly. Change them only to correct a mismatch with it.
