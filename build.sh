#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="/usr/sbin:$PATH"
for tool in mkbootimg img2simg depmod modprobe fakeroot mkfs.ext4 e2fsck zstd cpio gpg curl; do
    if ! command -v "$tool" >/dev/null; then
        printf 'Missing %s. See README.md for build dependencies.\n' "$tool" >&2
        exit 1
    fi
done
mkdir -p downloads pmos out
get() {
    if ! [ -s "$2" ]; then
        curl -fLSs --retry 3 -o "$2.part" "$1"
        mv "$2.part" "$2"
    fi
}
(
    cd downloads
    repo=https://github.com/denialwm/denial/releases/download/v0.7.4
    for pkg in denial denial-flutter-engine; do
        f=${pkg}_0.7.4-1_arm64.deb
        get "$repo/$f" "$f"
        get "$repo/$f.sig" "$f.sig"
    done
    get "$repo/denial-repo-key.asc" denial-repo-key.asc
    get https://raw.githubusercontent.com/denialwm/phonewave/1a5395b4adaeb7655118e3bf02b86213efa7e4c6/image/rootfs/usr/lib/systemd/system/denial.service denial.service
    vendor=https://raw.githubusercontent.com/TheMuppets/proprietary_vendor_google_bonito/98acd9881f9ed4bfce68edf37ffb59ca2d61a275/proprietary/vendor/firmware
    for file in a630_gmu.bin a630_sqe.fw; do
        get "$vendor/$file" "$file"
    done
    apks=(linux-postmarketos-qcom-sdm670-7.3.7-r2 firmware-google-sargo-220505.008-r11)
    for apk in "${apks[@]}"; do
        get "https://mirror.postmarketos.org/postmarketos/master/aarch64/$apk.apk" "$apk.apk"
    done
    sha256sum -c <<'SUMS'
d7b61c475f8ddfa05675860685a90e79fc510fcac2708cf6b78639a2e91c066c  denial-flutter-engine_0.7.4-1_arm64.deb
74c95a4c15122048b87dd1c0cdecb53c31fe1497c0937ea526f7d54c418d6036  denial_0.7.4-1_arm64.deb
1b388fda64771cdc2b02695b1d418d354d5afe6bc001d69816f1c4ec43bc4b9c  denial-repo-key.asc
7378dece2b891caf0f298381d2f1cc285e1c5e626820c9833761a8becc6f8647  denial.service
b07f90299ff2ae33948fcfd6ed67f53fbd287b5bf85ff2d43db11d4d32c1621f  a630_gmu.bin
36298bd53ea3666413d288a3a3f5266f67fcb6db038a0a481af5869d1c17859c  a630_sqe.fw
faa290b504677d0c9b4968b58156c315378f25eb74438eee36602ec79c16d20a  linux-postmarketos-qcom-sdm670-7.3.7-r2.apk
456bc5cbb9caddb38c0b7b1c3bc414e51077aa1c93c3e213faa8aa41376a01d5  firmware-google-sargo-220505.008-r11.apk
SUMS
    GNUPGHOME=$(mktemp -d)
    export GNUPGHOME
    trap 'rm -rf "$GNUPGHOME"' EXIT
    gpg --batch --import denial-repo-key.asc
    for pkg in *_arm64.deb; do gpg --batch --verify "$pkg.sig" "$pkg"; done
    for apk in "${apks[@]}"; do
        tar --warning=no-unknown-keyword --ignore-zeros -C ../pmos -xzf "$apk.apk" --exclude='.*'
    done
)
depmod -b "$PWD/pmos/usr" 7.3.7-sdm670
bash packages.sh
dpkg-deb -x apt/debs/busybox-static_*_arm64.deb rescue-tools
bash rootfs.sh
bash boot.sh test
bash boot.sh system
