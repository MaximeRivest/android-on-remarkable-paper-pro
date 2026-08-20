#!/bin/bash
# Push einkbridge, quill, the chroot control scripts, and the takeover unit to
# a device that already has the custom kernel + Debian chroot in place.
# Usage: install-runtime.sh <einkbridge-binary> <libquill.so> [host]
set -euo pipefail
BRIDGE=${1:?path to einkbridge binary}; QUILL=${2:?path to libquill.so}; HOST=${3:-rmw}
HERE="$(cd "$(dirname "$0")" && pwd)"
ssh "$HOST" 'mkdir -p /home/root/waydroid /home/root/quill'
scp "$BRIDGE" "$HOST":/home/root/waydroid/einkbridge
scp "$QUILL"  "$HOST":/home/root/quill/libquill.so
scp "$HERE/enter.sh"      "$HOST":/home/root/waydroid/enter.sh
scp "$HERE/bridge-ctl.sh" "$HOST":/home/root/waydroid/bridge-ctl.sh
scp "$HERE/session.sh"    "$HOST":/home/root/waydroid/debian/root/session.sh
ssh "$HOST" 'chmod +x /home/root/waydroid/einkbridge /home/root/waydroid/enter.sh /home/root/waydroid/bridge-ctl.sh /home/root/waydroid/debian/root/session.sh'
echo "runtime installed."
