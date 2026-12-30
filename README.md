# OpenMente Mobile

Open a local sample class, read a lesson and reveal an explanation. Run the Debug scheme in [Xcode](ios/OpenMente.xcodeproj) or follow the [Android instructions](android/README.md). The sample classes work without a server.

## Check a local relay

1. Clone [MenteRelay](https://github.com/mixedbits/mente-relay) alongside this repository. Run `npm ci` and `npm run dev` there with Node 24, Rust and OpenSSL 3. Wait for the listening message.
2. Install the debug apps on a booted iOS Simulator and Android emulator. Put Xcode command line tools and Android platform tools on PATH.
3. From this checkout run either or both commands. When multiple simulators are booted, pass the device ID from `xcrun simctl list devices booted` or `adb devices` as a second argument.

```sh
scripts/local-relay.sh ios
scripts/local-relay.sh android
```

The script copies the current public certificate to the app cache and restarts the app. Android forwards emulator port 8787 to the Mac using adb reverse. To remove that mapping on the default emulator, run `adb -s emulator-5554 reverse --remove tcp:8787`. No system trust changes are needed.

Tap the relay status above **Up next** to repeat the HTTPS check. The status shows the last check. After a relay restart or cache reset, rerun the script. The certificate expires after one day. Restart the relay and repeat provisioning if it expires.

**Local relay reachable** means the local Worker answered. The readiness check alone does not pair a desktop. The Rust startup exercise uses synthetic devices. Sample lessons, explanations and progress remain local. Release builds omit the probe.

## Local desktop preview

Use trusted sibling checkouts of open-mente, mente-relay and open-mente-mobile on Apple silicon. Install the desktop workspace dependencies and run `npm ci` in mente-relay. Use Node 24, OpenSSL 3, Rust, Python 3 and the SDKs for the selected platforms. Android needs an ARM64 emulator, a JDK, platform tools on PATH and NDK 28.2.13676358 under ANDROID_HOME or a configured ANDROID_NDK_HOME.

Set IOS_ID from `xcrun simctl list devices booted` and ANDROID_SERIAL from `adb devices`. Stop any prior local relay. Run these commands from the mobile checkout. Omit the unused target, build and launch argument for a single platform.

```sh
rustup target add aarch64-apple-ios-sim aarch64-linux-android
scripts/build-local.sh ios "$IOS_ID"
scripts/build-local.sh android "$ANDROID_SERIAL"
cd ../mente-relay
npm run dev -- "ios:$IOS_ID" "android:$ANDROID_SERIAL"
```

Each app should show **Received from local desktop** and **Matrices as linear maps**. Open the lesson and reveal the answer. By default this tests pairing and immediate reconnect with a synthetic in-memory desktop class. The installed desktop app, personal data and saved progress stay separate. Pairing is disposable. Stop with Ctrl+C and repeat the final command to provision a new invitation. The refresh button only checks reachability. If pairing fails, check the selected simulator, rebuild the debug app and restart the relay.

### Read a full lesson

From the mobile checkout, run the following after building the debug apps and desktop-check binary. Use one or both simulator arguments. This creates a disposable workspace with two classes. Open **Matrices as linear maps** to check LaTeX and a table. Open **Rotation about a pivot** to pause, resume and expand a FigureFactory animation. Press Enter in the terminal to simulate a learner switch. Both apps should return to sample classes.

```sh
node scripts/demo-library.mjs "ios:$IOS_ID" "android:$ANDROID_SERIAL"
```

For an owner-authorized local read, run the following from the relay checkout. The desktop gateway uses `OPENMENTE_HOME` or the default local workspace. Do this only on a private machine and verify the simulator IDs first.

```sh
OM_LOCAL_CARD=lessons npm run dev -- "ios:$IOS_ID" "android:$ANDROID_SERIAL"
```

Search classes and lesson titles, filter by class or open a lesson. **Contents** jumps to a section. The first open of a lesson at the desktop check step jumps to its questions. Returning to the list remembers your place in memory. Warm-ups, practice and wrap-up remain on desktop. The reader reuses the desktop Markdown, KaTeX and FigureFactory components. Images from private source documents, plugin activities, grading, progress updates and tutor conversations stay on desktop. For a single card use `OM_LOCAL_CARD=read-only`.

Keep the launcher running. This is a one-time snapshot with a 1 MiB total limit. Larger libraries show an omitted lesson count. To refresh, stop and relaunch. A desktop watcher checks the selected learner every two seconds. The native apps check the pinned listener every three seconds and clear private views on disconnection. A brief switch between checks or app suspension can delay or prevent detection. Close the apps before sharing a simulator. This local test does not persist device trust.

### Reader checks

The build uses the installed dependencies of the sibling desktop checkout. The generated HTML stays out of Git and release builds. With Playwright Chromium and WebKit installed, run from the mobile repository.

```sh
node reader/build.mjs
../open-mente/node_modules/.bin/tsc -p reader
node reader/test.mjs
```

For an authorized private test, `OM_LOCAL_CARD=lessons node reader/check-local.mjs` opens each exported lesson offline in both engines and reports only counts. No course titles or screenshots are saved.
