#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $(uname -s) == Darwin ]] || { echo "Requires macOS"; exit 1; }
version=$(sw_vers -productVersion)
IFS=. read -r major minor _ <<< "$version"
if (( major < 14 || (major == 14 && minor < 2) )); then
    echo "Direct system audio requires macOS 14.2 or later."
    exit 1
fi
app="$PWD/build/LuminaEdge.app"
if pgrep -x LuminaEdge >/dev/null; then
    echo "Quit the running Lumina Edge from its menu bar first."
    exit 1
fi
# Keep the same local signature across launches and permission changes.
if [[ ! -f build/.lumina-tested || ! -x "$app/Contents/MacOS/LuminaEdge" ]]; then
    xcrun --sdk macosx --show-sdk-path
    sdk=$(xcrun --sdk macosx --show-sdk-version)
    IFS=. read -r major minor _ <<< "$sdk"
    if (( major < 14 || (major == 14 && minor < 4) )); then
        echo "Update Xcode Command Line Tools to use the macOS 14.4 SDK or later."
        exit 1
    fi
    swiftc Core/Rhythm.swift Core/PlaybackPolicy.swift Core/AudioWindow.swift Core/LightShow.swift Core/ScenePreset.swift Tests/RhythmTests.swift -o ./rhythm-tests
    ./rhythm-tests
    bash -e Scripts/build.sh
    test -x "$app/Contents/MacOS/LuminaEdge"
    codesign --force --sign - "$app"
    codesign --verify --strict "$app"
    touch build/.lumina-tested
fi
codesign --verify --strict "$app"
echo "Opening $app"
echo "Allow system audio recording when macOS asks. Screen video and microphone access are unnecessary."
open "$app"
