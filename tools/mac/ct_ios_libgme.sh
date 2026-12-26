#!/bin/bash
# Builds libgme for iOS as its own DYNAMIC framework (LGPL: a game links it at run time and anyone can swap it), packed as
#     source/GMChiptune_gml/extensions/GMChiptune/iOSSourceFromMac/libgme.zip   (libgme.xcframework: device + simulator)
# GMChiptune.yy lists it in iosThirdPartyFrameworkEntries with "embed": 1, so Xcode copies it into the app's Frameworks folder.
# GMChiptune's own iOS library (GMChiptune.xcframework, static) only calls libgme's C functions (gme.h).
#     bash tools/mac/ct_ios_libgme.sh [work folder]          (on a Mac with Xcode and cmake/ninja on PATH or in ~/tools/bin)
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${1:-${TMPDIR:-/tmp}/gmchiptune_ios_libgme}"
export PATH="$HOME/tools/bin:$PATH"
GME="$ROOT/source/GMChiptune_gml/extensions/GMChiptune/source/third_party/libgme"
OUTZIP="$ROOT/source/GMChiptune_gml/extensions/GMChiptune/iOSSourceFromMac/libgme.zip"
MIN=15.0   # GameMaker's own iOS minimum
VERSION=$(sed -n "s/.*Game_Music_Emu \([0-9.]*\) .*/\1/p" "$GME/gme/gme.h" | head -1)
rm -rf "$WORK"; mkdir -p "$WORK"

build() { # $1 = sdk (iphoneos|iphonesimulator), $2 = architectures
    local B="$WORK/build-$1"
    cmake -S "$GME" -B "$B" -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_SYSTEM_NAME=iOS -DCMAKE_OSX_SYSROOT="$1" \
        "-DCMAKE_OSX_ARCHITECTURES=$2" -DCMAKE_OSX_DEPLOYMENT_TARGET=$MIN \
        -DGME_BUILD_SHARED=ON -DGME_BUILD_STATIC=OFF -DGME_BUILD_FRAMEWORK=OFF -DGME_ZLIB=OFF -DGME_YM2612_EMU=Nuked \
        -DGME_BUILD_TESTING=OFF -DGME_BUILD_EXAMPLES=OFF \
        "-DCMAKE_CXX_FLAGS=-w -ffp-contract=off -ffile-prefix-map=$GME=libgme" > "$WORK/cmake-$1.log" 2>&1 \
        || { cat "$WORK/cmake-$1.log" | tail -20; exit 1; }
    cmake --build "$B" --target gme_shared >> "$WORK/cmake-$1.log" 2>&1 || { grep -E "error" "$WORK/cmake-$1.log" | head; exit 1; }
    # an iOS framework is a flat folder: the library (named like the framework) and Info.plist
    local F="$WORK/$1/libgme.framework"
    mkdir -p "$F"
    cp -L "$B/gme/libgme.dylib" "$F/libgme"
    install_name_tool -id @rpath/libgme.framework/libgme "$F/libgme"
    strip -x "$F/libgme"
    local PLAT=iPhoneOS; [ "$1" = iphonesimulator ] && PLAT=iPhoneSimulator
    cat > "$F/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key><string>en</string>
	<key>CFBundleExecutable</key><string>libgme</string>
	<key>CFBundleIdentifier</key><string>com.kaguva.gmchiptune.libgme</string>
	<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
	<key>CFBundleName</key><string>libgme</string>
	<key>CFBundlePackageType</key><string>FMWK</string>
	<key>CFBundleShortVersionString</key><string>$VERSION</string>
	<key>CFBundleVersion</key><string>$VERSION</string>
	<key>CFBundleSupportedPlatforms</key><array><string>$PLAT</string></array>
	<key>MinimumOSVersion</key><string>$MIN</string>
</dict>
</plist>
PLIST
}

build iphoneos arm64
build iphonesimulator "arm64;x86_64"
xcodebuild -create-xcframework -framework "$WORK/iphoneos/libgme.framework" -framework "$WORK/iphonesimulator/libgme.framework" \
    -output "$WORK/libgme.xcframework" > "$WORK/xcframework.log" 2>&1 || { cat "$WORK/xcframework.log"; exit 1; }
mkdir -p "$(dirname "$OUTZIP")"
rm -f "$OUTZIP"
(cd "$WORK" && zip -qry -X "$OUTZIP" libgme.xcframework)
echo "libgme $VERSION for iOS: $OUTZIP ($(wc -c < "$OUTZIP") bytes)"
for f in "$WORK"/libgme.xcframework/*/libgme.framework/libgme; do echo "  $(lipo -info "$f" | sed 's/.*: //') $(otool -D "$f" | tail -1) gme_ functions: $(nm -gU "$f" | grep -c ' _gme_')"; done
rm -rf "$WORK"
