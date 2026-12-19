# Install on Pixel 3a XL

**Flashing erases all phone data.** Use an unlocked bootloader and a Samsung SOFEF00 panel.

## Check the phone

From Android with USB debugging enabled, confirm `bonito` and `dsi_sofef00_sdc_1080p_cmd_display`.

```sh
adb shell getprop ro.product.device
adb shell logcat -b kernel -d | grep -i 'Successfully bind display panel'
adb reboot bootloader
fastboot devices
```

Use the serial from `fastboot devices`. Confirm product `bonito`, unlocked `yes` and the active slot (`a` or `b`).

```sh
export SERIAL='YOUR_FASTBOOT_SERIAL'
fastboot -s "$SERIAL" getvar product
fastboot -s "$SERIAL" getvar unlocked
fastboot -s "$SERIAL" getvar current-slot
```

## Flash

Run from the repository after [building the images](README.md#build). Keep the same slot active throughout. **Finish flashing boot before rebooting.**

```sh
cd out
sha256sum -c SHA256SUMS &&
fastboot -s "$SERIAL" erase userdata &&
fastboot -s "$SERIAL" -S 128M flash userdata userdata.img &&
fastboot -s "$SERIAL" erase dtbo &&
fastboot -s "$SERIAL" flash boot boot.img &&
fastboot -s "$SERIAL" reboot
```

## First boot

Create your account in Denial. The filesystem expands to fill `userdata`. Droidloom starts with your session.

After a minute, check the boot slot and Android runtime in Terminal.

```sh
sudo slot-success status
droidloomctl status
```

## Recovery

Hold Power and Volume Down to enter fastboot. Check the active slot and reflash `boot.img` if the boot write was interrupted. To restore Android, follow [Google’s factory image instructions](https://developers.google.com/android/images#bonito).
