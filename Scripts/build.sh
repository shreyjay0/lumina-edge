#!/bin/bash
set -e

APP_NAME="LuminaEdge"
VERSION="2.2.2"
BUILD_DIR="build"
CONTENTS_DIR="$BUILD_DIR/$APP_NAME.app/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

mkdir -p "$MACOS_DIR"
mkdir -p "$RESOURCES_DIR"

if [ -f "Assets/logo.png" ]; then
    cp "Assets/logo.png" "$RESOURCES_DIR/"
    mkdir -p "$RESOURCES_DIR/AppIcon.iconset"
    sips -s format png -z 16 16     Assets/logo.png --out "$RESOURCES_DIR/AppIcon.iconset/icon_16x16.png" > /dev/null 2>&1
    sips -s format png -z 32 32     Assets/logo.png --out "$RESOURCES_DIR/AppIcon.iconset/icon_16x16@2x.png" > /dev/null 2>&1
    sips -s format png -z 32 32     Assets/logo.png --out "$RESOURCES_DIR/AppIcon.iconset/icon_32x32.png" > /dev/null 2>&1
    sips -s format png -z 64 64     Assets/logo.png --out "$RESOURCES_DIR/AppIcon.iconset/icon_32x32@2x.png" > /dev/null 2>&1
    sips -s format png -z 128 128   Assets/logo.png --out "$RESOURCES_DIR/AppIcon.iconset/icon_128x128.png" > /dev/null 2>&1
    sips -s format png -z 256 256   Assets/logo.png --out "$RESOURCES_DIR/AppIcon.iconset/icon_128x128@2x.png" > /dev/null 2>&1
    sips -s format png -z 256 256   Assets/logo.png --out "$RESOURCES_DIR/AppIcon.iconset/icon_256x256.png" > /dev/null 2>&1
    sips -s format png -z 512 512   Assets/logo.png --out "$RESOURCES_DIR/AppIcon.iconset/icon_256x256@2x.png" > /dev/null 2>&1
    sips -s format png -z 512 512   Assets/logo.png --out "$RESOURCES_DIR/AppIcon.iconset/icon_512x512.png" > /dev/null 2>&1
    sips -s format png -z 1024 1024 Assets/logo.png --out "$RESOURCES_DIR/AppIcon.iconset/icon_512x512@2x.png" > /dev/null 2>&1
    iconutil -c icns "$RESOURCES_DIR/AppIcon.iconset" -o "$RESOURCES_DIR/AppIcon.icns"
    rm -rf "$RESOURCES_DIR/AppIcon.iconset"
fi

cat > "$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIdentifier</key>
    <string>com.user.luminaedge</string>
    <key>CFBundleName</key>
    <string>Lumina Edge</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>$VERSION</string>
    <key>CFBundleVersion</key>
    <string>$VERSION</string>
    <key>LSMinimumSystemVersion</key>
    <string>14.2</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSAudioCaptureUsageDescription</key>
    <string>Lumina Edge analyzes system audio locally to synchronize lighting with your music.</string>
    <key>LSUIElement</key>
    <string>1</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
</dict>
</plist>
EOF

sources=(
    main.swift
    Core/VisualizerState.swift Core/Color+Hex.swift Core/AppController.swift
    Core/AudioAnalyzer.swift Core/SystemAudio.swift Core/AudioWindow.swift
    Core/LightShow.swift Core/Rhythm.swift Core/PlaybackPolicy.swift Core/ScenePreset.swift
    UI/Stage.swift UI/SettingsView.swift UI/Components.swift UI/VisualizerView.swift
)
sdk=$(xcrun --show-sdk-path --sdk macosx)
if [[ "${UNIVERSAL_BUILD:-0}" == 1 ]]; then
    slices=$(mktemp -d)
    trap 'rm -rf "$slices"' EXIT
    for arch in arm64 x86_64; do
        swiftc -O -target "$arch-apple-macosx14.2" -sdk "$sdk" "${sources[@]}" -o "$slices/$arch"
    done
    lipo -create "$slices/arm64" "$slices/x86_64" -output "$MACOS_DIR/$APP_NAME"
else
    swiftc -O -target "$(uname -m)-apple-macosx14.2" -sdk "$sdk" "${sources[@]}" -o "$MACOS_DIR/$APP_NAME"
fi

echo "Build complete: $BUILD_DIR/$APP_NAME.app"
