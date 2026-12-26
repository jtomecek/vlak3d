# Releasing Vlak 3D

## Why the first upload was rejected

Google Play rejected the bundle with *"Všechny nahrané balíčky musí být podepsány"*
("all uploaded packages must be signed"). The artifact was built with
`--export-debug`, which signs with Android's shared debug key
(`CN=Android Debug`, password `android`). That key is public and identical on
every machine, so Play refuses it. Store uploads must be **release** builds
signed with your own key.

## Signing key

The upload key lives **outside this repository** and must never be committed:

    ~/.android/vlak3d-upload.keystore     alias: vlak3d-upload

Its password is not stored in this repo either. Godot reads the credentials
from environment variables, so `export_presets.cfg` stays free of secrets.

**Back this file up.** If you lose it you cannot ship an update under the same
upload key. If the app is enrolled in Play App Signing (the default for new
apps) Google holds the real app signing key and can reset a lost *upload* key,
so this is recoverable — but only if the app is enrolled.

## Building a release bundle

First raise `version/code` in **both** Android presets of `export_presets.cfg`,
and `version/name` to match. Google Play refuses a version code it has already
seen. Code 1 (1.0.0) is used up; the presets are now at 2 (1.0.1).

```bash
export JAVA_HOME=$(readlink -f $(which java) | sed 's|/bin/java||')
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$HOME/.android/vlak3d-upload.keystore"
export GODOT_ANDROID_KEYSTORE_RELEASE_USER="vlak3d-upload"
export GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD="<your password>"

godot --headless --path . --export-release "Android AAB" build/vlak3d-release.aab
```

Note `--export-release`, not `--export-debug`. The `Android AAB` preset has
`gradle_build/use_gradle_build=true` and `gradle_build/export_format=1`, which
require the Android build template in `android/` (already installed; it is
gitignored and regenerable from `android_source.zip` in the export templates).

## Verifying before upload

```bash
# Should print your name, not "CN=Android Debug"
unzip -p build/vlak3d-release.aab META-INF/VLAK3D-U.RSA | keytool -printcert | grep Owner

# Structural check
java -jar ~/Android/Sdk/bundletool-all.jar validate --bundle=build/vlak3d-release.aab
```

## Sideloading a test APK

The APK build is still debug-signed, which is fine for `adb install` but not
for the store:

```bash
godot --headless --path . --export-debug "Android" build/vlak3d.apk
adb install -r build/vlak3d.apk
```

## iOS

### What you cannot do on Linux

Godot can generate the **Xcode project** on any platform, but turning that into
an installable `.ipa` requires **Xcode on macOS**. There is no way around this;
Apple's toolchain is Mac-only. So the flow is two-stage: export here, build
there. (You can also just do both stages on the Mac.)

You also need an **Apple Developer Program** membership (99 USD/year). Without
it you can run on your own device for 7 days at a time, but you cannot ship.

### 1. Get your Team ID

Sign in at <https://developer.apple.com/account> → **Membership details**.
The Team ID is a 10-character string like `A1B2C3D4E5`.

Godot refuses to export without it — the error is:

    ERROR: Cannot export project with preset "iOS" due to configuration errors:
    App Store Team ID not specified.

### 2. Set it in the export preset

The repository contains `export_presets.cfg.template` with a placeholder. Copy
it and fill in your Team ID:

```bash
cp export_presets.cfg.template export_presets.cfg
```

Then edit `export_presets.cfg`, under `[preset.1.options]`:

```ini
application/app_store_team_id="A1B2C3D4E5"
application/bundle_identifier="cz.tomecek.vlak3d"
```

The real `export_presets.cfg` is gitignored to keep your Team ID out of the
repository.

The bundle identifier must match an App ID registered to your team. Create one
at **Certificates, Identifiers & Profiles → Identifiers** if it does not exist.

### 3. Export the Xcode project

```bash
mkdir -p build/ios
godot --headless --path . --export-release "iOS" build/ios/vlak3d.xcodeproj
```

This writes an Xcode project plus the packaged game data. Copy the whole
`build/ios/` directory to the Mac.

### 4. Build on the Mac

```bash
open build/ios/vlak3d.xcodeproj
```

In Xcode:

1. Select the project → **Signing & Capabilities** → tick *Automatically manage
   signing* and pick your team.
2. Set the deployment target if prompted (Godot 4.7 requires iOS 12+).
3. **Product → Archive**, then **Distribute App → App Store Connect**.

For a quick on-device test instead, select your iPhone as the run target and
press ⌘R.

### 5. App Store Connect

Create the app at <https://appstoreconnect.apple.com> with the same bundle
identifier, then upload the archive from Xcode's Organizer.

Assets you will need there:

- **1024×1024 icon, no alpha channel** — `assets/icon_ios_1024.png`.
  App Store Connect rejects icons containing transparency, even fully opaque
  ones, which is why this is a separate file from the Android icon.
- **Screenshots** — `build/store/` holds 1920×1080 landscape shots. Apple wants
  device-specific sizes (6.9" and 6.5" iPhone at minimum); rescale or re-capture
  with `--resolution` to match.
- **Privacy policy URL** — <https://tomeczech.cz/privacy-vlak3d.html>
- **Privacy nutrition label** — *Data Not Collected*. No App Tracking
  Transparency prompt is needed because the game does no tracking.

### Renderer note, worth deciding before you ship

`project.godot` sets:

```ini
renderer/rendering_method.mobile="gl_compatibility"
```

That override was added so the game would run on the Android emulator, whose
Vulkan swapchain cannot present. **It applies to every mobile platform,
including iOS**, where it means OpenGL ES — which Apple has deprecated in
favour of Metal. It still works and the App Store does not reject it, but
Godot's `mobile` renderer uses Metal and is the better long-term choice on
Apple hardware.

Options, in order of preference:

1. Set the override per-platform so Android keeps `gl_compatibility` and iOS
   uses `mobile`, if your Godot version supports an `.ios` feature-tag
   override for this setting — verify in the editor rather than assuming.
2. Drop the override entirely and use `mobile` everywhere. Real Android
   devices handle Vulkan fine; only the emulator does not, so you would lose
   emulator testing.
3. Leave it as-is. Simplest, works today, revisit if Apple removes OpenGL ES.

## Store assets

Generated into `build/store/` (gitignored): seven 1920x1080 screenshots, the
1024x500 feature graphic, the 512x512 icon, listing text in Czech and English,
and release notes. See `docs/superpowers/vlak3d-followups.md` for known issues.
