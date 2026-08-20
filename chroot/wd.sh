#!/bin/bash
# Runs INSIDE the Debian chroot (via enter.sh). Phase 2 container control.
#   init   : waydroid init (downloads GAPPS lineage-20 arm64 images)
#   start  : dbus + binderfs + waydroid container start (background, logs to /var/log/waydroid-container.log)
#   status : waydroid status + boot_completed
#   stop   : waydroid container stop
set -e
cmd=${1:-status}
prep() {
  mkdir -p /dev/binderfs
  mountpoint -q /dev/binderfs || mount -t binder binder /dev/binderfs
  for n in binder hwbinder vndbinder; do [ -e /dev/$n ] || ln -sf /dev/binderfs/$n /dev/$n; done
  mkdir -p /run/dbus /run/user/0; chmod 700 /run/user/0
  [ -S /run/dbus/system_bus_socket ] || dbus-daemon --system --fork
  export XDG_RUNTIME_DIR=/run/user/0
}
case $cmd in
  init)   prep; waydroid init -s GAPPS "${@:2}";;
  start)  prep; nohup waydroid container start > /var/log/waydroid-container.log 2>&1 & sleep 2; waydroid status;;
  status) export XDG_RUNTIME_DIR=/run/user/0; waydroid status; waydroid shell -- getprop sys.boot_completed 2>/dev/null || true;;
  stop)   export XDG_RUNTIME_DIR=/run/user/0; waydroid container stop;;
  log)    tail -n 50 /var/log/waydroid-container.log; echo ---; tail -n 30 /var/lib/waydroid/waydroid.log 2>/dev/null;;
  *) echo "usage: $0 init|start|status|stop|log"; exit 1;;
esac
