# DenialWM on the Pixel 3a XL

Run Denial’s mobile shell on a Google Pixel 3a XL (`bonito`) with the **Samsung SOFEF00 panel**. The unlocked Pixel bootloader starts Linux directly, with Debian 13 ARM64 as the operating system. Denial, Flutter and the kernel are unmodified upstream builds.

**No Android source checkout is required.** Debian provides the image tools. The builder downloads two GPU firmware files, `a630_gmu.bin` and `a630_sqe.fw` (under 64 KiB total), from [TheMuppets/proprietary_vendor_google_bonito](https://github.com/TheMuppets/proprietary_vendor_google_bonito/tree/98acd9881f9ed4bfce68edf37ffb59ca2d61a275/proprietary/vendor/firmware). The Samsung device tree comes from the kernel package. The shared `firmware-google-sargo` package provides `a615_zap.mbn`.

The device-specific work is in [boot.sh](boot.sh), [init](init) and [provision.sh](provision.sh). The `userdata` partition holds Debian and the offline installer. The normal boot image loads the display, touch and USB drivers, mounts the Debian filesystem and starts systemd. Denial runs as `pixel` on tty1.

**Experimental. Installation erases all user data and replaces the active Android boot and recovery image.** The installer also opens a temporary USB root shell without a password. Read the [installation and recovery notes](INSTALL.md) before writing anything.

## Check the panel first

While Android is running, connect only the target phone and check its device name and kernel log.

```sh
adb shell getprop ro.product.device
adb shell logcat -b kernel -d | grep -i 'Successfully bind display panel'
```

This build targets `bonito` with `dsi_sofef00_sdc_1080p_cmd_display`. Stop if you see `nt37700f` (Tianma), a different device, or no panel information. The build selects `sdm670-google-bonito-sdc.dtb` and the matching Samsung driver. The smaller Pixel 3a (`sargo`) shares firmware with this phone but has a different device tree.

## What worked on the test phone

The test device was unlocked, on bootloader `b4s4-0.4-8048689` and slot B. These results are from one handset.

| Component | Observed result |
| --- | --- |
| Boot | Boot from internal storage and reboot into Denial. Slot B marked successful by qbootctl. |
| Graphics | Mesa Turnip on Adreno 615, Flutter Impeller using Vulkan. |
| Display | DSI-1 at 1080 × 2160, 60 Hz, scale 2.5. |
| Touch | Synaptics S3706B detected, Wayland touch capability present, welcome screen advanced. |
| Wi-Fi | wlan0 appeared and scanned nearby networks after the Qualcomm services started. Internet access was not tested. |
| USB | Password-protected serial login verified after reboot. |
| Storage | ext4 expanded online to the full userdata partition, about 50 GiB. |
| Clock | Hardware clock reported 1971. Set the time after install and check network time sync. |

Calls, SMS, cameras, audio, fingerprint, Bluetooth, suspend and long-term charging behavior remain unverified. This recipe does not include Droidloom or Android apps.

## Build on Linux

Use a clean checkout on Debian 13 x86-64. The build needs Bash, GNU coreutils, tar, gzip, sed, awk, findutils, apt and dpkg. Have the host administrator install any missing packages. The image tools are [mkbootimg](https://packages.debian.org/trixie/mkbootimg) and [android-sdk-libsparse-utils](https://packages.debian.org/trixie/android-sdk-libsparse-utils).

```sh
apt-get install ca-certificates curl gnupg python3 zstd cpio debian-archive-keyring \
    fakeroot kmod e2fsprogs mkbootimg android-sdk-libsparse-utils
```

Then run the build as a regular user from the repository root.

```sh
bash build.sh
```

The first build downloaded about 400 MiB including Debian packages. Allow space for a 5 GiB sparse filesystem and the staging directories. The build uses a private apt state for ARM64 packages and fakeroot for ownership. The phone can stay disconnected during the build. At first boot, it installs the packages offline.

| File in `out/` | Purpose |
| --- | --- |
| `userdata.img` | Sparse ext4 image for `userdata`, including the offline installer |
| `test.img` | First boot image for provisioning and a temporary root console |
| `system.img` | Normal **boot** image for `boot_b`. Never flash this to a system partition. |

See [INSTALL.md](INSTALL.md) for the tested slot, console setup, reboot and recovery procedure. Generated images contain proprietary firmware and are excluded from Git.

## Sources and reproducibility

- [SDM670 Linux 7.3.7](https://gitlab.com/sdm670-mainline/linux/-/tags/sdm670-v7.3.7) from postmarketOS/Nura, package `linux-postmarketos-qcom-sdm670-7.3.7-r2`, plus `firmware-google-sargo-220505.008-r11`. The kernel with appended SDC device tree matched the kernel section of the [published SDC boot image](https://images.postmarketos.org/bpo/edge/google-bonito/phosh/20261212-2057/) byte for byte.
- [Debian 13 ARM64 base filesystem](https://github.com/debuerreotype/docker-debian-artifacts/tree/657d5664bd8e7d6833fa48225b8110774cc17666/trixie/oci) unpacked onto ext4. Debian packages come from the trixie archive.
- [Denial 0.7.4 and its Flutter engine](https://github.com/denialwm/denial/releases/tag/v0.7.4) with the [Phonewave session service](https://github.com/denialwm/phonewave/blob/1a5395b4adaeb7655118e3bf02b86213efa7e4c6/image/rootfs/usr/lib/systemd/system/denial.service).

The scripts check hashes of the pinned inputs and verify both Denial package signatures. Debian dependencies can change over time. The postmarketOS rolling mirror may retire older APKs. If that happens, put the original files in `downloads/` and retain the hash checks.

## Validation

The running phone received the Qualcomm services, slot handling and a few utilities after initial provisioning. This recipe includes those packages in the first boot install. A clean, unprivileged build passed the ext4 check. Converting the sparse image back to raw ext4 reproduced the filesystem exactly. Its kernel with appended device tree, 13 early modules and three early GPU firmware files matched the running build byte for byte. Repacking the original kernel and ramdisk with Debian’s `mkbootimg` changed only the 20-byte image ID.

The combined installer and Debian-built boot images still need a fresh flash test. The hardware results above describe the original installation.
