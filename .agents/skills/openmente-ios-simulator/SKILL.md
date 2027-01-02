---
name: openmente-ios-simulator
description: Build, install and test OpenMente Mobile locally on the iOS Simulator on an Apple silicon Mac. Use for iPhone simulator, simctl or Xcode simulator requests, local MenteRelay pairing and native lesson reader checks. Excludes physical devices and hosted deployments.
---

# OpenMente on iOS Simulator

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
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
xcrun --sdk iphonesimulator --show-sdk-version
xcrun simctl list devices available
```

Use Node 24, OpenSSL 3 and Rust target `aarch64-apple-ios-sim`. Install missing target with `rustup target add aarch64-apple-ios-sim`. Check the desktop workspace dependencies and relay node_modules first. If missing, follow desktop setup and run npm ci in the relay. Keep the same environment across tool calls.

## Select and install

Set IOS_ID to the requested available iPhone simulator UDID, otherwise prefer a single booted iPhone. Use the explicit UDID throughout. If CoreSimulatorService refuses the sandbox connection, retry with host access before diagnosing the runtime.

```sh
xcrun simctl bootstatus "${IOS_ID:?select an iPhone simulator UDID}" -b
open -a Simulator --args -CurrentDeviceUDID "$IOS_ID"
scripts/build-local.sh ios "$IOS_ID" &&
  xcrun simctl get_app_container "$IOS_ID" io.mixedbits.openmente.mobile app
```

The script builds LOCAL_CHANNEL, embeds the reader temporarily and installs the Debug app. If ios/OpenMente/Reader.html exists, check for an active build or user file. Do not overwrite it. To launch without re-pairing use `xcrun simctl launch "$IOS_ID" io.mixedbits.openmente.mobile`.

## Test a local transfer

Check port 8787 with `lsof -nP -iTCP:8787 -sTCP:LISTEN`. Use one launcher at a time. Identify an existing listener before touching it. For both platforms, build each app in sequence and pass both "ios:$IOS_ID" and "android:$ANDROID_SERIAL" to the same launcher. Keep the launcher in an interactive terminal.

```sh
(cd ../mente-relay && cargo build --locked --bin desktop-check) &&
  node scripts/demo-library.mjs "ios:$IOS_ID"
```

The fixture uses a temporary desktop workspace. Verify two classes arrive. Open **Matrices as linear maps**, check rendered math and table, then **Rotation about a pivot** and test animation, pause and expand. Check navigation and scroll retention where supported. Press Enter in the launcher only when testing learner switch. Confirm the old library clears in the foreground. Stop this launcher with Ctrl+C when finished, or leave it running if the user wants to try it. Re-run for a fresh invitation.

Other modes from ../mente-relay, selected by intent

- Quick synthetic pairing and reconnect — `env -u OM_LOCAL_CARD npm run dev -- "ios:$IOS_ID"`. Check the local relay sample label and reveal the explanation. Refresh alone tests connectivity.
- Personal lessons — only for a requested private local test, verify the learner and workspace, then `OM_LOCAL_CARD=lessons npm run dev -- "ios:$IOS_ID"`. This is a bounded snapshot. Relaunch to refresh. Avoid logging titles or capturing private screens. Close private views before sharing.
- Persistent approval — only when requested, use `npm run dev -- --devices` to inspect existing approvals first. With the intended set, add --remember before targets in the chosen command. After restart replace targets and --remember with --resume using the same workspace and mode. Resume can include other platforms. Do not replace or forget existing approvals without authorization.

If the app only shows samples, verify the installed local build, selected UDID and relay session. For synthetic visual checks use `xcrun simctl io "$IOS_ID" screenshot "$TMPDIR/om-$IOS_ID-$$.png"` and inspect it.

For reader regressions also run `node reader/build.mjs && ../open-mente/node_modules/.bin/tsc -p reader && node reader/test.mjs` from mobile. Report the device, revisions, mode, observed UI, untested steps and any process left running. Browser tests cannot confirm native pairing.
