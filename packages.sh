#!/bin/bash
set -euo pipefail
mkdir -p work/{downloads,packages,firmware}
cd work/downloads

fetch() {
    local file=${1##*/} sum=$2
    if [[ ! -f "$file" ]] || ! echo "$sum  $file" | sha256sum --check --status; then
        curl --fail --location --retry 3 --proto '=https' "$1" -o "$file.part"
        echo "$sum  $file.part" | sha256sum --check
        mv "$file.part" "$file"
    fi
}

vendor=https://raw.githubusercontent.com/TheMuppets/proprietary_vendor_google_bonito/98acd9881f9ed4bfce68edf37ffb59ca2d61a275/proprietary/vendor/firmware
fetch "$vendor/a630_gmu.bin" b07f90299ff2ae33948fcfd6ed67f53fbd287b5bf85ff2d43db11d4d32c1621f
fetch "$vendor/a630_sqe.fw" 36298bd53ea3666413d288a3a3f5266f67fcb6db038a0a481af5869d1c17859c
fetch "$vendor/crbtfw21.tlv" 1c588642e8afde23b6a573abf8788587b689ccec6ad306f6ded46cfd117ac970
fetch "$vendor/crnv21.bin" afbbb5b21f3dac6aad98559b42fef0e1b70f52d6d6cf946fd7d322483d1ceaf6
install -Dm644 -t ../firmware/usr/lib/firmware/updates/qca crbtfw21.tlv crnv21.bin
fw=firmware-google-sargo-220505.008-r11.apk
fetch "https://mirror.postmarketos.org/postmarketos/main/aarch64/$fw" 456bc5cbb9caddb38c0b7b1c3bc414e51077aa1c93c3e213faa8aa41376a01d5
tar --warning=no-unknown-keyword --ignore-zeros -xzf "$fw" -C ../firmware usr/lib/firmware/qcom
install -m644 a630_gmu.bin a630_sqe.fw ../firmware/usr/lib/firmware/qcom/

busybox="busybox-static_1.37.0-6+b9_arm64.deb"
fetch "https://deb.debian.org/debian/pool/main/b/busybox/$busybox" c833be48abfa16bc19c4966ec93e289ff1ce5d2f1476cad3a57bd105378cd15c
bsdtar -xOf "$busybox" 'data.tar.*' | bsdtar -xf - ./usr/bin/busybox

fetch https://packages.denialwm.org/arch/aarch64/denial-0.7.5-1-aarch64.pkg.tar.zst 0fe8d2d97df23575b8dbfc583e541589ad2826c8cf9f7a0354909d26d8dc4e9a
loom=https://github.com/denialwm/droidloom/releases/download/packages
fetch "$loom/droidloom-base-0.1.0-49-aarch64.pkg.tar.zst" 40712a6eb1bcc451c8c4bdd2ca5b2951f845d041c4746a4bb2a07b3259b49473
fetch "$loom/droidloom-image-0.1.0-67-aarch64.pkg.tar.zst" f46a4769777d5cbc054943c967d529a130fa60838c87a4543e67b09aa7418a8b
fetch "$loom/droidloom-runtime-0.1.0-67-aarch64.pkg.tar.zst" 92ffbc8b40ce49325ca662097b038c0c1c4a340a9867835eee7c18265f7f9559
ln -f droidloom-{base-0.1.0-49,image-0.1.0-67,runtime-0.1.0-67}-aarch64.pkg.tar.zst ../packages/
