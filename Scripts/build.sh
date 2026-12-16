#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

derived="$PWD/build/DerivedData"
options=(-project DailyReader.xcodeproj -scheme DailyReader -derivedDataPath "$derived")
xcodebuild "${options[@]}" -configuration Debug -destination "platform=macOS,arch=$(uname -m)" test
xcodebuild "${options[@]}" -configuration Release -destination 'generic/platform=macOS' build
app="$derived/Build/Products/Release/Daily Reader.app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" "$PWD/build/Daily Reader.zip"
printf 'Built %s\n' "$PWD/build/Daily Reader.zip"
