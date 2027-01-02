---
name: openmente-android-emulator
description: Build, install and test OpenMente Mobile locally on the Android Emulator on an Apple silicon Mac. Use for Android AVD, adb or Gradle emulator requests, local MenteRelay pairing and native lesson reader checks. Excludes physical devices and hosted deployments.
---

# OpenMente on Android Emulator

Use the local debug channel. For a simple launch of an existing install, skip rebuilding if appropriate. For a UI or sync test prefer the disposable two-lesson demo. A plain sample screen or reachable relay alone cannot establish that lesson transfer works.

## Check the inputs

Start inside this mobile checkout with Node 24 available. The build resolves ../mente-relay and ../open-mente by directory, even if a newer branch exists elsewhere. Verify all three revisions and dirty files before attributing results. Use a matched sibling layout if testing other worktrees. Read the checkout's README and scripts/build-local.sh if the workflow changed.

```sh
cd "$(git rev-parse --show-toplevel)" || exit 1
test -x scripts/build-local.sh || exit 1
for repo in . ../mente-relay ../open-mente; do
  git -C "$repo" status -sb
  git -C "$repo" log -1 --oneline
done
if command -v nvm >/dev/null 2>&1; then nvm use 24 || exit 1; fi
node -v
openssl version
rustup target list --installed
export ANDROID_HOME="${ANDROID_HOME:-$HOME/Library/Android/sdk}"
export JAVA_HOME="${JAVA_HOME:-/Applications/Android Studio.app/Contents/jbr/Contents/Home}"
export PATH="$JAVA_HOME/bin:$ANDROID_HOME/platform-tools:$ANDROID_HOME/emulator:$PATH"
java -version
ls "${ANDROID_NDK_HOME:-$ANDROID_HOME/ndk/28.2.13676358}/toolchains/llvm/prebuilt/darwin-x86_64/bin/aarch64-linux-android24-clang"
emulator -list-avds
adb devices | grep '^emulator-' || true
```

Use Node 24, OpenSSL 3 and Rust target `aarch64-linux-android`. Install missing target with `rustup target add aarch64-linux-android`. Check the desktop workspace dependencies and relay node_modules first. If missing, follow desktop setup and run npm ci in the relay. Keep the same environment across tool calls.

## Select and install

Prefer an existing matching ARM64 emulator. If needed set AVD to a name from the list and launch it using `emulator -avd "$AVD"` in a separate long-lived session. Check adb devices again and use `adb -s "$ANDROID_SERIAL" emu avd name` to disambiguate. Set ANDROID_SERIAL explicitly to the selected emulator serial. Never default to a connected phone.

```sh
(
  case "$ANDROID_SERIAL" in emulator-[0-9]*) ;; *) exit 1 ;; esac
  for n in {1..90}; do
    [ "$(adb -s "$ANDROID_SERIAL" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = 1 ] && break
    sleep 2
  done
  [ "$(adb -s "$ANDROID_SERIAL" shell getprop sys.boot_completed | tr -d '\r')" = 1 ] || exit 1
  adb -s "$ANDROID_SERIAL" shell getprop ro.product.cpu.abilist | grep -q arm64-v8a || exit 1
  scripts/build-local.sh android "$ANDROID_SERIAL" &&
    adb -s "$ANDROID_SERIAL" shell pm path io.mixedbits.openmente.mobile
)
```

Use zsh or bash. Stop on failure. The script bundles the ARM64 library and reader and installs with adb install -r. A signature conflict needs a compatible signing key or separate AVD. Avoid uninstalling or wiping data. For an existing install use `adb -s "$ANDROID_SERIAL" shell am start -W -n io.mixedbits.openmente.mobile/.MainActivity`.

## Test a local transfer

Check port 8787 with `lsof -nP -iTCP:8787 -sTCP:LISTEN`. Use one launcher at a time. Identify an existing listener before touching it. For both platforms, build each app in sequence and pass both "ios:$IOS_ID" and "android:$ANDROID_SERIAL" to the same launcher. Keep the launcher in an interactive terminal.

```sh
(cd ../mente-relay && cargo build --locked --bin desktop-check) &&
  node scripts/demo-library.mjs "android:$ANDROID_SERIAL"
```

The fixture uses a temporary desktop workspace. Verify two classes arrive. Open **Matrices as linear maps**, check rendered math and table, then **Rotation about a pivot** and test animation, pause and expand. Check navigation and scroll retention where supported. Press Enter in the launcher only when testing learner switch. Confirm the old library clears in the foreground. Stop this launcher with Ctrl+C when finished, or leave it running if the user wants to try it. Re-run for a fresh invitation.

Other modes from ../mente-relay, selected by intent

- Quick synthetic pairing and reconnect — `env -u OM_LOCAL_CARD npm run dev -- "android:$ANDROID_SERIAL"`. Check the local relay sample label and reveal the explanation. Refresh alone tests connectivity.
- Personal lessons — only for a requested private local test, verify the learner and workspace, then `OM_LOCAL_CARD=lessons npm run dev -- "android:$ANDROID_SERIAL"`. This is a bounded snapshot. Relaunch to refresh. Avoid logging titles or capturing private screens. Close private views before sharing.
- Persistent approval — only when requested, use `npm run dev -- --devices` to inspect existing approvals first. With the intended set, add --remember before targets in the chosen command. After restart replace targets and --remember with --resume using the same workspace and mode. Resume can include other platforms. Do not replace or forget existing approvals without authorization.

If the app only shows samples, inspect `adb -s "$ANDROID_SERIAL" reverse --list` for tcp:8787. The launcher provisions the public certificate and sets up reverse forwarding. Resolve conflicts without overwriting unrelated mappings. Remove only a mapping created for this run after stopping, with `adb -s "$ANDROID_SERIAL" reverse --remove tcp:8787`. For synthetic visual checks use `adb -s "$ANDROID_SERIAL" exec-out screencap -p > "$TMPDIR/om-$ANDROID_SERIAL-$$.png"` and inspect it.

For reader regressions also run `node reader/build.mjs && ../open-mente/node_modules/.bin/tsc -p reader && node reader/test.mjs` from mobile. Report the device, revisions, mode, observed UI, untested steps and any process left running. Browser tests cannot confirm native pairing.
