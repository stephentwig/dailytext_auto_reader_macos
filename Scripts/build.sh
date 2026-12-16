#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

if [[ $# -gt 1 || ( $# -eq 1 && "$1" != --dmg ) ]]; then
    echo "Usage: $0 [--dmg]" >&2
    exit 2
fi

derived="$PWD/build/DerivedData"
options=(-project DailyReader.xcodeproj -scheme DailyReader -derivedDataPath "$derived")
xcodebuild "${options[@]}" -configuration Debug -destination "platform=macOS,arch=$(uname -m)" test
xcodebuild "${options[@]}" -configuration Release -destination 'generic/platform=macOS' build
app="$derived/Build/Products/Release/Daily Reader.app"
codesign --verify --deep --strict "$app"
ditto -c -k --keepParent "$app" "$PWD/build/Daily Reader.zip"
printf 'Built %s\n' "$PWD/build/Daily Reader.zip"

if [[ ${1:-} == --dmg ]]; then
    tools="$PWD/build/dmg-tools"
    if [[ ! -x "$tools/bin/python" ]]; then
        python3 -m venv "$tools"
    fi
    "$tools/bin/python" -m pip install --disable-pip-version-check --only-binary=:all: \
        dmgbuild==1.6.7 ds-store==1.3.4 mac-alias==2.2.4
    "$tools/bin/python" Scripts/package_dmg.py "$app"
fi
