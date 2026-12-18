# DenialWM for Pixel 3a XL

[DenialWM](https://github.com/denialwm/denial) on Debian 13 ARM64 for the Pixel 3a XL (`bonito`) with the Samsung SOFEF00 panel.

## Hardware status

Tested on one Pixel 3a XL with bootloader `b4s4-0.4-8048689`.

| Component | Observed result |
| --- | --- |
| Boot | Booted from internal storage and rebooted into Denial. `qbootctl` marked slot B successful. |
| Graphics | Flutter Impeller used Vulkan through Mesa Turnip on the Adreno 615. |
| Display | DSI-1 at 1080 × 2160, 60 Hz, 2.5× scale. |
| Touch | The Synaptics S3706B touchscreen responded to taps on the welcome screen. |
| Wi-Fi | `wlan0` scanned nearby networks after the Qualcomm services started. |
| USB | Password-protected serial login worked after reboot. |
| Storage | ext4 expanded online to fill `userdata` (about 50 GiB). |
| Clock | The hardware clock reported 1971. Set the time after installation and check network time sync. |

## Build on Debian 13 (x86-64)

Install dependencies as root.

```sh
apt-get install ca-certificates curl gnupg python3 zstd cpio debian-archive-keyring \
    fakeroot kmod e2fsprogs mkbootimg android-sdk-libsparse-utils
```

Build as a regular user.

```sh
bash build.sh
```

## Install

Use an unlocked bootloader with slot B active. **Flashing erases all user data.**

Follow [INSTALL.md](INSTALL.md) to flash the images in `out/`.
