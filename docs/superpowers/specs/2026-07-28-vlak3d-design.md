# Vlak 3D — Design

A first-person 3D remake of Miroslav Němeček's 1993 DOS game **Vlak** ("Train").
The player sits in the locomotive cab, driving through the original 50 mazes,
with a minimap in the corner of the screen. Gameplay rules and level set are a
faithful copy of the original.

## Decisions made

| Topic | Decision |
|---|---|
| Engine | Godot 4.x, GDScript |
| Platforms | Android + iOS (native exports); desktop Linux build for development |
| View | First-person from the locomotive cab |
| Movement | Smooth visuals over exact original grid logic ("smooth on a grid") |
| Controls | Tap left/right half of screen = turn left/right at the next cell; arrow keys on desktop |
| Visual style | Low-poly retro homage — flat bright colors matching the original EGA sprites |
| Levels | The original 50 levels, extracted from the original game data |
| Progression | Auto-save only (no password system) |

## Original game rules (what we replicate)

- The train moves on a grid at a fixed tick rate, always forward.
- The player changes the head's direction; in this remake input is *relative*
  (turn left/right from current heading) since the player faces forward in the cab.
- Driving over an item collects it and appends a wagon carrying that item.
- Wagons follow: each tick, every wagon moves into the cell its predecessor vacated.
- When all items are collected, the golden gate opens.
- Driving the head into the open gate completes the level (wagons trail through).
- Driving into a wall, a closed gate, or the train's own wagons crashes the train;
  the level restarts.
- Exact tick rate (and whether it changes across levels) is confirmed against the
  original during level extraction and recorded as a constant.

## Architecture

Three layers with strict one-way visibility: shell → presentation → sim.

### 1. Sim core (`src/sim/train_sim.gd`)

A pure GDScript class with no scene-tree or rendering dependencies.

- **State:** level grid (walls, items, gate), train as an ordered array of grid
  segments (head + wagons, each with cell and heading), current direction,
  input queue, game phase (running / crashed / complete).
- **API:** `load_level(data)`, `queue_turn(left_or_right)`, `tick()`, plus
  read-only accessors for the presentation and minimap.
- **Input queue:** taps convert to absolute grid directions from the current
  heading and buffer in a 2-deep queue, so a quick double-tap (U-turn through
  two corners) registers correctly — mirroring the original's key buffering.
- Deterministic: same level + same input sequence ⇒ same outcome. Testable headless.

### 2. Presentation (`src/game/`)

- Builds the 3D world from the sim's level data once per level: ground plane,
  walls as low-poly blocks, items as bright flat-colored meshes floating over
  their cells (one mesh per original item type), gate as a golden arch that
  visibly opens when the last item is collected.
- Every frame, interpolates all visuals between the previous and current sim
  tick: straight cells glide linearly, 90° turns sweep along an arc with a
  slight camera lean. The cab never snaps.
- **Cab:** camera sits inside a simple low-poly cab (window frame, hint of a
  dashboard) — enough to sell the fantasy without blocking the view.
- **Train:** locomotive mesh + one wagon per collected item, each wagon carrying
  the mesh of its item. Wagons follow the same interpolated path.
- **Crash:** quick shake + fade to a restart overlay. **Complete:** drive
  through the gate, short fanfare, next-level card.

### 3. HUD (part of `src/game/`)

- **Minimap:** top-left corner, a 2D overlay drawn procedurally from sim state
  each tick — walls, remaining items, gate, and the train snake with a heading
  arrow. Fixed north-up orientation (looks like a miniature of the original
  screen). Because it renders sim state directly, it can never disagree with
  gameplay.
- **Touch input:** invisible full-height tap zones covering the left/right
  screen halves; a brief edge flash confirms each registered tap.
- **Other HUD:** items-remaining counter and level number top-right; pause button.

### 4. Shell (`src/shell/`)

Screen flow: title → level select → gameplay → crash/complete overlays → next
level. Owns save data.

## Level data

- `tools/extract_levels.py` (one-off, kept in repo) decodes the 50 layouts from
  the original game's released source / `VLAK.EXE` into `data/levels.json`:
  grid dimensions, wall cells, item cells with types, train start cell +
  heading, gate cell.
- The game validates each level on load (cells in bounds, exactly one start and
  one gate). A failed validation logs the level number and shows a clear error
  screen instead of crashing.
- **Fallback** if the original data format proves unreadable: recreate levels by
  playing the original in DOSBox side-by-side.

## Saving

`user://save.json`: highest unlocked level + per-level completed flags, written
after every level completion. A corrupt or missing file silently resets to
level 1 unlocked.

## Testing

- Headless unit tests (`godot --headless`) for the sim core: movement, relative
  turn conversion, input queuing, wagon following, item collection → wagon
  growth, wall/self/closed-gate collision, gate opening, level completion.
- One integration "drive-through" test: replay a scripted input sequence on a
  real extracted level and assert completion.
- Presentation and mobile input are verified by playing (desktop first, then
  Android APK on device).

## Build & delivery

- Android export first — APK sideloaded for on-device testing, no store account
  needed to iterate.
- iOS export configured once gameplay is stable (requires the user's Mac +
  Apple developer account).

## Out of scope (YAGNI)

- No password system, no two-player mode, no level editor, no online features,
  no sound design beyond simple effects/fanfare, no difficulty options.
