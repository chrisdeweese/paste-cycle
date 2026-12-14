#!/bin/bash
# Build with Apple's tools only. No package downloads and no installation side effects.
set -euo pipefail
cd "$(dirname "$0")"
build="${BUILD_DIR:-$PWD/build}"
app="$build/Release/PasteCycle.app"
mkdir -p "$build/Release" "$build/PasteCycle.iconset"
work=$(mktemp -d "$build/assemble.XXXXXX")
trap 'rm -rf "$work"' EXIT
bundle="$work/PasteCycle.app"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"
cp Info.plist "$bundle/Contents/Info.plist"
for arch in arm64 x86_64; do
    xcrun swiftc -module-cache-path "$build/modules" -swift-version 5 -O \
        -target "${arch}-apple-macosx15.4" -module-name PasteCycle \
        Sources/*.swift -o "$work/$arch"
done
xcrun lipo -create "$work/arm64" "$work/x86_64" -output "$bundle/Contents/MacOS/PasteCycle"
xcrun swiftc -module-cache-path "$build/modules" Tools/Icon.swift -o "$work/icon"
"$work/icon" "$build/PasteCycle.iconset" "$bundle/Contents/Resources/PasteCycle.icns"
codesign --force --sign - --timestamp=none --options runtime "$bundle"
codesign --verify --deep --strict --verbose=2 "$bundle"
# Never merge stray files from an earlier build into the signed bundle.
if [[ -e "$app" ]]; then mv "$app" "$work/previous.app"; fi
mv "$bundle" "$app"
echo "Built $app"
