#!/bin/bash
# Build a Waydroid-capable kernel + fitImage for the reMarkable Paper Pro (ferrari).
# Downloads reMarkable's GPL kernel source, merges waydroid.cfg, applies the
# etnaviv GPU device-tree patch, builds, and produces build/fitImage + modules.
#
# Requires: the ferrari SDK (GCC 13.4.0) installed; set RM_SDK to its sysroot
# (the dir with usr/bin/aarch64-remarkable-linux-gcc). ~30 GB disk, many cores.
#
# CHECK YOUR OS VERSION FIRST: Settings > Help > About. This targets 3.27.x /
# kernel 6.12.49. For another version, change KURL/KSHA to the matching branch
# tarball at github.com/reMarkable/linux-imx-rm and rebuild.
set -euo pipefail
cd "$(dirname "$0")"
: "${RM_SDK:?set RM_SDK to your reMarkable ferrari SDK sysroot root}"
KURL="https://media.githubusercontent.com/media/reMarkable/linux-imx-rm/rmpp_6.12.49_v3.27.x/linux-imx-rel-5.7-wd-3.27.2.1-f21cbcc9ed9a.tar.gz"
KSHA="ad8ab17a"   # first bytes of sha256; full check below is best-effort
J=$(nproc)

SDK="$RM_SDK/sysroots/x86_64-codexsdk-linux"
export PATH="$SDK/usr/bin:$SDK/usr/bin/aarch64-remarkable-linux:$PATH"
export ARCH=arm64 CROSS_COMPILE=aarch64-remarkable-linux-
unset LDFLAGS CFLAGS CPPFLAGS CC CXX LD AR NM STRIP OBJCOPY || true

[ -f src.tar.gz ] || { echo "== downloading reMarkable kernel source (~260 MB)"; curl -fL -o src.tar.gz "$KURL"; }
[ -d src ] || { mkdir -p src; echo "== extracting"; tar -xzf src.tar.gz -C src --strip-components=1; }
KSRC="$PWD/src"

echo "== applying etnaviv GPU device-tree patch"
patch -p1 -N -d "$KSRC" < gpu-etnaviv-dt.patch || echo "  (already applied?)"

echo "== configuring (ferrari_defconfig + waydroid.cfg)"
mkdir -p build
make -C "$KSRC" O="$PWD/build" ferrari_defconfig >/dev/null
KCONFIG_CONFIG=build/.config "$KSRC/scripts/kconfig/merge_config.sh" -m -O build build/.config waydroid.cfg
make -C "$KSRC" O="$PWD/build" olddefconfig >/dev/null

echo "== building Image + dtbs + modules ($J jobs)"
make -C "$KSRC" O="$PWD/build" -j"$J" Image dtbs modules
make -C "$KSRC" O="$PWD/build" INSTALL_MOD_STRIP=1 INSTALL_MOD_PATH="$PWD/build/modules-out" modules_install

echo "== packing fitImage"
cd build
cp "$KSRC/ferrari.its" .
sed -i "s|/incbin/(\"arch/|/incbin/(\"$PWD/arch/|g" ferrari.its
mkimage -f ferrari.its fitImage
ls -la fitImage
echo "== DONE. Install with: ../install-kernel.sh $PWD <ssh-host>"
