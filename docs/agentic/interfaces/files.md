# File formats

The files that cross a boundary: from one installed version of the app to the next, from
the extractors to the game, and from the 1993 original to the extractors.

There are no HTTP routes, webhooks or queues: the game is offline, see
[KNOWLEDGE.md](../KNOWLEDGE.md#outbound).

| File | Written by | Read by | Who breaks if it changes |
|---|---|---|---|
| `user://save.json` | `src/shell/save_data.gd` | The same script, in any later version | Players with an installed copy |
| `data/levels.json` | `tools/extract_levels.py` | `src/shell/levels_db.gd`, tests | The game and the test suite |
| `VLAK.SCN`, `VLAK.PNG` | The original game | `tools/extract_levels.py`, `tools/extract_sprites.py` | The extractors only |
| `assets/items/<A-S>.png` | `tools/extract_sprites.py` | `src/game/world_builder.gd:51` | Item rendering; the letter is the file name |

## Save file

```json
{"completed": [true, false], "difficulty": 1}
```

The real `completed` list has one entry per level; it is shortened here.

| Key | Meaning | When missing or invalid |
|---|---|---|
| `completed` | One boolean per level, in the order of `levels.json` | Not a list: the whole save is ignored, `difficulty` included. An entry that is not a boolean or number: that entry is `false` |
| `difficulty` | Index into `Difficulty.TIERS` (`src/shell/difficulty.gd:15`) | `Difficulty.DEFAULT_INDEX` (Normal) |

There is no version field, so every change has to stay readable by position and by default:

- **Do not reorder levels or difficulty tiers.** Both are stored by index, so an old save
  would point at the wrong ones.
- **A new key needs a default for saves that lack it.** Follow `difficulty` in
  `src/shell/save_data.gd:33`.
- **Every write replaces the whole file** with the keys in `_persist()`. A key not listed
  there is lost on the next write.
- A list longer than the level count is cut to fit; a shorter one is padded with `false`.

The file is written when a level is completed and when the player picks a speed.

## Level data

```json
{
  "tick_seconds": 0.165,
  "levels": [
    {
      "walls": [[0, 0], [1, 0]],
      "items": [[4, 2, "A"]],
      "start": [1, 5],
      "heading": [1, 0],
      "gate": [19, 9],
      "solution": "RRRRUUU",
      "password": "GOLEM"
    }
  ]
}
```

Level 1, with its lists and solution shortened. The file has 50 levels.

- Cells are `[x, y]` on a 20x12 grid, with `y` growing downwards. Items add a letter
  `A` to `S`.
- `LevelData::validate` (`src/sim/level_data.gd:37`) holds the rules for a legal level. What
  happens when one fails is in
  [level-data.md](../internals/level-data.md#loading-and-validation).
- `validate` runs after `LevelData::from_dict`, which assumes well-formed entries; a wrongly
  shaped one is a script error, not a reported `load_error`.
- The game never uses `tick_seconds`, `solution` or `password`; only tests do. Changing
  `tick_seconds` here does not change the train's speed.
- Generate the file, do not edit it: see [jobs.md](jobs.md#extractors).

## Original game files

`VLAK.SCN` is read as cp852 text. `tools/extract_levels.py` stops with a message unless:

- the scenes are labelled `; 0:` to `; 50:`, in order (scene 0 is the title demo and is
  dropped);
- each scene has 12 grid rows of 20 characters and one 5-character password;
- each playable scene has one train (`$`), one gate (`@`), at least one item (`A` to `S`)
  and a solution macro (lines starting with `!`).

`VLAK.PNG` is a palettised 320x200 sheet of 16x16 cells. The cell positions are constants
at the top of `tools/extract_sprites.py`, and the colour of the top-right pixel is treated
as transparent.
