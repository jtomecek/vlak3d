# Vlak 3D

A first-person remake of **Vlak** (1993) by Miroslav Němeček — the 13-kilobyte
freeware puzzle game that spread across every school and office computer in
Czechoslovakia. This time you sit inside the locomotive.

Drive through the maze collecting items; each one adds a wagon to your train.
Collect them all and the golden gate opens. The train never stops, and the
longer it gets, the harder it is to avoid hitting a wall — or yourself.

Built with Godot 4.7 for Android. All 50 original levels are included, taken
directly from the 1993 game's own data files.

## The fidelity guarantee

The interesting part of this project is not the 3D — it is that the rules are
verifiably the original's.

Němeček shipped a *solution macro* for every level, used by the game's F1 demo
mode. Those macros are extracted alongside the level layouts, and the test
suite replays all 50 of them through the simulation, requiring every one to
drive its train from start to gate:

```
tests/test_solutions_replay.gd
```

If a rule the solutions exercise diverges from the 1993 original — wagon lag,
collision boundaries, gate behaviour — a solution derails and the suite fails.

**Known limits of that gate.** It replays ticks, not seconds, so it says nothing
about real-time speed. Mutation testing showed it does *not* catch two
specific rule inversions: including the tail in the self-collision check, and
opening the gate one item early. The author's own solutions are efficient
routes that never enter those situations. The simulation unit tests in
`tests/test_sim_*.gd` are the only guard for those rules — do not delete them
as "covered by the replay".

## Architecture

Three layers, intended to see only downwards (shell → presentation → sim). The
simulation depends on nothing above it; the one exception is `src/game/game.gd`,
which still uses the shell for level choice, saving and scene changes:

| Path | Role |
|---|---|
| `src/sim/` | Pure simulation of the 1993 rules. No scene tree, no rendering, no autoloads. `TrainSim` counts *ticks*, not seconds. |
| `src/game/` | Presentation: 3D world, first-person cab camera, minimap, HUD, PC-speaker sound. Drives the sim only through `load_level()`, `queue_turn()` and `tick()`. |
| `src/shell/` | Title screen, level select, save data, overlays. |
| `tools/` | One-off extractors that decode the original game's data. |

Keeping the simulation time-agnostic is what allows selectable train speeds
without endangering the fidelity guarantee: difficulty changes how often
`tick()` is called, never what it does.

## Building

Requires Godot 4.7+ and, for Android, the SDK plus export templates.

```bash
./run_tests.sh          # headless test suite (must exit 0)
godot --path .          # run the game
```

`run_tests.sh` is a wrapper, not a convenience: GDScript resolves global class
names at parse time from a cache that only an editor scan writes, and that
cache is gitignored. The wrapper builds it before running the suite, so a
fresh clone works first try.

See [RELEASE.md](RELEASE.md) for Android builds and signing.

## Extracting the original data

The extractors are checked in but the original game is not redistributed here.
Fetch it from the author's site, then:

```bash
curl -sL -O https://breatharian.eu/sw/vlak/dwn/Vlak200.zip
unzip Vlak200.zip -d tools/original

python3 tools/extract_levels.py  tools/original/SOURCE/VLAK.SCN data/levels.json
python3 tools/extract_sprites.py tools/original/SOURCE/VLAK.PNG assets/
```

`extract_levels.py` decodes `VLAK.SCN`, a text scene script holding 51 scenes
(scene 0 is the demo title screen, not a level) with a 5-character password,
multi-line solution macros, and a 12×20 grid per scene. It refuses to emit
anything it cannot fully account for.

`extract_sprites.py` pulls the 19 item sprites and the locomotive from the
1993 sprite sheet, and builds the app icon from Němeček's own locomotive.

The PC-speaker sounds in `src/game/sfx.gd` are reproduced from the divisor
tables in the original assembly — the locomotive chuff is `166, 254, 365`, three
DOS timer ticks at 18.2 Hz, which is exactly one train step. Němeček tuned the
chuff to the train's cadence, and that relationship is preserved here.

## Documentation

Docs for agents and contributors changing the code are indexed in
[docs/agentic/README.md](docs/agentic/README.md).

## Credits

**Miroslav Němeček** — the original *Vlak* (1993), its levels, artwork and
sounds, released as freeware with explicit permission for reuse.
<https://breatharian.eu/sw/vlak/>

## Licence

Code is MIT — see [LICENSE](LICENSE), which also covers the original game
content and Godot.
