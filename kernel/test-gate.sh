#!/bin/bash
# Phase 1 test gate: run after rebooting into the custom kernel.
HOST=${1:-rmw}
ssh $HOST bash -s <<'REMOTE'
ok(){ printf "  [OK]   %s\n" "$*"; }; bad(){ printf "  [FAIL] %s\n" "$*"; }
echo "kernel: $(uname -r)"
echo "lpgpr: part=$(cat /sys/devices/platform/lpgpr/root_part) a_err=$(cat /sys/devices/platform/lpgpr/roota_errcnt) b_err=$(cat /sys/devices/platform/lpgpr/rootb_errcnt) secboot=$(cat /sys/devices/platform/lpgpr/secboot) flow=$(cat /sys/devices/platform/lpgpr/boot_flow)"
[ -e /proc/config.gz ] && ok "IKCONFIG /proc/config.gz" || bad "no /proc/config.gz"
[ -d /proc/pressure ] && ok "PSI $(ls /proc/pressure | tr '\n' ' ')" || bad "no PSI"
ls /dev/binder /dev/hwbinder /dev/vndbinder >/dev/null 2>&1 && ok "binder devices" || bad "binder devices missing"
grep -q binder /proc/filesystems && ok "binderfs in /proc/filesystems" || bad "no binderfs"
mkdir -p /dev/binderfs && mount -t binder binder /dev/binderfs 2>/dev/null && ok "binderfs mounts ($(ls /dev/binderfs | tr '\n' ' '))" && umount /dev/binderfs || bad "binderfs mount failed"
[ -e /dev/loop-control ] && ok "loop" || bad "no loop-control"
[ -e /proc/sys/kernel/unprivileged_bpf_disabled ] && ok "BPF syscall" || bad "no BPF"
grep -q " cgroup_bpf_" /proc/kallsyms && ok "CGROUP_BPF" || bad "no CGROUP_BPF"
grep -qw freezer /proc/cgroups && ok "cgroup freezer v1" || bad "no freezer v1"
for m in veth bridge tun fuse; do modprobe $m 2>/dev/null && ok "modprobe $m" || { [ "$m" = fuse ] && [ -e /dev/fuse ] && ok "fuse builtin" || bad "modprobe $m"; }; done
ip link add brtest type bridge 2>/dev/null && ip link del brtest && ok "bridge create" || bad "bridge create"
ip link add vt0 type veth peer name vt1 2>/dev/null && ip link del vt0 && ok "veth create" || bad "veth create"
ip rule show >/dev/null 2>&1 && [ "$(ip rule show | wc -l)" -ge 3 ] && ok "policy routing (ip rule)" || bad "ip rule"
modprobe iptable_nat 2>/dev/null && modprobe xt_MASQUERADE 2>/dev/null && ok "NAT modules" || bad "NAT modules"
lsmod | grep -qE "^iw61x" && ok "wifi module loaded" || bad "wifi module not loaded"
ip addr show wlan0 2>/dev/null | grep -q "inet " && ok "wlan0 has IP" || bad "wlan0 no IP"
grep -q "Elan marker" /proc/bus/input/devices && ok "pen input present" || bad "pen input missing"
grep -q "Elan touch" /proc/bus/input/devices && ok "touch input present" || bad "touch input missing"
systemctl is-active xochitl >/dev/null && ok "xochitl active" || bad "xochitl not active"
[ -e /dev/dri/card0 ] && ok "drm card0" || bad "no drm"
grep -q . /sys/class/power_supply/*/capacity 2>/dev/null && ok "battery $(cat /sys/class/power_supply/*/capacity 2>/dev/null | head -1)%" || bad "battery sysfs"
cat /sys/power/autosleep 2>/dev/null | grep -q mem && ok "autosleep=mem" || bad "autosleep"
dmesg | grep -iE "oops|panic|BUG:|WARNING:" | head -3
free -m | sed -n 2p
REMOTE
