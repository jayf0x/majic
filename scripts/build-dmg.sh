#!/bin/bash
# Builds Mejic.app bundle and packages it into a DMG.
# Usage: ./scripts/build-dmg.sh [version]
set -e
cd "$(dirname "$0")/.."

VERSION="${1:-0.1.0}"
BINARY=".build/release/Mejic"
APP_NAME="Mejic.app"
DMG_NAME="Mejic-${VERSION}.dmg"
STAGING_DIR="$(mktemp -d)"

echo "→ Building release binary..."
swift build -c release

echo "→ Creating app bundle..."
APP_DIR="${STAGING_DIR}/${APP_NAME}"
mkdir -p "${APP_DIR}/Contents/MacOS"

cp "$BINARY" "${APP_DIR}/Contents/MacOS/Mejic"
chmod +x "${APP_DIR}/Contents/MacOS/Mejic"

# Write Info.plist with version substituted
sed "s/VERSION_PLACEHOLDER/${VERSION}/g" scripts/Info.plist > "${APP_DIR}/Contents/Info.plist"

# Add symlink to /Applications for drag-to-install
ln -s /Applications "${STAGING_DIR}/Applications"

echo "→ Creating DMG..."
hdiutil create \
    -volname "Mejic ${VERSION}" \
    -srcfolder "$STAGING_DIR" \
    -ov \
    -format UDZO \
    "$DMG_NAME"

rm -rf "$STAGING_DIR"
echo "✓ Created ${DMG_NAME}"
