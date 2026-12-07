#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
swift build -c release
app=Trajta.app/Contents
mkdir -p "$app/MacOS" "$app/Resources"
swift -module-cache-path .build/icon-cache scripts/make-icon.swift
iconutil -c icns .build/Trajta.iconset -o "$app/Resources/Trajta.icns"
cp .build/release/Trajta "$app/MacOS/Trajta.new"
mv -f "$app/MacOS/Trajta.new" "$app/MacOS/Trajta"
cat > "$app/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>edu.local.albanian.Trajta</string>
<key>CFBundleName</key><string>Trajta</string>
<key>CFBundleExecutable</key><string>Trajta</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleIconFile</key><string>Trajta.icns</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
</dict></plist>
PLIST
codesign --force --sign - Trajta.app
