# OpenMente Mobile

Open a local sample class, read a lesson and reveal an explanation. Run the Debug scheme in [Xcode](ios/OpenMente.xcodeproj) or follow the [Android instructions](android/README.md). The sample classes work without a server.

## Local testing skills

On an Apple silicon Mac, use the [iOS Simulator skill](.agents/skills/openmente-ios-simulator/SKILL.md) or the [Android Emulator skill](.agents/skills/openmente-android-emulator/SKILL.md) to build the debug app and test lesson transfers with disposable data. In Codex, invoke `$openmente-ios-simulator` or `$openmente-android-emulator` from this checkout.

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

Each app should show **Sample lesson · Local relay** and **Matrices as linear maps**. Open the lesson and reveal the answer. By default this tests pairing and immediate reconnect with a synthetic in-memory desktop class. The installed desktop app, personal data and saved progress stay separate. This command uses disposable pairing. Stop with Ctrl+C and repeat the final command to provision a new invitation. The refresh button only checks reachability. If pairing fails, check the selected simulator, rebuild the debug app and restart the relay.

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

Keep the launcher running. This is a one-time snapshot with a 1 MiB total limit. Larger libraries show an omitted lesson count. To refresh, stop and relaunch. A desktop watcher checks the selected learner every two seconds. The native apps check the pinned listener every three seconds and clear private views on disconnection. A brief switch between checks or app suspension can delay or prevent detection. Close the apps before sharing a simulator. Use the opt-in commands below for persistent trust.

### Remember local simulators

Run the following commands from the sibling MenteRelay checkout on a private Mac with matching local debug builds. Start the simulators and confirm the selected learner first. The first command explicitly approves one installation per platform. Omit an unused target. To test against the synthetic single lesson, omit `OM_LOCAL_CARD=lessons` from both commands.

```sh
OM_LOCAL_CARD=lessons npm run dev -- --remember "ios:$IOS_ID" "android:$ANDROID_SERIAL"
```

Leave the launcher running. Close and reopen an approved app to fetch a new encrypted snapshot. After stopping the launcher with Ctrl+C, run this command in the same workspace to resume without entering device IDs.

```sh
OM_LOCAL_CARD=lessons npm run dev -- --resume
```

From a second terminal in the relay checkout, use `npm run dev -- --devices` to list approved platforms. Use `npm run dev -- --forget ios`, `--forget android` or `--forget all` to revoke access. Any change ends the current listener. Resume the remaining approvals. To replace or add an installation, forget the set and explicitly approve the intended set again. Use a new approval after reinstall, restore, a missing key or workspace changes. Concurrent trust edits fail closed. Retry after the other command finishes.

The simulator pipe replaces scanning a QR code in this local workflow. macOS Keychain holds the approved public keys, target selection and learner binding. iOS uses a device-only Keychain item and a separate installation marker excluded from backup. Android wraps its signing seed with an Android Keystore AES-GCM key and stores the ciphertext in the no-backup directory. The relay Worker sees no private keys. New Noise keys, invitations and grants are generated for each transfer. The local launcher checks revocation every two seconds. Polling can miss brief changes and suspended apps may clear later. Stop testing before sharing a device. Physical-device pairing and production recovery remain separate work.

### Reader checks

The build uses the installed dependencies of the sibling desktop checkout. The generated HTML stays out of Git and release builds. With Playwright Chromium and WebKit installed, run from the mobile repository.

```sh
node reader/build.mjs
../open-mente/node_modules/.bin/tsc -p reader
node reader/test.mjs
```

For an authorized private test, `OM_LOCAL_CARD=lessons node reader/check-local.mjs` opens each exported lesson offline in both engines and reports only counts. No course titles or screenshots are saved.

### USB iPhone debug reader

Use matching sibling checkouts of mente-relay and open-mente with desktop web dependencies installed. Set IPHONE_UDID to the physical phone UDID from Xcode and TEAM_ID to the signing team with a working development profile. Pair and unlock the iPhone, enable Developer Mode and keep the cable connected.

```sh
rustup target add aarch64-apple-ios
scripts/build-iphone.sh "$IPHONE_UDID" "$TEAM_ID"
cd ../mente-relay
OM_LOCAL_CARD=lessons npm run dev -- "iphone:$IPHONE_UDID"
```

Repeat the last command to reconnect. Only the USB debug build includes this read-only preview. Switching away hides the reader in memory. Return within a minute of the last successful probe to resume in place after a fresh connection check. Failure or expiry clears the view when the app runs again. Launching from the icon shows samples. This workflow has no Wi-Fi listener or saved phone credentials.

For local development, set `BUILD_ONLY=1` to skip installation. Test the session state without a device using the following commands.

```sh
mkdir -p ios/DerivedData
xcrun swiftc -D DEBUG -D USB_SESSION_TEST ios/OpenMente/WiredSession.swift scripts/test-wired.swift -o ios/DerivedData/test-wired
ios/DerivedData/test-wired
```
