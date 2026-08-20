#!/bin/bash
# Phase 1: install a custom fitImage + modules on the Paper Pro.
# Usage: install-kernel.sh <build-dir> [ssh-host]
# Safety: stock fitImage backed up to /home/root/waydroid/backup and verified;
# A/B errcnt fallback (3 failed boots -> other slot) covers a non-booting kernel.
set -euo pipefail
BUILD=${1:?build dir}; HOST=${2:-rmw}
FIT=$BUILD/fitImage
[ -f "$FIT" ] || { echo "no $FIT"; exit 1; }
REL=$(ls $BUILD/modules-out/lib/modules/)
echo "kernel release: $REL"
MODTAR=$BUILD/modules-$REL.tar.gz
tar -C $BUILD/modules-out/lib/modules -czf $MODTAR $REL
ls -la $FIT $MODTAR
ssh $HOST 'mkdir -p /home/root/waydroid/backup /home/root/waydroid/stage'
scp -q $FIT $MODTAR $HOST:/home/root/waydroid/stage/
ssh $HOST bash -s "$REL" <<'REMOTE'
set -euo pipefail
REL=$1
cd /home/root/waydroid
echo "errcnt before: a=$(cat /sys/devices/platform/lpgpr/roota_errcnt) b=$(cat /sys/devices/platform/lpgpr/rootb_errcnt) part=$(cat /sys/devices/platform/lpgpr/root_part) boot_flow=$(cat /sys/devices/platform/lpgpr/boot_flow)"
# backup stock fitImage once
if [ ! -f backup/fitImage.stock ]; then
  cp /boot/fitImage backup/fitImage.stock
  md5sum backup/fitImage.stock | tee backup/fitImage.stock.md5
  uname -r > backup/stock-release.txt
fi
mount -o remount,rw /
trap 'sync; mount -o remount,ro / || true' EXIT
# modules
rm -rf /lib/modules/$REL
tar -C /lib/modules -xzf stage/modules-$(echo $REL).tar.gz
depmod -a $REL
du -sh /lib/modules/$REL
# fitImage: write next to, then atomic rename
cp stage/fitImage /boot/fitImage.new
sync
mv /boot/fitImage.new /boot/fitImage
sync
df -h / | tail -1
echo "installed. md5 new: $(md5sum /boot/fitImage | cut -d' ' -f1)"
REMOTE
echo "Now reboot the device with: ssh $HOST reboot   (normal reboot, NOT hibernate)"
