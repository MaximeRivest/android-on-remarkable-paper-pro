#!/bin/bash
# Restore the stock fitImage (from backup on device, or from PC copy).
set -euo pipefail
HOST=${1:-rmw}
ssh $HOST bash -s <<'REMOTE'
set -e
mount -o remount,rw /
cp /home/root/waydroid/backup/fitImage.stock /boot/fitImage.new && sync && mv /boot/fitImage.new /boot/fitImage && sync
md5sum /boot/fitImage; cat /home/root/waydroid/backup/fitImage.stock.md5
mount -o remount,ro /
echo "stock fitImage restored; reboot to apply"
REMOTE
