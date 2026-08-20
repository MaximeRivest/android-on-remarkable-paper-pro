# Phase 2 — Debian chroot + Waydroid

The custom kernel gives you the Android *capabilities*; the userspace runs in a
Debian arm64 root on the device's `/home` (40 GB free), so it survives OS
updates.

## 1. Put a Debian arm64 rootfs on the device
```bash
# on a PC: export a minimal Debian trixie arm64 rootfs (docker is easy)
docker export $(docker create --platform linux/arm64 debian:trixie) -o debian-arm64.tar
scp debian-arm64.tar <host>:/home/root/
ssh <host> 'mkdir -p /home/root/waydroid/debian && tar -C /home/root/waydroid/debian -xf /home/root/debian-arm64.tar'
```

## 2. Enter with a real mount namespace (NOT a plain chroot)
`device/enter.sh` creates its own mount namespace and `pivot_root`s into the
Debian dir. LXC (which Waydroid uses) needs this — a plain `chroot` fails with
`pivot_root: EINVAL`. Copy it to `/home/root/waydroid/enter.sh` on the device.

```bash
ssh <host>
/home/root/waydroid/enter.sh   # you are now root inside Debian
```

## 3. Install Waydroid + compositor, then the Android images
```bash
# copy bootstrap.sh and wd.sh into the chroot first:
#   scp chroot/bootstrap.sh chroot/wd.sh <host>:/home/root/waydroid/debian/root/
/root/bootstrap.sh     # installs waydroid, lxc, labwc, seatd, tools
/root/wd.sh init       # downloads LineageOS 20 GAPPS arm64 images (~1.4 GB) into /home
```

## 4. First boot (no display yet)
```bash
/root/wd.sh start
/root/wd.sh status     # wait for: sys.boot_completed = 1
```
Set `persist.waydroid.suspend false` (Waydroid otherwise freezes the container
on Android's screen timeout). Then move on to the runtime + bridge (Phase 3–5,
see the top-level README).

Notes / gotchas:
- Android's 32-bit services need `CONFIG_COMPAT` (already in `waydroid.cfg`).
- Networking is a veth to the host; Android has no Wi-Fi radio. It just works;
  don't open Android's Wi-Fi settings.
- `pgrep -f waydroid` also matches your own SSH command line — use `[w]aydroid`.
