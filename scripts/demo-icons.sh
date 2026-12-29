#!/bin/sh
set -eu
cd "$(dirname "$0")/../artwork"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
dwebp -quiet SmartIBAN.webp -o "$tmp/master.png"
resize() {
    sips -z "$1" "$1" "$tmp/master.png" --out "$2" >/dev/null
}
mkdir -p Assets.xcassets/AppIcon.appiconset "$tmp/SmartIBAN.iconset"
resize 1024 Assets.xcassets/AppIcon.appiconset/AppIcon.png
for n in 16 32 128 256 512; do
    resize "$n" "$tmp/SmartIBAN.iconset/icon_${n}x$n.png"
    resize "$((n*2))" "$tmp/SmartIBAN.iconset/icon_${n}x$n@2x.png"
done
iconutil -c icns "$tmp/SmartIBAN.iconset" -o SmartIBAN.icns

for label in Swift UIKit ObjC; do
    dest="Assets.xcassets/AppIcon$label.appiconset"
    mkdir -p "$dest"
    cp Assets.xcassets/AppIcon.appiconset/Contents.json "$dest/"
    dwebp -quiet "mobile/$label.webp" -o "$tmp/master.png"
    resize 1024 "$dest/AppIcon.png"
done

for label in View Compose; do
    dest="android-$label"
    mkdir -p "$dest/mipmap-xxxhdpi" "$dest/drawable-nodpi"
    dwebp -quiet "mobile/$label.webp" -o "$tmp/master.png"
    resize 192 "$dest/mipmap-xxxhdpi/ic_launcher.png"
    resize 432 "$dest/drawable-nodpi/smartiban.png"
done

for label in SwiftRunner UIKitRunner; do
    dest="runners/$label"
    mkdir -p "$dest"
    dwebp -quiet "mobile/$label.webp" -o "$tmp/master.png"
    resize 120 "$dest/Icon60@2x.png"
    resize 180 "$dest/Icon60@3x.png"
    resize 152 "$dest/Icon76@2x.png"
    resize 167 "$dest/Icon83.5@2x.png"
done
