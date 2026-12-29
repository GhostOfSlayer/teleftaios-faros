#!/bin/sh
# Builds the .exe and the zip that is given to players, into build/.
set -e
cd "$(dirname "$0")/.."
VERSION=$(cat web_src/VERSION)
rm -rf build && mkdir -p build/zip
cp web_src/VERSION game/version.txt
godot --headless --path game --import >/dev/null 2>&1 || true
godot --headless --path game --export-release Windows ../build/zip/TeleftaiosFaros.exe
cp LICENSE game/fonts/OFL.txt build/zip/
sed "s/__VERSION__/$VERSION/" tools/windows/DIAVASE-ME.txt > build/zip/DIAVASE-ME.txt
(cd build/zip && zip -q9 ../TeleftaiosFaros-windows.zip *)
