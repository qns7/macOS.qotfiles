#!/bin/bash
# ─────────────────────────────────────────────────────────────────────────────
# build.sh [folder] — build DragScroll.app with the Command Line Tools only
#                     (clang + codesign; no Xcode needed). Default folder: .
#
# Same result as the Xcode project: one C file, the Info.plist from
# DragScroll/, ad-hoc signed. After replacing an installed copy, macOS asks
# for Accessibility access again (the signature changed).
#
# Called by: install.sh (when /Applications/DragScroll.app is missing)
# ─────────────────────────────────────────────────────────────────────────────
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
APP="${1:-.}/DragScroll.app"
# keep in step with DragScroll.xcodeproj
BUNDLE_ID=com.emreyolcu.DragScroll
VERSION=1.3.1
BUILD=5
MIN_MACOS=10.15

# build in a temp folder, replace the app only when everything worked: a
# failed build must not leave an empty DragScroll.app behind
STAGE=$(mktemp -d)
trap 'rm -rf "$STAGE"' EXIT
NEW="$STAGE/DragScroll.app"
mkdir -p "$NEW/Contents/MacOS"
clang -O2 -Wall -mmacosx-version-min="$MIN_MACOS" -framework ApplicationServices \
      "$HERE/DragScroll/main.c" -o "$NEW/Contents/MacOS/DragScroll"
sed -e "s/\$(DEVELOPMENT_LANGUAGE)/en/" \
    -e "s/\$(EXECUTABLE_NAME)/DragScroll/" \
    -e "s/\$(PRODUCT_BUNDLE_IDENTIFIER)/$BUNDLE_ID/" \
    -e "s/\$(PRODUCT_NAME)/DragScroll/" \
    -e "s/\$(PRODUCT_BUNDLE_PACKAGE_TYPE)/APPL/" \
    -e "s/\$(MARKETING_VERSION)/$VERSION/" \
    -e "s/\$(CURRENT_PROJECT_VERSION)/$BUILD/" \
    -e "s/\$(MACOSX_DEPLOYMENT_TARGET)/$MIN_MACOS/" \
    "$HERE/DragScroll/Info.plist" > "$NEW/Contents/Info.plist"
plutil -lint -s "$NEW/Contents/Info.plist"
codesign --force --sign - "$NEW"
mkdir -p "$(dirname "$APP")"
rm -rf "$APP"
mv "$NEW" "$APP"
echo "built $APP"
