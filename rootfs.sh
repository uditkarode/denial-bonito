#!/bin/bash
set -euo pipefail
if [ -z "${FAKEROOTKEY:-}" ]; then exec fakeroot bash "$0"; fi
base=$(mktemp -d "$PWD/debian-XXXXXX")
trap 'rm -rf "$base"' EXIT
chmod 755 "$base"
tar -xpf downloads/debian.tar.gz -C "$base" --numeric-owner
mkdir -p "$base"/{run,dev,proc,sys,install,usr/lib/firmware/qcom}
cp apt/debs/*.deb downloads/*arm64.deb "$base/install/"
cp -a pmos/usr/lib/modules "$base/usr/lib/"
cp -a pmos/usr/lib/firmware/qcom/* "$base/usr/lib/firmware/qcom/"
cp downloads/a630_{gmu.bin,sqe.fw} "$base/usr/lib/firmware/qcom/"
install -m644 downloads/denial.service "$base/install/"
install -m755 provision.sh "$base/install/"
chown -R 0:0 "$base/install" "$base/usr/lib/modules" "$base/usr/lib/firmware"
echo bonito > "$base/etc/hostname"
echo '127.0.1.1 bonito' >> "$base/etc/hosts"
printf 'LABEL=DENIAL / ext4 noatime,errors=remount-ro 0 1\n' > "$base/etc/fstab"
(cd "$base/install" && sha256sum *.deb > SHA256SUMS)
truncate -s 0 out/rootfs.ext4
truncate -s 5G out/rootfs.ext4
/usr/sbin/mkfs.ext4 -q -F -L DENIAL -m 1 -b 4096 -d "$base" out/rootfs.ext4
/usr/sbin/e2fsck -fn out/rootfs.ext4
img2simg out/rootfs.ext4 out/userdata.img
sha256sum out/userdata.img
ls -lh out/userdata.img
