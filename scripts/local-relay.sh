#!/bin/sh
# Provision only the public, per-run test certificate to an installed debug app.
set -eu
app=io.mixedbits.openmente.mobile
root=$(cd "$(dirname "$0")/.." && pwd)
cert=${RELAY_CERT:-"$root/../mente-relay/target/simulator.der"}
if [ ! -s "$cert" ]; then
    echo "Start npm run dev in the sibling mente-relay checkout first." >&2
    exit 1
fi
openssl x509 -inform DER -in "$cert" -noout -checkend 0 >/dev/null
case "${1:-}" in
    ios)
        device=${2:-booted}
        data=$(xcrun simctl get_app_container "$device" "$app" data)
        mkdir -p "$data/Library/Caches"
        cp "$cert" "$data/Library/Caches/simulator.der"
        xcrun simctl launch --terminate-running-process "$device" "$app"
        ;;
    android)
        device=${2:-emulator-5554}
        case "$device" in emulator-*) ;; *) echo "Select an Android emulator." >&2; exit 1 ;; esac
        if ! adb -s "$device" reverse --list | grep -q ' tcp:8787 tcp:8787$'; then
            adb -s "$device" reverse --no-rebind tcp:8787 tcp:8787
        fi
        adb -s "$device" shell run-as "$app" mkdir -p cache
        adb -s "$device" shell -T "run-as $app sh -c 'cat > cache/simulator.der'" < "$cert"
        adb -s "$device" shell am start -S -W -n "$app/.MainActivity"
        ;;
    *) echo "Usage: scripts/local-relay.sh ios|android [simulator-id]" >&2; exit 1 ;;
esac
