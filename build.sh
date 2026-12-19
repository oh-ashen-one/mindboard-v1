#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
out="$tmp/Mindboard.app/Contents"
mkdir -p "$out/MacOS"
cat > "$out/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Mindboard</string>
<key>CFBundleIdentifier</key><string>io.github.oh-ashen-one.mindboard.v1</string>
<key>CFBundleName</key><string>Mindboard</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleShortVersionString</key><string>1.0.0</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
export MACOSX_DEPLOYMENT_TARGET=14.0
xcrun swiftc -swift-version 5 -parse-as-library Mindboard.swift Session.swift -o "$out/MacOS/Mindboard"
codesign --force --sign - "$tmp/Mindboard.app"
codesign --verify --deep --strict "$tmp/Mindboard.app"
mkdir -p build
ditto -c -k --keepParent "$tmp/Mindboard.app" build/Mindboard.zip
echo "Built build/Mindboard.zip"
