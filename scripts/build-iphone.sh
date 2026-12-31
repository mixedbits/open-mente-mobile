#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
relay=$(cd ../mente-relay && pwd)
(cd "$relay" && SDKROOT=$(xcrun --sdk iphoneos --show-sdk-path) IPHONEOS_DEPLOYMENT_TARGET=17.0 \
  cargo build --quiet --locked -p menterelay-simulator --target aarch64-apple-ios --release)
node reader/build.mjs
(set -C; cat reader/build/Reader.html > ios/OpenMente/Reader.html)
trap 'unlink ios/OpenMente/Reader.html' EXIT
xcodebuild -quiet -project ios/OpenMente.xcodeproj -scheme OpenMente -configuration Debug \
    -destination "platform=iOS,id=$1" -derivedDataPath "$PWD/ios/DerivedData/DeviceTest" \
    DEVELOPMENT_TEAM="$2" CODE_SIGN_STYLE=Automatic \
    SWIFT_ACTIVE_COMPILATION_CONDITIONS="DEBUG USB_CHANNEL" \
    SWIFT_OBJC_BRIDGING_HEADER="$PWD/ios/WiredBridge.h" \
    OTHER_LDFLAGS="\"$relay/target/aarch64-apple-ios/release/libmenterelay_simulator.a\"" build
if [ "${BUILD_ONLY:-0}" = 1 ]; then exit 0; fi
xcrun devicectl device install app --device "$1" ios/DerivedData/DeviceTest/Build/Products/Debug-iphoneos/OpenMente.app
