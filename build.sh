#!/bin/bash
set -eu
cd "$(dirname "$0")"
app=ScreenSelect.app
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.azu.ScreenSelect</string>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleName</key><string>ScreenSelect</string>
<key>CFBundleExecutable</key><string>ScreenSelect</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
swiftc -swift-version 6 -module-cache-path "$TMPDIR/screenselect-modules" -target "$(uname -m)-apple-macos14.0" -O Sources/*.swift -o "$app/Contents/MacOS/ScreenSelect"
codesign --force --sign - "$app"
