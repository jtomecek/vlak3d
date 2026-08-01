class_name Difficulty
extends RefCounted

## Speed tiers for the train's tick cadence, selected on the title screen and
## persisted in the save file. This lives in the shell layer on purpose: the
## sim (src/sim/) is tick-based and has no concept of wall-clock time, so
## difficulty must never leak into TrainSim or LevelData. Only Game (the
## presentation loop that decides *when* to call sim.tick()) reads this.

## The fastest tier, "Original (1993)", intentionally equals
## TrainSim.TICK_SECONDS - it's the authentic DOS-era pace, not an arbitrary
## "hard" setting. Keep this value hardcoded rather than referencing TrainSim
## directly (this file has no reason to depend on src/sim/); a test pins the
## two together so they can't silently drift apart.
const TIERS := [
	{"name": "Relaxed", "seconds_per_cell": 0.28},
	{"name": "Normal", "seconds_per_cell": 0.20},
	{"name": "Original (1993)", "seconds_per_cell": 0.165},
]

const DEFAULT_INDEX := 1  # Normal


static func is_valid_index(i: Variant) -> bool:
	return typeof(i) in [TYPE_INT, TYPE_FLOAT] and int(i) == i and int(i) >= 0 and int(i) < TIERS.size()


## Coerces any stored value (missing key, wrong type, out-of-range index, or a
## non-integral float) to a safe tier index, falling back to Normal. Used both
## when loading a save file and when applying a value from the UI.
static func sanitize_index(i: Variant) -> int:
	if is_valid_index(i):
		return int(i)
	return DEFAULT_INDEX


static func seconds_per_cell(i: Variant) -> float:
	return TIERS[sanitize_index(i)]["seconds_per_cell"]


static func name_for(i: Variant) -> String:
	return TIERS[sanitize_index(i)]["name"]
