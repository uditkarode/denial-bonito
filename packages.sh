#!/bin/bash
set -euo pipefail
mkdir -p downloads apt/lists/partial apt/debs/partial
if ! [ -f downloads/debian.tar.gz ] || [ "$(stat -c%s downloads/debian.tar.gz)" -ne 49770086 ]; then
  curl -fsSL --retry 3 https://raw.githubusercontent.com/debuerreotype/docker-debian-artifacts/657d5664bd8e7d6833fa48225b8110774cc17666/trixie/oci/blobs/rootfs.tar.gz -o downloads/debian.tar.gz
fi
echo "6bf9dd8e528e8b59aba65241842ec43567ab9ff163d6d444bb4701ece0f11093  downloads/debian.tar.gz" | sha256sum -c -
tar -xOzf downloads/debian.tar.gz var/lib/dpkg/status > apt/status
echo 'deb [arch=arm64 signed-by=/usr/share/keyrings/debian-archive-keyring.gpg] https://deb.debian.org/debian trixie main non-free-firmware' > apt/sources.list
cat > apt.conf <<EOF
APT::Architecture "arm64";
APT::Architectures { "arm64"; };
Dir::Etc::SourceList "$PWD/apt/sources.list";
Dir::Etc::SourceParts "-";
Dir::State::lists "$PWD/apt/lists";
Dir::State::status "$PWD/apt/status";
Dir::Cache "$PWD/apt";
Dir::Cache::archives "$PWD/apt/debs";
Acquire::Languages "none";
EOF
apt-get -c apt.conf update
apt-get -c apt.conf --download-only -y --no-install-recommends install ./downloads/*arm64.deb \
  systemd-sysv dbus-user-session libpam-systemd udev kmod systemd-timesyncd seatd \
  libgl1-mesa-dri mesa-vulkan-drivers libegl-mesa0 fonts-dejavu-core fonts-noto-core fonts-noto-color-emoji \
  ca-certificates e2fsprogs util-linux iproute2 network-manager wpasupplicant rfkill openssh-server \
  curl less nano foot wayland-utils libinput-tools evtest libdrm-tests mesa-utils usbutils procps \
  psmisc busybox-static brightnessctl polkitd alsa-utils pipewire-audio wireplumber \
  bluez bluetooth firmware-atheros libinput-bin systemd-resolved \
  qbootctl rmtfs qrtr-tools tqftpserv upower wireless-regdb grim wlopm
du -sh apt/debs
