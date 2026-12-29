#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
swift build -c release --product SmartIBANDemo
bin=$(swift build -c release --show-bin-path)
app="$PWD/build/SmartIBAN.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp artwork/SmartIBAN.icns "$app/Contents/Resources/"
cp "$bin/SmartIBANDemo" "$app/Contents/MacOS/"
ditto "$bin/SmartIBANInput_SmartIBANInput.bundle" "$app/Contents/Resources/SmartIBANInput_SmartIBANInput.bundle"
cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>SmartIBANDemo</string>
<key>CFBundleIdentifier</key><string>app.smartiban.demo</string>
<key>CFBundleIconFile</key><string>SmartIBAN.icns</string>
<key>CFBundleName</key><string>SmartIBAN</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
</dict></plist>
PLIST
codesign --force --sign - "$app"
codesign --verify --deep --strict "$app"
echo "$app"
