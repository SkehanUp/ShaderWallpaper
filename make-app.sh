#!/bin/bash
# Builds ShaderWallpaper.app (needed for "Launch at Login") and installs it to ~/Applications.
set -euo pipefail
cd "$(dirname "$0")"

swift build -c release

APP="$HOME/Applications/ShaderWallpaper.app"
pkill -x ShaderWallpaper 2>/dev/null || true
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp .build/release/ShaderWallpaper "$APP/Contents/MacOS/"
cp -R .build/release/ShaderWallpaper_ShaderWallpaper.bundle "$APP/Contents/Resources/"
cp assets/AppIcon.icns "$APP/Contents/Resources/"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>ShaderWallpaper</string>
    <key>CFBundleIdentifier</key><string>dev.local.ShaderWallpaper</string>
    <key>CFBundleIconFile</key><string>AppIcon</string>
    <key>CFBundleName</key><string>ShaderWallpaper</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>LSMinimumSystemVersion</key><string>13.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

codesign --force --sign - "$APP"
echo "Installed $APP"
open "$APP"
