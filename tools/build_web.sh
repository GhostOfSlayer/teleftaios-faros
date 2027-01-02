#!/bin/sh
# Builds what goes on the gh-pages branch, into web/.
set -e
cd "$(dirname "$0")/.."
rm -rf web && mkdir web
cp web_src/VERSION game/version.txt
godot --headless --path game --import >/dev/null 2>&1 || true
godot --headless --path game --export-release Web ../web/index.html
godot --headless --path game --script ../tools/pack_nights.gd -- "$PWD/web"
cp web_src/config.js web_src/menu.js web_src/menu.css web_src/manifest.webmanifest web_src/icon-*.png game/fonts/GFSDidot-Regular.ttf game/fonts/OFL.txt web/
touch web/.nojekyll
VERSION=$(cat web_src/VERSION)
sed -i "s/__VERSION__/$VERSION/g" web/index.html
FILES=$(cd web && ls | grep -v '^sw.js$\|^film_n' | sed 's/^index\.html$//;s/.*/"&"/;s/^""$/".\/"/' | paste -sd, -)
BUILD=$VERSION-$(cd web && cat * | sha1sum | cut -c1-8)
sed "s/__BUILD__/$BUILD/;s|__FILES__|[$FILES]|" web_src/sw.js > web/sw.js

# What the computer version downloads when asked to update. Added last, so that the web
# version does not keep a copy of it. Raise MIN_EXE when project.godot changes, because a
# downloaded pack cannot change the settings inside an .exe already given out.
MIN_EXE=1.4.0
mkdir web/windows
godot --headless --path game --export-pack Windows ../web/windows/faros.pck
printf '{"version":"%s","engine":"4.8","min_exe":"%s","size":%s,"sha256":"%s"}\n' "$VERSION" "$MIN_EXE" \
	"$(wc -c < web/windows/faros.pck)" "$(sha256sum web/windows/faros.pck | cut -d' ' -f1)" > web/windows/version.json
echo "web/ is version $BUILD"
