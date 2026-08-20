# Android on the reMarkable Paper Pro

Run Android 13 (Waydroid, LineageOS 20) with the Play Store on a **reMarkable
Paper Pro**, drawn on the e-ink panel and driven by pen and touch. GPU
accelerated through the tablet's own Vivante GC600 (etnaviv/Mesa). A button in
the reMarkable sidebar starts Android; an Airplane-mode toggle inside Android
returns you to reMarkable.

> **This is an advanced, experimental project.** You replace the kernel and run
> a large software stack on a 2 GB device. It is not fast. It is a working demo,
> not a daily driver. Read the whole README before you start.

![status](https://img.shields.io/badge/status-experimental-orange)

## What you get

- Android 13 with Google Play, on the e-ink screen, pen + touch working.
- GPU rendering (OpenGL ES 2.0) — warm app launch ~0.5 s.
- An e-ink theme: white background, black text, no animations, KISS launcher.
- Two-way switching: a native **Android** button in the reMarkable sidebar;
  **Airplane mode** in Android quick settings to come back.

## What to expect (honest limits)

- **Slow.** 4× Cortex-A53 @ 1.8 GHz, 2 GB RAM. Good for reading, notes, light
  apps. Not for games, video, or anything needing OpenGL ES 3 / Vulkan.
- **Tight on RAM.** Android background apps get killed. One app at a time.
- **Battery drains faster** while Android runs (a wake lock is held).
- **Every reMarkable OS update wipes the kernel.** You rebuild and reinstall it
  for the new version. Your Android data in `/home` survives.

## Why it is safe to try

The Paper Pro cannot be bricked by a bad kernel:

- The bootloader boots `/boot/fitImage` with a plain hash check when the device
  is in developer mode — you just replace one file.
- It keeps A/B boot error counters. After 3 failed boots it switches to the
  **other OS slot** (the previous OS), which still has SSH.
- If both slots fail, reMarkable's official USB `rm_recover` tool reflashes.

**Before you begin: sync your notebooks to the cloud.** Enabling developer mode
factory-resets the device, and recovery wipes user data.

## Requirements

- reMarkable **Paper Pro** (ferrari), **developer mode enabled**
  (Settings → General → Software → Advanced → Developer Mode; this factory-resets).
- The reMarkable **ferrari SDK** (GCC 13.4.0) for your OS version — from
  <https://developer.remarkable.com/>. Provides the cross-compiler and `mkimage`.
- A Linux PC with ~30 GB free, many cores, `rustup` with the
  `aarch64-unknown-linux-gnu` target, and SSH access to the tablet.
- **[quill](https://github.com/MaximeRivest/quill)** — the MIT e-ink takeover
  library this project links against. Build its `libquill.so`.
- **[xovi](https://github.com/asivery/rm-xovi-extensions)** + AppLoad +
  qt-resource-rebuilder on the tablet (for the sidebar button). Install with
  [remagic](https://github.com/MaximeRivest/remagic) or by hand.

> **Version note.** This targets OS **3.27.x / kernel 6.12.49**. Check yours in
> Settings → Help → About. For another version, point `kernel/build-kernel.sh`
> at the matching source tarball from
> [reMarkable/linux-imx-rm](https://github.com/reMarkable/linux-imx-rm).

## How it works

```
reMarkable sidebar  ──tap──▶  local socket (127.0.0.1:8898)  ──▶  android-app unit
                                                                       │
   xochitl (stopped) ◀── Airplane toggle ── poll loop ◀──────────────┤
                                                                       ▼
   e-ink panel ◀── einkbridge ◀── wlr-screencopy ◀── labwc (GPU) ◀── Waydroid/Android
                     (quill)                          (etnaviv)      (LXC, Debian chroot)
```

1. **Custom kernel** = reMarkable's GPL source + `waydroid.cfg` (adds binder,
   PSI, BPF, loop, veth, bridge, freezer, etc. — Android needs these and they
   are compile-time only) + a device-tree patch enabling the GC600 GPU.
2. **Debian chroot** in `/home` runs Waydroid, LXC, and a headless `labwc`
   Wayland compositor on the GPU.
3. **einkbridge** (Rust) copies the compositor's frames onto the e-ink panel
   through quill, and feeds pen/touch back in. Grayscale via ordered dithering.
4. A **QMLDiff patch** adds the Android button to reMarkable's own UI (no forked
   binary); a socket-activated unit starts the takeover.

## Install

**Phase 0–1 — kernel (on the PC, then flash).**
```bash
export RM_SDK=/path/to/rm-sdk        # dir containing sysroots/
cd kernel
./build-kernel.sh                    # downloads rM source, patches, builds → build/fitImage
./install-kernel.sh build <ssh-host> # backs up stock fitImage, installs (A/B fallback covers a bad kernel)
ssh <ssh-host> reboot                # NORMAL reboot (do not let it hibernate first)
./test-gate.sh <ssh-host>            # verify PSI, binder, GPU node, etc.
```
Rollback anytime: `./rollback-kernel.sh <ssh-host>`.

**Phase 2 — Debian chroot + Waydroid.**
See `chroot/`. In short: unpack a Debian arm64 rootfs at
`/home/root/waydroid/debian`, then `enter.sh` (sets up a mount namespace +
pivot_root — a plain chroot breaks LXC) and run `chroot/bootstrap.sh` to install
Waydroid, then `chroot/wd.sh init` to download the Android images.

**Phase 3–5 — runtime, GPU, theme.**
```bash
cd einkbridge
export RM_SDK=/path/to/rm-sdk QUILL_DIR=/path/to/quill
./build.sh
cd ../device
./install-runtime.sh ../einkbridge/target/aarch64-unknown-linux-gnu/release/einkbridge \
    /path/to/quill/libquill.so <ssh-host>
```
Point Waydroid at the GPU (`gralloc=gbm`, `egl=mesa`,
`gralloc.gbm.device=/dev/dri/renderD128` in `waydroid.cfg`, then
`waydroid upgrade -o`). Apply the e-ink look with `android/eink-theme.sh` and
free RAM with `android/debloat.sh` (run inside the chroot).

**The sidebar button.**
```bash
cd device
./install-android-button.sh <ssh-host>
```
Then start xovi (**triple-press the power button**, or `/home/root/xovi/start`).

## Using it

- **reMarkable → Android:** open the sidebar (top-left menu), tap **Android**.
  Cold start ~2–3 min.
- **Android → reMarkable:** swipe down, toggle **Airplane mode**. ~20 s.
- Escape hatch from the PC: `ssh <host> 'systemctl stop android-app'`.
- **After any reboot, xovi is off** until you triple-press power. The Airplane
  exit and the AppLoad menu entry keep working regardless.

## Repository layout

| Path | What |
|---|---|
| `kernel/waydroid.cfg` | additive kernel config fragment (Android requirements) |
| `kernel/gpu-etnaviv-dt.patch` | device-tree patch enabling the GC600 GPU |
| `kernel/build-kernel.sh` | fetch rM source, patch, build fitImage + modules |
| `kernel/install-kernel.sh` `rollback-kernel.sh` `test-gate.sh` | flash / revert / verify |
| `chroot/bootstrap.sh` `wd.sh` | set up Waydroid in the Debian chroot |
| `einkbridge/` | Rust frame+input bridge (compositor → e-ink via quill) |
| `device/enter.sh` `session.sh` `bridge-ctl.sh` | namespace, stack bring-up, takeover control |
| `device/android-*` `http-launch.sh` `install-android-button.sh` | sidebar button + launch socket |
| `android/eink-theme.sh` `debloat.sh` | e-ink look + RAM reduction |

## Credits & licenses

This repo's own code is **MIT** (see `LICENSE`). It builds on:

- reMarkable's GPL-2.0 kernel source (you download it; not redistributed here).
- [Waydroid](https://waydro.id/) / LineageOS — Android images (downloaded at runtime).
- [quill](https://github.com/MaximeRivest/quill) — MIT e-ink takeover library.
- [xovi + AppLoad + qt-resource-rebuilder](https://github.com/asivery/rm-xovi-extensions)
  and [qmldiff](https://github.com/asivery/qmldiff) by asivery.
- etnaviv + Mesa for the Vivante GC600.

Not affiliated with reMarkable AS or Google. Trademarks belong to their owners.

## Disclaimer

Experimental. Use at your own risk. You are responsible for your device and
your data. See the safety and expectations sections above.
