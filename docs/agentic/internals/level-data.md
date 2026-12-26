# Level data and extractors

Covers the shape of `data/levels.json`, how it is loaded and validated, and the Python scripts that produce levels and sprites.

Related: [simulation.md](simulation.md), [shell-and-save.md](shell-and-save.md), [world-and-train.md](world-and-train.md), [test-harness.md](test-harness.md)

The project has no database. Its two schemas, `data/levels.json` and the save file, are described key by key in [../interfaces/files.md](../interfaces/files.md).

## What the data looks like

- The file holds 50 levels. Array order is level order, and the index is also the key into saved progress.
- A level has 59 to 172 walls and 10 to 178 items.
- `heading` is derived by the extractor from the first solution step.
- `solution` holds absolute directions, one per tick. The game itself takes relative turns.
- The grid size is `LevelData.WIDTH` by `LevelData.HEIGHT` (20 x 12), origin top left.

## Loading and validation

`src/shell/levels_db.gd::load_levels` parses the file, builds each level with `LevelData::from_dict`, and calls `LevelData::validate`, which returns `""` or an error message. One bad level empties the whole list and sets `load_error`; the title screen then shows the error and no PLAY button.

`validate` checks bounds, a unit heading, start and gate not on walls or each other, items on free cells, and letters A to S.

It does **not** check that items exist, that a solution exists, or that the gate can be reached. The extractor and `tests/test_levels_json.gd` cover the first two; `tests/test_solutions_replay.gd` covers the third.

## Extractors

`tools/extract_levels.py` writes `data/levels.json`. `tools/extract_sprites.py` writes `assets/items/`, `assets/train/` and the four app icons. Commands and failure behaviour are in [../interfaces/jobs.md](../interfaces/jobs.md#extractors); the input checks are in [../interfaces/files.md](../interfaces/files.md#original-game-files).

## Traps

- **`from_dict` fills missing keys with defaults**, so a missing `walls` key passes validation as a level without walls.
- **A new item letter touches several places:** every copy listed in [../building-blocks.md](../building-blocks.md#same-job-more-than-one-copy), a sprite in `assets/items/`, and the tests that pin 19 letters.
- **Rerunning `extract_sprites.py` overwrites the app icons too.**
- **Nothing in the game loads `assets/train/*.png`.** The locomotive is built from meshes.
