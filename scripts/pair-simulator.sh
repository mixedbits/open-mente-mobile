#!/bin/sh
# Desktop child only. The invitation travels on stdin and an app-private FIFO.
set -eu
umask 077
app=io.mixedbits.openmente.mobile
launch=$(dirname "$0")/local-relay.sh
case "${3:-once}" in
    once|remember|return) mode=${3:-once} ;;
    wake) mode=return ;;
    *) exit 1 ;;
esac
sourceKind=sample
if [ -n "${OM_LOCAL_CARD:-}" ]; then sourceKind=desktop; fi
case "$1" in
    ios)
        dir=$(xcrun simctl get_app_container "$2" "$app" data)/Library/Caches
        mkdir -p "$dir"
        pipe="$dir/simulator.pipe"
        if [ -p "$pipe" ]; then unlink "$pipe"; fi
        mkfifo -m 600 "$pipe"
        if [ "${3:-}" != wake ]; then
            printf %s "$sourceKind" > "$dir/simulator.source"
            printf %s "$mode" > "$dir/simulator.mode"
            "$launch" "$1" "$2" </dev/null
        fi
        trap 'if [ "$?" != 0 ] && [ -p "$pipe" ]; then unlink "$pipe"; fi' EXIT
        python3 -c '
import os,sys,time,errno
buf=sys.stdin.buffer.read(437)
if len(buf)!=436: sys.exit(1)
for _ in range(160):
    try: fd=os.open(sys.argv[1],os.O_WRONLY|os.O_NONBLOCK|os.O_NOFOLLOW)
    except OSError as e:
        if e.errno!=errno.ENXIO: raise
        time.sleep(.05)
        continue
    import stat
    if not stat.S_ISFIFO(os.fstat(fd).st_mode): sys.exit(1)
    sys.exit(0 if os.write(fd,buf)==436 else 1)
sys.exit(1)' "$pipe"
        ;;
    android)
        case "$2" in emulator-*) ;; *) exit 1 ;; esac
        adb -s "$2" shell -n "run-as $app sh -c 'mkdir -p cache && (test ! -p cache/simulator.pipe || unlink cache/simulator.pipe) && mkfifo -m 600 cache/simulator.pipe'"
        if [ "${3:-}" != wake ]; then
            adb -s "$2" shell -n "run-as $app sh -c 'printf %s $sourceKind > cache/simulator.source && printf %s $mode > cache/simulator.mode'"
            "$launch" "$1" "$2" </dev/null
        fi
        if ! adb -s "$2" shell -T "run-as $app timeout 10 sh -c 'test -p cache/simulator.pipe && cat > cache/simulator.pipe'"; then
            adb -s "$2" shell -n "run-as $app sh -c 'test ! -p cache/simulator.pipe || unlink cache/simulator.pipe'"
            exit 1
        fi
        ;;
    *) exit 1 ;;
esac
