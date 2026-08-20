#!/bin/sh
# Android (Waydroid) takeover for the reMarkable Paper Pro.
# Runs inside the android-app systemd unit (see appload-launch.sh).
# Exit from inside Android: toggle AIRPLANE MODE ON in quick settings.
# Escape hatch: ssh rm 'systemctl stop android-app'  (ExecStopPost restarts xochitl).

WD=/home/root/waydroid
ENTER=$WD/enter.sh
BRIDGE_PID=

log() { echo "android-app: $*"; }

cleanup() {
    log "teardown"
    # Let the bridge shut the panel down CLEANLY (it drives the panel to a
    # safe state on TERM; takes 5-10 s). A SIGKILL here leaves the panel
    # wedged - xochitl then crash-loops on SWTCON into an emergency reboot.
    for p in $(pgrep einkbridge); do kill "$p" 2>/dev/null; done
    for i in $(seq 1 60); do [ -z "$(pgrep einkbridge)" ] && break; sleep 0.5; done
    for p in $(pgrep einkbridge); do kill -9 "$p" 2>/dev/null; done
    sleep 1
    $ENTER /bin/bash -c 'export XDG_RUNTIME_DIR=/run/user/0 WAYLAND_DISPLAY=wayland-0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/0/bus
        timeout 40 waydroid session stop 2>/dev/null
        timeout 40 waydroid container stop 2>/dev/null
        for p in $(pgrep -f "/usr/bin/[w]aydroid"); do kill $p 2>/dev/null; done
        for p in $(pgrep -x labwc); do kill $p 2>/dev/null; done' 2>/dev/null
    sleep 2
    rm -f /tmp/epframebuffer.lock
    for c in /sys/devices/system/cpu/cpu[0-3]/cpufreq/scaling_governor; do echo schedutil > "$c"; done
    echo quill-takeover > /sys/power/wake_unlock 2>/dev/null
    :   # keep the unit's exit status clean even if the last write failed
}
# BusyBox ash resumes after a trapped signal - the handler must exit itself.
trap 'cleanup; trap - EXIT; exit 143' INT TERM
trap cleanup EXIT

echo quill-takeover > /sys/power/wake_lock
for c in /sys/devices/system/cpu/cpu[0-3]/cpufreq/scaling_governor; do echo performance > "$c"; done
systemctl stop xochitl
for i in $(seq 1 50); do systemctl is-active --quiet xochitl || break; sleep 0.2; done
# a bridge left over from a manual run is not in our cgroup - clear it,
# then WAIT until it is really gone (the panel needs seconds to release)
for p in $(pgrep einkbridge); do kill "$p" 2>/dev/null; done
for i in $(seq 1 40); do [ -z "$(pgrep einkbridge)" ] && break; sleep 0.5; done
for p in $(pgrep einkbridge); do kill -9 "$p" 2>/dev/null; done
rm -f /tmp/epframebuffer.lock
sleep 3

# Waydroid stack (idempotent: reuses a running compositor/container)
$ENTER /root/session.sh || { log "session.sh failed"; exit 1; }

start_bridge() {
    cd "$WD" || exit 1
    XDG_RUNTIME_DIR=/home/root/waydroid/debian/run/user/0 WAYLAND_DISPLAY=wayland-0 \
    EINK_SETTLE_MS=0 EINK_MONO_MODE=0 EINK_SWAP_MS=60 EINK_BW=2 EINK_BW_THRESH=128 \
    LD_LIBRARY_PATH=/home/root/quill:/usr/lib/plugins/scenegraph \
        "$WD/einkbridge" > "$WD/bridge.log" 2>&1 &
    BRIDGE_PID=$!
}
# the EPD handoff can lose the race against a still-dying predecessor
# (xochitl or an old bridge) - retry until the panel is free
tries=0
while :; do
    start_bridge
    sleep 4
    kill -0 "$BRIDGE_PID" 2>/dev/null && break
    tries=$((tries + 1))
    if [ "$tries" -ge 4 ]; then
        log "bridge failed to start after $tries attempts (see $WD/bridge.log)"
        exit 1
    fi
    log "bridge died at startup (EPD handoff race?), retry $tries"
    sleep 3
done

# a stale airplane-mode ON must not exit the session immediately
$ENTER /bin/bash -c 'waydroid shell -u 2000 -g 2000 -- settings put global airplane_mode_on 0' >/dev/null 2>&1

log "running (exit: toggle airplane mode in Android quick settings)"
while kill -0 "$BRIDGE_PID" 2>/dev/null; do
    AP=$($ENTER /bin/bash -c 'waydroid shell -u 2000 -g 2000 -- settings get global airplane_mode_on' 2>/dev/null | tr -cd 01)
    if [ "$AP" = "1" ]; then
        log "airplane mode toggled - leaving Android"
        $ENTER /bin/bash -c 'waydroid shell -u 2000 -g 2000 -- settings put global airplane_mode_on 0' >/dev/null 2>&1
        break
    fi
    sleep 3
done
exit 0
