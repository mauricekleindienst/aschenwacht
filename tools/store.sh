#!/bin/bash
# Builds the bundle for the Play Store: build/ashwatch-<version>.aab. Without the updater and without internet access, for Android 16 (API 36).
#   UPLOAD_KEY=<keystore> UPLOAD_KEY_USER=<alias> UPLOAD_KEY_PASS=<password> tools/store.sh
# The upload key is NOT the key of the GitHub releases: Google refuses that one, and signs the game for the players itself.
# Needs in the Android SDK: platforms;android-36, build-tools;36.0.0 and Godot's export templates with android_source.zip.
set -e; cd "$(dirname "$0")/.."
v=$(grep -oP 'config/version="\K[^"]+' project.godot); t=$(godot --version | grep -oP '^[0-9.]+\.stable'); src=~/.local/share/godot/export_templates/$t/android_source.zip
if [ "$(cat android/.build_version 2>/dev/null)" != "$t" ]; then
	[ -s "$src" ] || { echo "$src is missing"; exit 1; }
	mkdir -p android/build; unzip -q -o "$src" -d android/build; touch android/.gdignore android/build/.gdignore; echo -n "$t" > android/.build_version
fi
chmod +x android/build/gradlew; sed -i "s/compileSdk         : 35/compileSdk         : 36/; s/buildTools         : '35.0.0'/buildTools         : '36.0.0'/" android/build/config.gradle
aab=build/ashwatch-$v.aab; mkdir -p build; rm -f "$aab"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$UPLOAD_KEY GODOT_ANDROID_KEYSTORE_RELEASE_USER=$UPLOAD_KEY_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$UPLOAD_KEY_PASS
godot --headless --export-release "Play Store" "$aab" > build/store.log 2>&1 || true
[ -s "$aab" ] || { grep -iE -A6 'error|went wrong' build/store.log | head -40; exit 1; }
python3 -I tools/check_aab.py "$aab"
