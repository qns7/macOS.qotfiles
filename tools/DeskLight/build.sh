#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# build.sh [folder] — build DeskLight.app with the Command Line Tools only
#                     (swiftc + iconutil + codesign; no Xcode needed).
#
# Packaging as a real .app bundle (CFBundleIdentifier + LSUIElement=false +
# AppIcon.icns) lets yabai observe DeskLight natively so focus_follows_mouse
# autoraise works in both directions, and gives it a desk-lamp icon everywhere.
#
# Called by: install.sh
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
APP="${1:-.}/DeskLight.app"

STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT

NEW="$STAGE/DeskLight.app"
mkdir -p "$NEW/Contents/MacOS" "$NEW/Contents/Resources"

swiftc -O "$HERE/DeskLight.swift" -o "$NEW/Contents/MacOS/DeskLight"
cp "$HERE/Info.plist" "$NEW/Contents/Info.plist"
plutil -lint -s "$NEW/Contents/Info.plist"

ICONSET="$STAGE/AppIcon.iconset"
"$NEW/Contents/MacOS/DeskLight" --export-iconset "$ICONSET"
iconutil -c icns "$ICONSET" -o "$NEW/Contents/Resources/AppIcon.icns"

codesign --force --sign - --identifier com.q.DeskLight "$NEW" 2>/dev/null

mkdir -p "$(dirname "$APP")"
rm -rf "$APP"
mv "$NEW" "$APP"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$APP" 2>/dev/null || true
echo "  built      $APP"
