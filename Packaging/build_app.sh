#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
DIST_DIR="$ROOT_DIR/dist"
APP_NAME="FlydigiHelper.app"
APP_DIR="$DIST_DIR/$APP_NAME"
ICONSET_DIR="$ROOT_DIR/.build/AppIcon.iconset"

cd "$ROOT_DIR"

echo "==> Building FlydigiHelperApp (release)..."
swift build -c release

BIN_DIR="$(swift build -c release --show-bin-path)"
EXEC_PATH="$BIN_DIR/FlydigiHelperApp"
BUNDLE_PATH="$BIN_DIR/FlydigiHelper_FlydigiHelperApp.bundle"

if [[ ! -f "$EXEC_PATH" ]]; then
  echo "Error: executable not found at $EXEC_PATH" >&2
  exit 1
fi

echo "==> Generating AppIcon.icns..."
rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"
SRC_ICON="$ROOT_DIR/Packaging/AppIcon1024.png"

for sz in 16 32 128 256 512; do
  sips -z $sz $sz "$SRC_ICON" --out "$ICONSET_DIR/icon_${sz}x${sz}.png" >/dev/null
  sz2=$((sz * 2))
  sips -z $sz2 $sz2 "$SRC_ICON" --out "$ICONSET_DIR/icon_${sz}x${sz}@2x.png" >/dev/null
done

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources"

cp "$EXEC_PATH" "$APP_DIR/Contents/MacOS/FlydigiHelperApp"
chmod +x "$APP_DIR/Contents/MacOS/FlydigiHelperApp"
cp "$ROOT_DIR/Packaging/Info.plist" "$APP_DIR/Contents/Info.plist"
printf "APPL????" > "$APP_DIR/Contents/PkgInfo"

if [[ -d "$BUNDLE_PATH" ]]; then
  cp -R "$BUNDLE_PATH" "$APP_DIR/Contents/Resources/"
fi

iconutil -c icns "$ICONSET_DIR" -o "$APP_DIR/Contents/Resources/AppIcon.icns"

echo "==> Ad-hoc codesigning with Bluetooth entitlement..."
codesign --force --deep --sign - --entitlements "$ROOT_DIR/Packaging/FlydigiHelper.entitlements" "$APP_DIR"

echo "==> Built: $APP_DIR"
