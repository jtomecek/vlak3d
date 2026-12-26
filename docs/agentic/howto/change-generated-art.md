# Change a sprite or app icon

Every image in `assets/` is written by `tools/extract_sprites.py` from the 1993 sprite sheet.
Change the script and run it again; a hand-edited image is lost on the next run.

**Model change:** the App Store icon (commit `991ed80`), in `tools/extract_sprites.py` and
`assets/icon_ios_1024.png`. For replacing icons and wiring them into an export, see `9e425cc`.

## Steps

1. **Get the inputs.** You need Pillow and the original sheet at
   `tools/original/SOURCE/VLAK.PNG`. The folder is gitignored; the
   [README](../../../README.md#extracting-the-original-data) has the download steps.

2. **Edit `tools/extract_sprites.py`.** Item and locomotive cells are constants at the top.
   Icons are in `write_icons`; use `fitted` to scale and centre the art:

   ```python
   ios = Image.new("RGB", (1024, 1024), ICON_BG[:3])
   art = fitted(loco, 1024, 0.78)
   ios.paste(art, (0, 0), art)
   ios.save(dst / "icon_ios_1024.png")
   ```

   Two store limits are built in, so keep them:
   - The Android adaptive foreground must fit the launcher's mask (`ADAPTIVE_SAFE_FRACTION`).
   - The iOS icon must be `RGB`, with no alpha channel.

3. **Run it** from the repo root:

   ```bash
   python3 tools/extract_sprites.py tools/original/SOURCE/VLAK.PNG assets/
   git status --short assets/
   ```

   It rewrites every image. If one you did not mean to change shows up, find out why before
   you keep it.

4. **Let Godot import the result.** `./run_tests.sh` starts with an editor scan, which writes a
   `.import` file next to each new image. Commit that file with the image.

5. **Point to a new file from where it is used:**

   | Image | Referenced in |
   |---|---|
   | Item sprite | `WorldBuilder::item_texture`, by letter |
   | Project icon | `config/icon` in `project.godot` |
   | Android launcher icons | `launcher_icons/*` in both Android presets, see [change-export-presets.md](change-export-presets.md) |
   | iOS store icon | Nothing in the repo; uploaded by hand, see [RELEASE.md](../../../RELEASE.md#5-app-store-connect) |

   The letters `A` to `S` are repeated in several files:
   [building-blocks.md](../building-blocks.md#same-job-more-than-one-copy).

6. **Look at it.** The tests check only that every item texture loads and that item sprites use
   nearest-neighbour filtering.

## Done when

Rule numbers are from [ARCHITECTURE.md](../ARCHITECTURE.md#hard-rules).

- [ ] `./run_tests.sh` exits 0 (rule 2).
- [ ] Every changed image came from the script, and the script is in the same commit (rule 16).
- [ ] Each new image has its `.import` file committed.
- [ ] Nothing from `tools/original/` is staged.
- [ ] [files.md](../interfaces/files.md) and [jobs.md](../interfaces/jobs.md) match what the
      script now reads and writes (rule 19).
