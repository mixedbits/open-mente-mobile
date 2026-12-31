#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
relay=$(cd ../mente-relay && pwd)
"$relay/tools/native/build.sh" "$1"
node reader/build.mjs
case "$1" in
 ios)
    # Refuse concurrent builds and preserve any pre-existing local file.
    (set -C; cat reader/build/Reader.html > ios/OpenMente/Reader.html)
    trap 'unlink ios/OpenMente/Reader.html' EXIT
    xcodebuild -quiet -project ios/OpenMente.xcodeproj -scheme OpenMente -configuration Debug \
        -destination "platform=iOS Simulator,id=$2" -derivedDataPath "$PWD/ios/DerivedData" \
        SWIFT_ACTIVE_COMPILATION_CONDITIONS="DEBUG LOCAL_CHANNEL" \
        SWIFT_OBJC_BRIDGING_HEADER="$PWD/ios/SimulatorBridge.h" \
        OTHER_LDFLAGS="\"$relay/target/aarch64-apple-ios-sim/release/libmenterelay_simulator.a\"" build
    xcrun simctl install "$2" ios/DerivedData/Build/Products/Debug-iphonesimulator/OpenMente.app
    ;;
 android)
    case "$2" in emulator-*) ;; *) exit 1 ;; esac
    cd android
    mkdir -p app/build/simulatorJni/arm64-v8a
    cp "$relay/target/aarch64-linux-android/release/libmenterelay_simulator.so" app/build/simulatorJni/arm64-v8a/
    mkdir -p app/build/reader
    cp ../reader/build/Reader.html app/build/reader/
    ./gradlew :app:assembleDebug "-PlocalChannel=$PWD/app/build/simulatorJni"
    adb -s "$2" install -r app/build/outputs/apk/debug/app-debug.apk
    ;;
esac
