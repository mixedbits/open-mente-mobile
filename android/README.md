# OpenMente for Android

Open this directory in Android Studio. Use the bundled JDK, Android SDK 37 and an emulator running API 24 or later. Choose the app configuration and press Run.

From this directory, with the JDK and Android SDK configured and one emulator running, use the Gradle wrapper and Android platform tools.

```sh
./gradlew :app:installDebug
adb shell am start -n io.mixedbits.openmente.mobile/.MainActivity
```

The app opens the same three sample classes as iOS. Tap a card to read the lesson, reveal its explanation, then use Back to return to the list. The opened card should say Continue lesson. Switch the emulator between light and dark themes to check both palettes.

Run `python3 scripts/theme.py` from the repository root with a sibling OpenMente desktop checkout to regenerate colors for both platforms. The logo and its notices are shared with the iOS sample.

Debug builds can check a loopback relay. Follow the [local desktop preview](../README.md#local-desktop-preview) to include the Rust library and pair an emulator. Release builds omit the bridge.
