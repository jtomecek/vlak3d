# Simulation

Covers the grid rules of the 1993 game in `src/sim/train_sim.gd` (`TrainSim`): movement, turns, collisions, wagons and the gate.

Related: [level-data.md](level-data.md), [game-loop.md](game-loop.md), [test-harness.md](test-harness.md), [flows/steer-and-tick.md](flows/steer-and-tick.md)

`TrainSim` is a `RefCounted` with no scene tree, no autoloads and no clock. It counts ticks; `Game` decides when a tick happens. The only dependency is `LevelData`, for the level and the grid size.

## State

| Field | Meaning |
|---|---|
| `walls`, `items` | Dictionaries keyed by `Vector2i`; copied from the level, so collecting an item never changes the `LevelData` |
| `gate`, `gate_open` | Gate cell; opens when the last item is collected |
| `segments` | Train cells, head first |
| `segment_items` | Cargo letters in pickup order; `segment_items[i]` rides on `segments[i + 1]` |
| `heading` | Unit `Vector2i`; y grows downwards, so `UP` is `(0, -1)` |
| `phase` | `RUNNING`, `CRASHED` or `COMPLETE`; the last two are final until `load_level` |
| `_turn_queue` | At most `MAX_QUEUE` (2) pending relative turns |

`TICK_SECONDS` (0.165) is the original cadence, stored here as a constant. `TrainSim` itself never uses it.

## Order of rules in `TrainSim::tick`

The order matters (`src/sim/train_sim.gd:59`):

1. Not `RUNNING`: return.
2. Take **one** queued turn and rotate `heading`.
3. Next cell is a wall, outside the grid, or the closed gate: `CRASHED`. Segments do not move, but `heading` has already changed.
4. Next cell is in the train's body, **excluding the tail**: `CRASHED`. The tail cell is vacated in the same tick, so entering it is legal.
5. Next cell is the open gate: push the head, `COMPLETE`. The tail is not popped and no cargo is recorded.
6. Item on the cell: record the cargo, erase the item, open the gate if none remain, and keep the tail, so the train grows by one.
7. Otherwise push the head and pop the tail.

`queue_turn` ignores input unless `RUNNING` and silently drops a third pending turn.

## Traps

- **After completion the segment and cargo counts differ.** `segments.size() - 1` is one more than `segment_items.size()`. Code that pairs them must clamp, as `TrainView::_sync_wagon_count` does.
- **The replay test does not prove every rule.** `docs/superpowers/vlak3d-followups.md` records that mutation testing found it misses an inverted tail exclusion and a gate that opens one item early. `tests/test_sim_items.gd` guards those; do not delete it as redundant.
- **Swapped left and right would also pass the replay**, because the replay derives turns with `TrainSim::rotated` itself. `tests/test_sim_turns.gd::test_rotated_maps_every_heading` is the guard.
- **The gate opens only on a pickup.** A level without items can never be completed; see [level-data.md](level-data.md).
- **Do not add seconds or difficulty here.** Speed belongs to [game-loop.md](game-loop.md); that split keeps the replay valid at every speed.
- **`rotated` treats every value except `TURN_RIGHT` as a left turn**, including 0. Never queue a "straight on" value.
