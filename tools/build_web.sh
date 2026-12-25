#!/bin/sh
# Builds what goes on the gh-pages branch, into web/.
set -e
cd "$(dirname "$0")/.."
rm -rf web && mkdir web
godot --headless --path game --import >/dev/null 2>&1 || true
godot --headless --path game --export-release Web ../web/index.html
cp web_src/config.js web_src/menu.js web_src/menu.css web_src/manifest.webmanifest web_src/icon-*.png game/fonts/GFSDidot-Regular.ttf game/fonts/OFL.txt web/
touch web/.nojekyll
VERSION=$(cat web_src/VERSION)
sed -i "s/__VERSION__/$VERSION/g" web/index.html
FILES=$(cd web && ls | grep -v '^sw.js$' | sed 's/^index\.html$//;s/.*/"&"/;s/^""$/".\/"/' | paste -sd, -)
BUILD=$VERSION-$(cd web && cat * | sha1sum | cut -c1-8)
sed "s/__BUILD__/$BUILD/;s|__FILES__|[$FILES]|" web_src/sw.js > web/sw.js
echo "web/ is version $BUILD"
