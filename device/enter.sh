#!/bin/bash
# Enter the Debian root as a real root (own mount namespace + pivot_root) so LXC can pivot_root itself.
# First call creates the namespace (holder pid in ns.pid); later calls nsenter it.
# Usage: enter.sh [cmd...]   (default: bash -l)
R=/home/root/waydroid/debian
PIDF=$R/run/ns.pid
LD=$R/lib/ld-linux-aarch64.so.1
UL="$LD --library-path $R/lib/aarch64-linux-gnu"
ENV="/usr/bin/env -i HOME=/root TERM=${TERM:-xterm} PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LANG=C.UTF-8"
[ $# -eq 0 ] && set -- /bin/bash -l
alive() { [ -f $PIDF ] && kill -0 "$(cat $PIDF)" 2>/dev/null; }
if ! alive; then
  # host-visible mounts (shared with the namespace): run/tmp tmpfs so the host can reach wayland sockets
  mountpoint -q $R/run || mount -t tmpfs -o mode=755 tmpfs $R/run
  mountpoint -q $R/tmp || mount -t tmpfs tmpfs $R/tmp
  mkdir -p $R/run/udev; mountpoint -q $R/run/udev || mount --bind -o ro /run/udev $R/run/udev
  cp -L /etc/resolv.conf $R/etc/resolv.conf 2>/dev/null || true
  [ -e $R/etc/hostname ] || echo rmpp > $R/etc/hostname
  mkdir -p $R/lib/modules $R/.host
  $UL $R/usr/bin/unshare --mount --propagation slave /bin/sh -c '
    R=$1; PIDF=$2
    mount --rbind $R $R
    mountpoint -q $R/proc || mount -t proc proc $R/proc
    mountpoint -q $R/sys  || mount --rbind /sys $R/sys
    mountpoint -q $R/dev  || mount --rbind /dev $R/dev
    mountpoint -q $R/lib/modules || mount --bind -o ro /lib/modules $R/lib/modules
    echo $$ > $PIDF
    cd $R && pivot_root . .host && cd /
    umount -l /.host 2>/dev/null || true
    exec sleep infinity
  ' sh $R $PIDF &
  for i in 1 2 3 4 5 6 7 8 9 10; do alive && break; sleep 0.3; done
  alive || { echo "namespace holder failed"; exit 1; }
fi
exec $UL $R/usr/bin/nsenter --mount --target "$(cat $PIDF)" --root $ENV /bin/sh -c 'cd / && exec "$@"' sh "$@"
