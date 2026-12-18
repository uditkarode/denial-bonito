#!/bin/bash
set -euo pipefail
mode=${1:-rescue}
case "$mode" in rescue|test|system) ;; *) exit 2;; esac
mkdir -p out
d=$(mktemp -d "$PWD/ramdisk-XXXXXX")
trap 'rm -rf "$d"' EXIT
mkdir -p "$d"/{bin,dev,proc,run,rootfs,sys,tmp,modules,lib/firmware/qcom/sdm670/sargo}
cp rescue-tools/usr/bin/busybox "$d/bin/"
ln -s busybox "$d/bin/sh"
install -m755 init "$d/init"
echo "$mode" > "$d/mode"
cp downloads/a630_{gmu.bin,sqe.fw} "$d/lib/firmware/qcom/"
zstd -dc pmos/usr/lib/firmware/qcom/sdm670/sargo/a615_zap.mbn.zst > "$d/lib/firmware/qcom/sdm670/sargo/a615_zap.mbn"
mods=(qcom-refgen-regulator gpi qcom-spmi-adc-tm5 qcom_fg qcom_smbx rtc-pm8xxx panel-samsung-sofef00-bonito evdev rmi_i2c)
mods+=(usb_f_acm)
for m in "${mods[@]}"; do
    /usr/sbin/modprobe -d "$PWD/pmos/usr" -S 7.3.7-sdm670 --show-depends "$m"
done | awk '$1=="insmod" && !seen[$2]++ {print $2}' | while read -r src; do
    n=$(basename "$src" .ko.zst)
    zstd -dc "$src" > "$d/modules/$n.ko"
    echo "$n" >> "$d/modules/load"
done
(cd "$d" && find . -print0 | cpio --null -o -H newc --owner=0:0 --quiet) | gzip -1n > "out/$mode.cpio.gz"
cat pmos/boot/vmlinuz pmos/boot/dtbs/qcom/sdm670-google-bonito-sdc.dtb > out/Image.gz-dtb
mkbootimg \
    --header_version 0 --pagesize 4096 --base 0 --kernel_offset 0x8000 \
    --ramdisk_offset 0x01000000 --second_offset 0 --tags_offset 0x100 \
    --kernel out/Image.gz-dtb --ramdisk "out/$mode.cpio.gz" \
    --cmdline "console=tty0 loglevel=4 panic=15 rdinit=/init bonito.mode=$mode" \
    --output "out/$mode.img"
sha256sum "out/$mode.img"
ls -lh "out/$mode.img"
