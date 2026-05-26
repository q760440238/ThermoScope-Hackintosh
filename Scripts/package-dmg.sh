#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="ThermoScope"
VERSION="1.0.0"
DMG_NAME="$APP_NAME-Hackintosh-$VERSION.dmg"
STAGING_DIR="$ROOT_DIR/dist/dmg-staging"
DMG_PATH="$ROOT_DIR/dist/$DMG_NAME"

cd "$ROOT_DIR"

"$ROOT_DIR/Scripts/build-app.sh" >/dev/null

rm -rf "$STAGING_DIR" "$DMG_PATH"
mkdir -p "$STAGING_DIR"

cp -R "$ROOT_DIR/dist/$APP_NAME.app" "$STAGING_DIR/$APP_NAME.app"
ln -s /Applications "$STAGING_DIR/Applications"
cp "$ROOT_DIR/INSTALL.md" "$STAGING_DIR/Install.txt"
cp "$ROOT_DIR/PRIVACY.md" "$STAGING_DIR/Privacy.txt"

hdiutil create \
  -volname "$APP_NAME Hackintosh" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH" >/dev/null

codesign --force --sign - "$DMG_PATH" >/dev/null 2>&1 || true

rm -rf "$STAGING_DIR"

echo "$DMG_PATH"
