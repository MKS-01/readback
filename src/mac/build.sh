#!/bin/bash
# Build ReadBack.app into src/mac/build/. Usage: ./build.sh [release|debug]
set -euo pipefail
cd "$(dirname "$0")"
CONFIG="${1:-release}"
ROOT="$(cd ../.. && pwd)"
APP="build/ReadBack.app"

swift build -c "$CONFIG"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$(swift build -c "$CONFIG" --show-bin-path)/Readback" "$APP/Contents/MacOS/"
cp -R Resources/Fonts "$APP/Contents/Resources/"
cp Resources/Info.plist "$APP/Contents/"
"$(swift build -c "$CONFIG" --show-bin-path)/MakeIcon" build/AppIcon.iconset
iconutil -c icns build/AppIcon.iconset -o "$APP/Contents/Resources/AppIcon.icns"

VERSION="$(sed -n 's/^version = "\(.*\)"/\1/p' "$ROOT/pyproject.toml")"
plutil -replace CFBundleShortVersionString -string "$VERSION" "$APP/Contents/Info.plist"
# The server's default library sits beside the repo; Settings can point elsewhere.
plutil -replace RBLibraryDir -string "$(dirname "$ROOT")/readback-audio-db" "$APP/Contents/Info.plist"
plutil -replace RBRepoDir -string "$ROOT" "$APP/Contents/Info.plist"
codesign --force --sign - "$APP"
echo "Built $PWD/$APP"
