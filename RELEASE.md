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

## Store assets

Generated into `build/store/` (gitignored): seven 1920x1080 screenshots, the
1024x500 feature graphic, the 512x512 icon, listing text in Czech and English,
and release notes. See `docs/superpowers/vlak3d-followups.md` for known issues.
