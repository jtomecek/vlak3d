# Agent docs for Vlak 3D

For an agent about to change this code: what is here, what must not break, what to reuse,
and how recurring changes are done. Start with `ARCHITECTURE.md`, then open the page for
the area you are changing.

- **The code is the authority.** Where a page and the code disagree, fix the page in the
  same PR.
- **One fact, one file.** Each fact has one home; other pages link to it.
- **Markers.** Facts about running systems end with `(verified YYYY-MM-DD via <source>)` or
  `unverified`. Claims nobody could confirm carry an `unconfirmed` HTML comment.

## Files

- `KNOWLEDGE.md` - what the project is, its parts, storage, builds, configuration, dev setup
- `ARCHITECTURE.md` - module map, patterns every change follows, numbered hard rules
- `building-blocks.md` - what to reuse before writing a new helper

### Interfaces

- `interfaces/jobs.md` - which commands exist (tests, run, extractors, exports), what they write, how they fail
- `interfaces/files.md` - the save file, `levels.json`, original game files and item sprites as contracts

### Internals

- `internals/simulation.md` - how `TrainSim` applies the 1993 rules in a tick
- `internals/level-data.md` - how levels are extracted, stored and validated
- `internals/game-loop.md` - how `Game` turns time into ticks, pauses and ends a level
- `internals/world-and-train.md` - how the 3D world, gate, camera and wagons are built
- `internals/hud-and-input.md` - how taps and keys become turns; HUD and minimap
- `internals/audio.md` - how the PC-speaker sounds are generated and played
- `internals/shell-and-save.md` - autoloads, saving, difficulty and screens
- `internals/test-harness.md` - how the test runner works and what the tests cannot prove
- `internals/flows/play-a-level.md` - app start to saved progress, end to end
- `internals/flows/steer-and-tick.md` - one tap to visible movement, end to end

### How-to

- `howto/add-a-hud-element.md` - add something to the HUD
- `howto/add-a-test.md` - add a test the runner picks up
- `howto/change-3d-visuals.md` - change the train, cab or scenery
- `howto/change-generated-art.md` - change a sprite or app icon through the extractor
- `howto/change-export-presets.md` - change an export setting and check the package
