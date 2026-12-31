#!/bin/sh
# Builds build/TeleftaiosFaros.apk, for trying out. It is not published anywhere.
# Needs java, apksigner and adb (on Ubuntu: apt install apksigner aapt adb).
# The key is never kept here: without GODOT_ANDROID_KEYSTORE_RELEASE_PATH, _USER and _PASSWORD it is signed with a
# throwaway key of this computer, and such an apk cannot be updated by one that has another key.
set -e
cd "$(dirname "$0")/.."
mkdir -p build
SDK=$ANDROID_HOME
if [ -z "$SDK" ]; then     # Ubuntu's tools, under the names Godot 4.8 looks for
	SDK=${XDG_DATA_HOME:-$HOME/.local/share}/faros-sdk
	mkdir -p "$SDK/build-tools" "$SDK/platforms/android-36" "$SDK/cmdline-tools/latest" "$SDK/ndk"     # the last ones are only looked for, the ready template needs none of them
	ln -sfn /usr/lib/android-sdk/platform-tools "$SDK/platform-tools"
	ln -sfn /usr/lib/android-sdk/build-tools/debian "$SDK/build-tools/36.1.0"
fi
KEY=${XDG_DATA_HOME:-$HOME/.local/share}/faros-trial.keystore
if [ -z "$GODOT_ANDROID_KEYSTORE_RELEASE_PATH" ]; then
	[ -f "$KEY" ] || keytool -genkeypair -keystore "$KEY" -storepass android -keypass android -alias androiddebugkey -dname "CN=Trial" -keyalg RSA -keysize 2048 -validity 9999 2>/dev/null
	export GODOT_ANDROID_KEYSTORE_RELEASE_PATH="$KEY" GODOT_ANDROID_KEYSTORE_RELEASE_USER=androiddebugkey GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD=android
fi
SETTINGS=$(ls "${XDG_CONFIG_HOME:-$HOME/.config}"/godot/editor_settings-4*.tres | tail -1)
sed -i '/^export\/android\/\(android\|java\)_sdk_path/d' "$SETTINGS"
printf 'export/android/android_sdk_path = "%s"\nexport/android/java_sdk_path = "%s"\n' \
	"$SDK" "$(dirname "$(dirname "$(readlink -f "$(command -v java)")")")" >> "$SETTINGS"
cp web_src/VERSION game/version.txt
godot --headless --path game --import >/dev/null 2>&1 || true
godot --headless --path game --export-release Android ../build/TeleftaiosFaros.apk
