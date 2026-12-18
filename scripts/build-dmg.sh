#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 <version>" >&2
  echo "Example: $0 0.2.0" >&2
  exit 1
fi

VERSION="$1"
if [[ ! "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+([.-][0-9A-Za-z.-]+)?$ ]]; then
  echo "Version must look like 0.2.0, 0.2.0-beta.1, or 0.2.0-rc.1." >&2
  exit 1
fi

APP_NAME="Breather"
PROJECT="Breather.xcodeproj"
SCHEME="Breather"
CONFIGURATION="Release"

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/build/ReleaseDerivedData"
ARCHIVES_DIR="$ROOT_DIR/build/Archives"
ARCHIVE_PATH="$ARCHIVES_DIR/$APP_NAME-$VERSION.xcarchive"
APP_PATH="$ARCHIVE_PATH/Products/Applications/$APP_NAME.app"
INTERMEDIATE_APP_PATH="$BUILD_DIR/Build/Intermediates.noindex/ArchiveIntermediates/$SCHEME/InstallationBuildProductsLocation/Applications/$APP_NAME.app"
DIST_DIR="$ROOT_DIR/dist"
DMG_PATH="$DIST_DIR/$APP_NAME-$VERSION.dmg"
MODULE_CACHE="$ROOT_DIR/build/ModuleCache"
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
DMG_ROOT=""
MOUNT=""

LAYOUT_PYTHON="$ROOT_DIR/build/dmg-tools/bin/python"
if [[ ! -x "$LAYOUT_PYTHON" ]]; then
  LAYOUT_PYTHON=python3
fi
if ! "$LAYOUT_PYTHON" -c 'import ds_store, mac_alias' 2>/dev/null; then
  echo "Install the DMG tools in a virtual environment (see README): python3 -m pip install ds-store==1.3.4 mac-alias==2.2.4" >&2
  exit 1
fi

cleanup() {
  local registered_app
  if [[ -n "$MOUNT" ]] && ! hdiutil detach "$MOUNT"; then
    echo "Could not detach $MOUNT. Preserving $DMG_ROOT for recovery." >&2
    return
  fi
  for registered_app in "$INTERMEDIATE_APP_PATH" "${DMG_ROOT:+$DMG_ROOT/contents/$APP_NAME.app}"; do
    if [[ -n "$registered_app" ]]; then
      "$LSREGISTER" -u "$registered_app" >/dev/null 2>&1 || true
    fi
  done

  if [[ -n "$DMG_ROOT" && -d "$DMG_ROOT" ]]; then
    case "$DMG_ROOT" in
      "$DIST_DIR"/.dmg-root.*) rm -rf "$DMG_ROOT" ;;
      *) echo "Refusing to clean unexpected DMG staging path: $DMG_ROOT" >&2 ;;
    esac
  fi
}
trap cleanup EXIT

mkdir -p "$ARCHIVES_DIR" "$DIST_DIR"
case "$ARCHIVE_PATH" in
  "$ARCHIVES_DIR"/Breather-*.xcarchive) rm -rf "$ARCHIVE_PATH" ;;
  *) echo "Refusing to replace unexpected archive path: $ARCHIVE_PATH" >&2; exit 1 ;;
esac

echo "==> Archiving $APP_NAME $VERSION ($CONFIGURATION)"
xcodebuild \
  -project "$ROOT_DIR/$PROJECT" \
  -scheme "$SCHEME" \
  -configuration "$CONFIGURATION" \
  -destination "generic/platform=macOS" \
  -archivePath "$ARCHIVE_PATH" \
  -derivedDataPath "$BUILD_DIR" \
  CLANG_MODULE_CACHE_PATH="$MODULE_CACHE" \
  archive

if [[ ! -d "$APP_PATH" ]]; then
  echo "Expected archived app was not found at: $APP_PATH" >&2
  exit 1
fi

APP_VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$APP_PATH/Contents/Info.plist")"
if [[ "$APP_VERSION" != "$VERSION" ]]; then
  echo "Archived app version $APP_VERSION does not match requested version $VERSION." >&2
  exit 1
fi

echo "==> Preparing DMG contents"
DMG_ROOT="$(mktemp -d "$DIST_DIR/.dmg-root.XXXXXX")"
CONTENTS="$DMG_ROOT/contents"
mkdir -p "$CONTENTS/.background"
ditto "$APP_PATH" "$CONTENTS/$APP_NAME.app"
ln -s /Applications "$CONTENTS/Applications"
cp "$ROOT_DIR/scripts/dmg-background.tiff" "$CONTENTS/.background/sky.tiff"

echo "==> Configuring Finder layout"
hdiutil create -volname "$APP_NAME" -fs HFS+ -srcfolder "$CONTENTS" \
  -format UDRW "$DMG_ROOT/layout.dmg"
hdiutil attach -nobrowse -noautoopen -mountpoint "$DMG_ROOT/mount" "$DMG_ROOT/layout.dmg"
MOUNT="$DMG_ROOT/mount"
"$LAYOUT_PYTHON" "$ROOT_DIR/scripts/dmg-layout.py" "$MOUNT"
hdiutil detach "$MOUNT"
MOUNT=""

echo "==> Creating $DMG_PATH"
hdiutil convert "$DMG_ROOT/layout.dmg" -format UDZO -o "$DMG_ROOT/final.dmg"
hdiutil verify "$DMG_ROOT/final.dmg"
codesign --verify --deep --strict --verbose=2 "$APP_PATH"
mv -f "$DMG_ROOT/final.dmg" "$DMG_PATH"

echo
echo "Done:"
echo "  $DMG_PATH"
echo
echo "Open it with:"
echo "  open \"$DMG_PATH\""
