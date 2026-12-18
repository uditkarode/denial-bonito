# DenialWM for Pixel 3a XL

[DenialWM](https://github.com/denialwm/denial) on Debian 13 ARM64 for the Pixel 3a XL (`bonito`) with the Samsung SOFEF00 panel.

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

[Flash the images in `out/`](INSTALL.md) with an unlocked bootloader and slot B active. **Flashing erases all user data.**
