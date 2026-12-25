#!/bin/bash
# Builds the signed APK and publishes it as a GitHub release, which the game then offers as an update.
#   1. raise config/version (project.godot) and version/code + version/name (export_presets.cfg)
#   2. write docs/releases/<version>.md
#   3. ANDROID_KEY=<keystore> ANDROID_KEY_USER=<alias> ANDROID_KEY_PASS=<password> tools/release.sh [--build-only]
# Every release needs the SAME key, otherwise Android refuses the update.
set -e; cd "$(dirname "$0")/.."
v=$(grep -oP 'config/version="\K[^"]+' project.godot); repo=$(grep -oP 'config/update_repo="\K[^"]+' project.godot)
[ "$v" = "$(grep -m1 -oP 'version/name="\K[^"]+' export_presets.cfg)" ] || { echo "Versionen in project.godot und export_presets.cfg sind verschieden"; exit 1; }
notes=docs/releases/$v.md; [ -s "$notes" ] || { echo "$notes fehlt"; exit 1; }
apk=build/aschenwacht-$v.apk; mkdir -p build; rm -f "$apk"
export GODOT_ANDROID_KEYSTORE_RELEASE_PATH=$ANDROID_KEY GODOT_ANDROID_KEYSTORE_RELEASE_USER=$ANDROID_KEY_USER GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=$ANDROID_KEY_PASS
godot --headless --export-release Android "$apk" 2>&1 | grep -iE 'error' || true
[ -s "$apk" ] || { echo "Export fehlgeschlagen"; exit 1; }
if command -v aapt2 >/dev/null; then aapt2 dump badging "$apk" 2>/dev/null | grep -q REQUEST_INSTALL_PACKAGES || { echo "Recht zum Installieren fehlt"; exit 1; }; fi
echo "gebaut: $apk"; [ "$1" = --build-only ] && exit 0
id=$(gh api "repos/$repo/releases" -f tag_name="v$v" -f name="Aschenwacht $v" -F body=@"$notes" -F draft=true --jq .id)
gh api --method POST -H "Content-Type: application/vnd.android.package-archive" "https://uploads.github.com/repos/$repo/releases/$id/assets?name=aschenwacht-$v.apk" --input "$apk" --jq .digest
gh api --method PATCH "repos/$repo/releases/$id" -F draft=false --jq .html_url   # visible only once the file is complete
