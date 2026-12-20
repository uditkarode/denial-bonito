#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/usr/sbin:$PATH"
umask 022
if (( EUID == 0 )); then
    echo "Run as a regular user with subordinate UIDs and GIDs." >&2
    exit 1
fi
for tool in git curl bsdtar zstd cpio make makepkg pacman pacman-key newuidmap newgidmap \
    cargo python3 aarch64-linux-gnu-gcc aarch64-linux-gnu-strip pahole depmod modprobe mkbootimg mkfs.ext4 img2simg; do
    command -v "$tool" >/dev/null || { echo "Missing $tool" >&2; exit 1; }
done
if [[ -z ${PHONEWAVE_QEMU:-} ]]; then
    PHONEWAVE_QEMU=$(command -v qemu-aarch64-static || command -v qemu-aarch64) || {
        echo "Install a static qemu-aarch64 binary." >&2
        exit 1
    }
    export PHONEWAVE_QEMU
fi
mkdir -p work out
bash sources.sh
bash packages.sh
bash kernel/build.sh
bash boot.sh
bash denial/build.sh
bash denial/package.sh
bash rootfs.sh
(cd out && sha256sum boot.img userdata.img > SHA256SUMS && ls -lh boot.img userdata.img)
