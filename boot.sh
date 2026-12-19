#!/bin/bash
set -euo pipefail
release=$(cat work/kernel/include/config/kernel.release)
boot=work/kernel/arch/arm64/boot
fw=work/firmware/usr/lib/firmware/qcom
mkdir -p out work/boot
d=$(mktemp -d "$PWD/work/boot/ramdisk-XXXXXX")
trap 'rm -rf "$d"' EXIT
mkdir -p "$d"/{bin,dev,proc,run,rootfs,sys,tmp,modules,lib/firmware/qcom/sdm670/sargo}
cp work/downloads/usr/bin/busybox "$d/bin/"
ln -s busybox "$d/bin/sh"
install -m755 init "$d/init"
cp "$fw"/a630_{gmu.bin,sqe.fw} "$d/lib/firmware/qcom/"
zstd -dc "$fw"/sdm670/sargo/a615_zap.mbn.zst > "$d/lib/firmware/qcom/sdm670/sargo/a615_zap.mbn"
mods=(qcom-refgen-regulator gpi qcom-spmi-adc-tm5 qcom_fg qcom_smbx rtc-pm8xxx panel-samsung-sofef00-bonito evdev rmi_i2c)
mods+=(usb_f_acm)
for m in "${mods[@]}"; do
    modprobe -d "$PWD/work/kernel-root" -S "$release" --show-depends "$m"
done | awk '$1=="insmod" && !seen[$2]++ {print $2}' | while read -r src; do
    n=$(basename "$src" .ko.zst)
    zstd -dc "$src" > "$d/modules/$n.ko"
    echo "$n" >> "$d/modules/load"
done
(cd "$d" && find . -print0 | cpio --null -o -H newc --owner=0:0 --quiet) | gzip -1n > work/boot/ramdisk.cpio.gz
cat "$boot/Image.gz" "$boot/dts/qcom/sdm670-google-bonito-sdc.dtb" > work/boot/Image.gz-dtb
mkbootimg \
    --header_version 0 --pagesize 4096 --base 0 --kernel_offset 0x8000 \
    --ramdisk_offset 0x01000000 --second_offset 0 --tags_offset 0x100 \
    --kernel work/boot/Image.gz-dtb --ramdisk work/boot/ramdisk.cpio.gz \
    --cmdline "console=tty0 loglevel=4 panic=15 rdinit=/init bonito.mode=system" \
    --output "out/boot.img"
sha256sum "out/boot.img"
ls -lh "out/boot.img"
