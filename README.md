# DenialWM for Pixel 3a XL

[DenialWM](https://github.com/denialwm/denial) 0.7.5 on Arch Linux ARM for `bonito` with the Samsung SOFEF00 panel. The kernel is [linux-perpetua](https://github.com/denialwm/linux-perpetua) 7.3.7 with [SDM670 board support](https://gitlab.com/sdm670-mainline/linux/-/tree/sdm670-v7.3.7).

## Hardware status

| Component | Verified on device |
| --- | --- |
| Boot | Internal storage, reboot and A/B slot confirmation |
| Display | 1080 × 2160 at 60 Hz, 2.5× scale |
| Touch | Taps and navigation gestures |
| Graphics | Vulkan on Adreno 615 with Mesa Turnip |
| Video | Hardware decoding of VP9 and H.264 |
| Battery | Charge level, charging status and temperature in Settings |
| Suspend | Automatic `s2idle`, deep sleep on battery, wake by power button or timer |
| Cameras | Front and rear sensors detected, rear focus control registered |
| Wi-Fi | Connected and loaded pages over HTTPS |
| Bluetooth | Controller powers on with its factory address |
| Audio | Stereo speakers and built-in microphone with the [SDM670 ALSA profile](https://gitlab.com/sdm670-mainline/alsa-ucm-conf/-/tree/1bc42b6e878b4ad807fa60f3a5da13d4801f6346) |
| USB | Serial console |
| Web | GNOME Web on Wayland, toolbar above the home indicator |
| Droidloom | Android Settings with native GPU rendering |

## Build

Use a Linux host with unprivileged user namespaces, subordinate UID/GID ranges and a static ARM64 QEMU interpreter. The build uses [Phonewave](https://github.com/denialwm/phonewave) and an AArch64 cross toolchain.

On Debian with the `arm64` architecture enabled, install the build dependencies as root.

```sh
apt-get install build-essential git curl ca-certificates gnupg python3 pkg-config file \
    gcc-aarch64-linux-gnu g++-aarch64-linux-gnu flex bison bc libssl-dev libelf-dev pahole \
    libgbm-dev:arm64 libinput-dev:arm64 libseat-dev:arm64 libudev-dev:arm64 libxkbcommon-dev:arm64 \
    libfontconfig-dev:arm64 libfreetype-dev:arm64 \
    uidmap qemu-user pacman-package-manager makepkg libarchive-tools zstd cpio kmod \
    e2fsprogs mkbootimg android-sdk-libsparse-utils
```

Run the build as a regular user with [rustup](https://rustup.rs/).

```sh
rustup toolchain install 1.98.0 --profile minimal --target aarch64-unknown-linux-gnu
bash build.sh
```

Follow [INSTALL.md](INSTALL.md) to flash `out/boot.img` and `out/userdata.img`.
