#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
icons="$work/MacRuler.iconset"
mkdir -p "$icons" MacRuler.app/Contents/Resources
for n in 16 32 128 256 512; do
    sips -z "$n" "$n" Assets/MacRuler.png --out "$icons/icon_${n}x${n}.png" >/dev/null
    double=$((n*2))
    sips -z "$double" "$double" Assets/MacRuler.png --out "$icons/icon_${n}x${n}@2x.png" >/dev/null
done
iconutil -c icns "$icons" -o MacRuler.app/Contents/Resources/MacRuler.icns
