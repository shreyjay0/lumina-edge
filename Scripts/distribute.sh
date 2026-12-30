#!/bin/bash
set -euo pipefail

APP_NAME="LuminaEdge"
DMG_NAME="LuminaEdgeInstaller"
BUILD_DIR="build"
APP_PATH="$BUILD_DIR/$APP_NAME.app"
TEMP_DMG_DIR="build/dmg_temp"
DMG_FILE="$BUILD_DIR/$DMG_NAME.dmg"

echo "Building the application..."
UNIVERSAL_BUILD=1 ./Scripts/build.sh
codesign --force --sign - "$APP_PATH"
codesign --verify --strict "$APP_PATH"

if [ ! -d "$APP_PATH" ]; then
    echo "Error: App build failed."
    exit 1
fi

echo "Preparing DMG contents..."
rm -rf "$TEMP_DMG_DIR"
mkdir -p "$TEMP_DMG_DIR"

cp -R "$APP_PATH" "$TEMP_DMG_DIR/"
ln -s /Applications "$TEMP_DMG_DIR/Applications"

if [ -f "$APP_PATH/Contents/Resources/AppIcon.icns" ]; then
    cp "$APP_PATH/Contents/Resources/AppIcon.icns" "$TEMP_DMG_DIR/.VolumeIcon.icns"
    SetFile -a C "$TEMP_DMG_DIR" > /dev/null 2>&1 || true
fi

echo "Creating DMG image..."
rm -f "$DMG_FILE"

hdiutil create \
    -volname "$APP_NAME" \
    -srcfolder "$TEMP_DMG_DIR" \
    -ov \
    -format UDZO \
    "$DMG_FILE"

echo "Cleaning up..."
rm -rf "$TEMP_DMG_DIR"

echo "Success! Your installer is ready at: $DMG_FILE"
echo ""
echo "This local build is ad hoc signed and has no Apple notarization."
