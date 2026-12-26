# Change an export setting

`export_presets.cfg` holds three separate presets that share nothing, so most changes have to
be made more than once. Building and signing a release is in
[RELEASE.md](../../../RELEASE.md); the presets and their state are in
[KNOWLEDGE.md](../KNOWLEDGE.md#hosting-and-schedules).

**Model change:** keeping `tools/` and `tests/` out of the app (commit `30c843f`), in
`export_presets.cfg`, `.gitignore` and `tools/.gdignore`.

## Steps

1. **Decide which presets need it.**

   | Change | Presets |
   |---|---|
   | Files to leave out (`exclude_filter`) | All three |
   | App ID, app name, architectures, launcher icons, orientation, `version/code`, `version/name` | `Android` and `Android AAB` |
   | Team ID, bundle identifier, iOS version | `iOS` |

2. **Edit each one.** Filters go in `[preset.N]`, platform settings in `[preset.N.options]`:

   ```ini
   exclude_filter="build/*,tools/*,docs/*,android/*,tests/*,run_tests.sh"
   ```

   ```ini
   architectures/arm64-v8a=true
   architectures/x86_64=true
   ```

   `x86_64` is there so the app installs on standard emulators.

3. **Leaving out a new directory?** `.gitignore` does not do it: Godot packs any image it finds
   in the project. If the game never loads from the directory, also add an empty `.gdignore`
   file inside it, as `tools/.gdignore` does.

4. **Leave signing fields empty.** `keystore/debug*` stays `""`; Godot reads the paths and
   passwords from environment variables. If you edited the presets in the Godot editor, check
   the diff for a path from your machine.

5. **Build and look inside:**

   ```bash
   godot --headless --path . --export-debug "Android" build/vlak3d.apk
   unzip -l build/vlak3d.apk | grep -E 'assets/(build|tools|tests|docs|android)/'   # expect nothing
   unzip -l build/vlak3d.apk | grep levels.json                             # expect one line
   ```

   Add your new directory to the first pattern. A change to `Android AAB` needs its own build:
   [RELEASE.md](../../../RELEASE.md#building-a-release-bundle).

## Done when

Rule numbers are from [ARCHITECTURE.md](../ARCHITECTURE.md#hard-rules).

- [ ] `./run_tests.sh` exits 0 (rule 2).
- [ ] No keystore, password or local path is in the diff (rule 17).
- [ ] A new development-only directory is in all three `exclude_filter` lines (rule 18).
- [ ] The two Android presets still agree on every setting they share.
- [ ] The built package was checked for leaked files.
- [ ] [KNOWLEDGE.md](../KNOWLEDGE.md#hosting-and-schedules) and [RELEASE.md](../../../RELEASE.md)
      match the change (rule 19).
