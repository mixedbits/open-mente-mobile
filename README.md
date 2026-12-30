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

**Local relay reachable** means the local Worker answered. The phone has no paired desktop session yet. The Rust startup exercise uses synthetic devices. Sample lessons, explanations and progress remain local. Release builds omit the probe.
