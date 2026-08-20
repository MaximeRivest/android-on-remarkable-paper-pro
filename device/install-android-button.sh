#!/bin/bash
# Install the "Android" sidebar button (xovi + qmldiff) and the launch socket.
# Run from a PC with SSH access to the tablet. Requires xovi + qt-resource-
# rebuilder already installed (see README). Usage: install-android-button.sh [host]
set -euo pipefail
HOST=${1:-rmw}
HERE="$(cd "$(dirname "$0")" && pwd)"
scp "$HERE"/{android-button.qmd,http-launch.sh,android-launch.socket,android-launch@.service} "$HOST":/tmp/
# appload takeover bundle (button + airplane-exit) also carries the launch stub
scp "$HERE"/{android-takeover.sh,appload-launch.sh,external.manifest.json,icon.png} "$HOST":/tmp/
ssh "$HOST" bash -s <<'REMOTE'
set -e
mkdir -p /home/root/xovi/exthome/appload/android /home/root/waydroid
cp /tmp/android-takeover.sh /tmp/appload-launch.sh /tmp/external.manifest.json /tmp/icon.png /home/root/xovi/exthome/appload/android/
chmod +x /home/root/xovi/exthome/appload/android/*.sh
cp /tmp/http-launch.sh /home/root/waydroid/http-launch.sh; chmod +x /home/root/waydroid/http-launch.sh
cp /tmp/android-button.qmd /home/root/xovi/exthome/qt-resource-rebuilder/android-button.qmd
# launch socket: install live + persist on the REAL root fs (/etc is a volatile overlay)
cp /tmp/android-launch.socket /tmp/android-launch@.service /etc/systemd/system/
systemctl daemon-reload; systemctl enable --now android-launch.socket
mount -o remount,rw /
mkdir -p /tmp/realroot && mount --bind / /tmp/realroot
cp /tmp/android-launch.socket /tmp/android-launch@.service /tmp/realroot/etc/systemd/system/
mkdir -p /tmp/realroot/etc/systemd/system/sockets.target.wants
ln -sf /etc/systemd/system/android-launch.socket /tmp/realroot/etc/systemd/system/sockets.target.wants/android-launch.socket
umount /tmp/realroot; rmdir /tmp/realroot; mount -o remount,ro /
echo "installed. Start xovi (triple-press power or /home/root/xovi/start), then the sidebar shows 'Android'."
REMOTE
