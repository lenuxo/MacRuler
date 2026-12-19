#!/bin/sh
set -eu
cd "$(dirname "$0")"
export MACOSX_DEPLOYMENT_TARGET=26.0
mkdir -p MacRuler.app/Contents/MacOS
if [ ! -f MacRuler.app/Contents/Resources/MacRuler.icns ] || [ Assets/MacRuler.png -nt MacRuler.app/Contents/Resources/MacRuler.icns ]; then sh Assets/icon.sh; fi
swiftc -module-cache-path /tmp/ruler-swift-cache DisplayCatalog.swift Language.swift ScreenInfo.swift About.swift main.swift -o MacRuler.app/Contents/MacOS/MacRuler
codesign --force --sign - MacRuler.app
