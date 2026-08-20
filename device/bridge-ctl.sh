#!/bin/bash
# Host-side (stock OS). Safe control of the e-ink bridge takeover.
#   start : stop xochitl (wait until inactive), hold wakelock, start einkbridge (pidfile)
#   stop  : stop einkbridge (wait until gone), release, start xochitl
#   status
# NEVER start xochitl while einkbridge runs (xochitl crash-loop -> rm-emergency -> reboot).
PIDF=/run/einkbridge.pid
export XDG_RUNTIME_DIR=/home/root/waydroid/debian/run/user/0 WAYLAND_DISPLAY=wayland-0
alive() { [ -f $PIDF ] && kill -0 "$(cat $PIDF)" 2>/dev/null; }
case ${1:-status} in
  start)
    if alive; then echo "bridge already running (pid $(cat $PIDF))"; exit 0; fi
    for p in $(pgrep -x einkbridge); do kill $p; done
    echo quill-takeover > /sys/power/wake_lock
    for c in /sys/devices/system/cpu/cpu[0-3]/cpufreq/scaling_governor; do echo performance > $c; done
    systemctl stop xochitl
    for i in $(seq 1 50); do systemctl is-active --quiet xochitl || break; sleep 0.2; done
    rm -f /tmp/epframebuffer.lock
    sleep 1
    cd /home/root/waydroid
    EINK_SETTLE_MS=${EINK_SETTLE_MS:-0} EINK_MONO_MODE=${EINK_MONO_MODE:-0} EINK_SWAP_MS=${EINK_SWAP_MS:-60} EINK_TRACE=${EINK_TRACE:-0} EINK_BW=${EINK_BW:-2} EINK_BW_THRESH=${EINK_BW_THRESH:-128} \
      LD_LIBRARY_PATH=/home/root/quill:/usr/lib/plugins/scenegraph nohup ./einkbridge > /home/root/waydroid/bridge.log 2>&1 &
    echo $! > $PIDF
    sleep 3; alive && echo "bridge started (pid $(cat $PIDF))" || { echo "bridge FAILED"; tail -n 5 /home/root/waydroid/bridge.log; "$0" stop; exit 1; }
    ;;
  stop)
    # Stop ONLY the bridge. Leave xochitl stopped (Android + labwc still own the
    # RAM; starting xochitl now would OOM the device -> rm-emergency reboot).
    if alive; then kill -TERM "$(cat $PIDF)"; for i in $(seq 1 50); do alive || break; sleep 0.2; done; alive && kill -KILL "$(cat $PIDF)"; fi
    for p in $(pgrep -x einkbridge); do kill -KILL $p; done
    rm -f $PIDF /tmp/epframebuffer.lock
    echo "bridge stopped (xochitl left down; Android still running). Use 'exit' to fully restore."
    ;;
  exit)
    # Full teardown: bridge + waydroid session/container + labwc, THEN xochitl.
    if alive; then kill -TERM "$(cat $PIDF)"; for i in $(seq 1 50); do alive || break; sleep 0.2; done; alive && kill -KILL "$(cat $PIDF)"; fi
    for p in $(pgrep -x einkbridge); do kill -KILL $p; done
    rm -f $PIDF
    /home/root/waydroid/enter.sh /bin/bash -c 'export XDG_RUNTIME_DIR=/run/user/0 WAYLAND_DISPLAY=wayland-0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/0/bus; timeout 40 waydroid session stop 2>/dev/null; timeout 40 waydroid container stop 2>/dev/null; for p in $(pgrep -f "/usr/bin/[w]aydroid"); do kill $p 2>/dev/null; done; for p in $(pgrep -x labwc); do kill $p 2>/dev/null; done' 2>/dev/null
    sleep 3
    rm -f /tmp/epframebuffer.lock
    for c in /sys/devices/system/cpu/cpu[0-3]/cpufreq/scaling_governor; do echo schedutil > $c; done
    systemctl start xochitl
    echo quill-takeover > /sys/power/wake_unlock
    echo "full teardown: Android stopped, xochitl restored"
    ;;
  restart)
    # swap the bridge binary/params without bouncing xochitl (engine stays ours)
    if alive; then kill -TERM "$(cat $PIDF)"; for i in $(seq 1 50); do alive || break; sleep 0.2; done; alive && kill -KILL "$(cat $PIDF)"; fi
    for p in $(pgrep -x einkbridge); do kill -KILL $p; done
    rm -f $PIDF /tmp/epframebuffer.lock; sleep 1
    systemctl is-active --quiet xochitl && systemctl stop xochitl
    echo quill-takeover > /sys/power/wake_lock
    for c in /sys/devices/system/cpu/cpu[0-3]/cpufreq/scaling_governor; do echo performance > $c; done
    cd /home/root/waydroid
    EINK_SETTLE_MS=${EINK_SETTLE_MS:-0} EINK_MONO_MODE=${EINK_MONO_MODE:-0} EINK_SWAP_MS=${EINK_SWAP_MS:-60} EINK_TRACE=${EINK_TRACE:-0} EINK_BW=${EINK_BW:-2} EINK_BW_THRESH=${EINK_BW_THRESH:-128} \
      LD_LIBRARY_PATH=/home/root/quill:/usr/lib/plugins/scenegraph nohup ./einkbridge > /home/root/waydroid/bridge.log 2>&1 &
    echo $! > $PIDF
    sleep 3; alive && echo "bridge restarted (pid $(cat $PIDF))" || { echo "bridge FAILED"; tail -n 5 /home/root/waydroid/bridge.log; "$0" stop; exit 1; }
    ;;
  status)
    alive && echo "bridge running (pid $(cat $PIDF))" || echo "bridge not running"
    echo "xochitl: $(systemctl is-active xochitl)"; tail -n 2 /home/root/waydroid/bridge.log 2>/dev/null
    ;;
esac
