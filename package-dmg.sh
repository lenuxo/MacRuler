#!/bin/sh
set -eu
cd "$(dirname "$0")"
root=$PWD
mkdir -p build dist
stage=$(mktemp -d "$root/build/dmg.XXXXXX")
# Package a committed revision without touching the working app.
git archive "${1:-HEAD}" | tar -x -C "$stage"
cd "$stage"
sh build.sh
version=$(plutil -extract CFBundleShortVersionString raw MacRuler.app/Contents/Info.plist)
name="MacRuler-$version-$(uname -m).dmg"
swift -module-cache-path /tmp/ruler-swift-cache "$root/Assets/Installer.swift"
tiffutil -cathidpicheck bg1.png bg2.png -out background.tiff
uv run --no-project --with dmgbuild==2.0.0 dmgbuild -s "$root/Assets/dmg-settings.py" MacRuler "$name"
hdiutil verify "$name"
mv "$name" "$root/dist/$name"
echo "$root/dist/$name"
