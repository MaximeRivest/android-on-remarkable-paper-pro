#!/bin/bash
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get -qq update
apt-get -y -qq install curl ca-certificates gnupg lsb-release apt-transport-https >/dev/null
curl -fsSL https://repo.waydro.id | bash
apt-get -qq update
apt-get -y install --no-install-recommends waydroid lxc dnsmasq-base iptables iproute2 kmod procps psmisc \
  python3-gbinder python3-gi python3-dbus dbus dbus-bin polkitd \
  labwc wlr-randr seatd libinput-tools wayland-utils foot unzip wget less nano file strace evtest \
  libwayland-client0 libwayland-dev pkg-config gcc make
echo BOOTSTRAP_OK
