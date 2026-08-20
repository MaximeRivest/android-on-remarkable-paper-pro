#!/bin/bash
# Runs INSIDE the Debian root. Brings up: system dbus, binderfs, container daemon, headless labwc, session dbus, waydroid session.
set -e
export XDG_RUNTIME_DIR=/run/user/0 WAYLAND_DISPLAY=wayland-0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/0/bus
W=${WD_W:-810}; H=${WD_H:-1080}
mkdir -p /dev/binderfs /run/dbus $XDG_RUNTIME_DIR/pulse; chmod 700 $XDG_RUNTIME_DIR
mountpoint -q /dev/binderfs || mount -t binder binder /dev/binderfs
for n in binder hwbinder vndbinder; do [ -e /dev/$n ] || ln -sf /dev/binderfs/$n /dev/$n; done
dbus-send --system --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.GetId >/dev/null 2>&1 || { rm -f /run/dbus/system_bus_socket /run/dbus/pid; dbus-daemon --system --fork; }
dbus-send --session --print-reply --dest=org.freedesktop.DBus / org.freedesktop.DBus.GetId >/dev/null 2>&1 || { rm -f $XDG_RUNTIME_DIR/bus; dbus-daemon --session --address=unix:path=$XDG_RUNTIME_DIR/bus --fork; }
[ -e $XDG_RUNTIME_DIR/pulse/native ] || touch $XDG_RUNTIME_DIR/pulse/native
# udev db from the host so libinput can enumerate devices (bound by enter.sh on the host side)
pgrep -x seatd >/dev/null || { SEATD_VTBOUND=0 nohup seatd -l info > /var/log/seatd.log 2>&1 & sleep 1; }
if ! pgrep -x labwc >/dev/null; then
  rm -f $XDG_RUNTIME_DIR/$WAYLAND_DISPLAY $XDG_RUNTIME_DIR/$WAYLAND_DISPLAY.lock
  LIBSEAT_BACKEND=seatd WLR_BACKENDS=${WLR_BACKENDS:-headless,libinput} WLR_RENDERER=${WLR_RENDERER:-gles2} WLR_RENDER_DRM_DEVICE=${WLR_RENDER_DRM_DEVICE:-/dev/dri/renderD128} nohup labwc > /var/log/labwc.log 2>&1 &
  for i in $(seq 1 20); do [ -S $XDG_RUNTIME_DIR/$WAYLAND_DISPLAY ] && break; sleep 0.5; done
  wlr-randr --output HEADLESS-1 --custom-mode ${W}x${H}@30 >/dev/null 2>&1 || true
fi
pgrep -f "/usr/bin/[w]aydroid container start" >/dev/null || { nohup waydroid container start > /var/log/waydroid-container.log 2>&1 & sleep 2; }
pgrep -f "/usr/bin/[w]aydroid.*session start" >/dev/null || { nohup waydroid --details-to-stdout session start > /var/log/waydroid-session.log 2>&1 & }
echo "session launched; logs: /var/log/waydroid-{container,session}.log /var/log/labwc.log"
pgrep -f "/usr/bin/[w]aydroid show-full-ui" >/dev/null || { sleep 3; nohup waydroid show-full-ui > /var/log/waydroid-ui.log 2>&1 & }
