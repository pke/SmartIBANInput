#!/bin/sh
set -eu
# Xcode creates the XCTest host after target build phases, using its own plist.
runner="$BUILT_PRODUCTS_DIR/DemoTests-Runner.app"
plist="$runner/Info.plist"
[ -f "$plist" ] || exit 0
[ "$(plutil -extract CFBundleIdentifier raw "$plist")" = "$PRODUCT_BUNDLE_IDENTIFIER.xctrunner" ] || exit 0
icons="$SRCROOT/../artwork/runners/$1"
# Scheme post-actions may lack EXPANDED_CODE_SIGN_IDENTITY. Use the same
# certificate as the embedded test bundle on devices.
identity=-
if [ "$PLATFORM_NAME" = iphoneos ] && [ "${CODE_SIGNING_ALLOWED:-YES}" = YES ]; then
    tmp=$(mktemp -d)
    trap 'rm -rf "$tmp"' EXIT
    codesign -d --extract-certificates="$tmp/cert" "$runner/PlugIns/DemoTests.xctest"
    identity=$(shasum -a 1 "$tmp/cert0" | cut -d ' ' -f1)
    [ -n "$identity" ] || exit 1
fi
cp "$icons/"*.png "$runner/"
plutil -replace CFBundleIcons -json '{"CFBundlePrimaryIcon":{"CFBundleIconFiles":["Icon60"]}}' "$plist"
plutil -replace 'CFBundleIcons~ipad' -json '{"CFBundlePrimaryIcon":{"CFBundleIconFiles":["Icon76","Icon83.5"]}}' "$plist"
if [ "${CODE_SIGNING_ALLOWED:-YES}" = YES ]; then
    codesign --force --sign "$identity" --preserve-metadata=identifier,entitlements,flags,runtime --timestamp=none "$runner"
fi
