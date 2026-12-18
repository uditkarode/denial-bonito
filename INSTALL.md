# Install on Pixel 3a XL (`bonito`)

**Flashing wipes `userdata` for both slots.** Setup opens a USB root shell. Use a trusted host.

## 1. Check the device

```sh
adb shell getprop ro.product.device
adb shell logcat -b kernel -d | grep -i 'Successfully bind display panel'
```

Confirm `bonito` and `dsi_sofef00_sdc_1080p_cmd_display`. Run the host commands from `out/` after [building the images](README.md#build-on-debian-13-x86-64).

```sh
ls -lh userdata.img test.img system.img
adb reboot bootloader
fastboot devices
```

Use the serial from `fastboot devices`.

```sh
export SERIAL='YOUR_FASTBOOT_SERIAL'
fastboot -s "$SERIAL" getvar product
fastboot -s "$SERIAL" getvar unlocked
fastboot -s "$SERIAL" getvar current-slot
```

Proceed with `bonito`, an unlocked bootloader and slot `b`.

## 2. Flash the installer

**Erase `dtbo_b` and flash `test.img` in the same fastboot session.** Rebooting midway can cause a boot loop.

```sh
fastboot -s "$SERIAL" erase dtbo_b &&
fastboot -s "$SERIAL" erase userdata &&
fastboot -s "$SERIAL" -S 128M flash userdata userdata.img &&
fastboot -s "$SERIAL" flash boot_b test.img &&
fastboot -s "$SERIAL" reboot
```

## 3. Configure the phone over USB

At the Denial welcome screen, open the **Denial diagnostic** serial port (`/dev/ttyACM*` on Linux, `/dev/cu.usbmodem*` on macOS).

```sh
screen /dev/ttyACM0 115200
```

Type `stty sane` and press Return to restore keyboard echo. In the serial shell, check the root partition and boot slot.

```sh
cat /etc/bonito-denial
systemctl is-active denial.service
findmnt -rn -o SOURCE /
grep '^PARTNAME=' /sys/class/block/mmcblk0p72/uevent
qbootctl -c
qbootctl -n 1
```

Confirm `bonito-sdc`, `active`, root on `/dev/mmcblk0p72`, `PARTNAME=userdata` and slot B (1). If the success check fails after a healthy boot, run `qbootctl -m` and retry `qbootctl -n 1`.

Set the serial login password.

```sh
passwd root
passwd -S root
```

Confirm password status `P` before resizing the filesystem and enabling serial login.

```sh
resize2fs /dev/mmcblk0p72
df -h /
systemctl enable serial-getty@ttyGS0.service
systemctl disable bonito-test.service
systemctl is-enabled serial-getty@ttyGS0.service
sync
```

Once the getty reports `enabled`, return to fastboot.

```sh
systemctl reboot --reboot-argument=bootloader --no-block
exit
```

## 4. Flash `system.img` to `boot_b`

On the host, confirm `bonito` and slot `b`.

```sh
fastboot -s "$SERIAL" getvar product
fastboot -s "$SERIAL" getvar current-slot
```

```sh
fastboot -s "$SERIAL" flash boot_b system.img &&
fastboot -s "$SERIAL" reboot
```

Check touch input in Denial. Reconnect over serial and log in as root.

```sh
cat /proc/cmdline
systemctl is-active denial.service serial-getty@ttyGS0.service
systemctl is-enabled bonito-test.service
qbootctl -n 1
```

Expect `bonito.mode=system`, two active services, `disabled` for the test shell and a successful slot B.

## Recovery

- **Boot loop** — Hold Power and Volume Down to enter fastboot. Confirm slot B and reflash `boot_b` with `test.img` during setup or `system.img` after setup.
- **Installer failure** — Run `touch /run/connected` in the USB diagnostic shell within three minutes to keep it open. Check `/rootfs/install/provision.log` and `/rootfs/install/kernel.log`.
- **Stock firmware** — Follow [Google’s factory image instructions](https://developers.google.com/android/images#bonito).
