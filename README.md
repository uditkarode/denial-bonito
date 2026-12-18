# DenialWM on the Pixel 3a XL

[DenialWM](https://github.com/denialwm/denial) runs on Debian 13 ARM64 with the [SDM670 Linux kernel](https://gitlab.com/sdm670-mainline/linux).

This build targets the Pixel 3a XL (`bonito`) with a **Samsung SOFEF00 display**, an unlocked bootloader and slot B active. [Check the display panel](INSTALL.md#1-identify-the-device) before building.

## Build

On Debian 13 x86-64, install the dependencies as root.

```sh
apt-get install ca-certificates curl gnupg python3 zstd cpio debian-archive-keyring \
    fakeroot kmod e2fsprogs mkbootimg android-sdk-libsparse-utils
```

Run the build as a regular user from the repository root.

```sh
bash build.sh
```

## Install

**Flashing erases all user data.** The installer opens a temporary USB root shell. Use a trusted computer.

Follow the [installation guide](INSTALL.md) to flash the three images in `out/`. Both boot images, `test.img` and `system.img`, go to **`boot_b`**.
