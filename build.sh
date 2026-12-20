#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
out="$tmp/Dialed.app/Contents"
mkdir -p "$out/MacOS" "$out/Resources" build
cp -X Assets/* "$out/Resources/"
cp LICENSE "$out/Resources/"
cat > "$out/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Dialed</string>
<key>CFBundleIdentifier</key><string>io.github.oh-ashen-one.dialed.free</string>
<key>CFBundleName</key><string>Dialed</string>
<key>CFBundleIconFile</key><string>Dialed.icns</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>2</string>
<key>CFBundleShortVersionString</key><string>2.0.0</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
for arch in arm64 x86_64; do
  xcrun swiftc -swift-version 5 -target "$arch-apple-macosx14.0" -O -whole-module-optimization \
    Dialed.swift Interface.swift Groove.swift Pages.swift Session.swift StatusTurtle.swift -o "$tmp/$arch"
done
xcrun lipo -create "$tmp/arm64" "$tmp/x86_64" -output "$out/MacOS/Dialed"
codesign --force --sign - "$tmp/Dialed.app"
codesign --verify --deep --strict "$tmp/Dialed.app"
ditto -c -k --keepParent "$tmp/Dialed.app" build/Dialed.zip
shasum -a 256 build/Dialed.zip
