# Install on Pixel 3a XL (`bonito`)

**Flashing wipes `userdata` for both slots.** Setup opens a USB root shell. Use a trusted host.

## 1. Check the device

```sh
adb shell getprop ro.product.device
adb shell logcat -b kernel -d | grep -i 'Successfully bind display panel'
```

Confirm `bonito` and `dsi_sofef00_sdc_1080p_cmd_display`. Run the host commands from `out/` after [building the images](README.md#build).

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

Confirm `bonito` and an unlocked bootloader. Note the current slot (`a` or `b`). Fastboot selects that slot for `dtbo` and `boot`.

## 2. Flash the installer

**Erase `dtbo` and flash `test.img` in the same fastboot session.** Rebooting midway can cause a boot loop.

```sh
fastboot -s "$SERIAL" erase dtbo &&
fastboot -s "$SERIAL" erase userdata &&
fastboot -s "$SERIAL" -S 128M flash userdata userdata.img &&
fastboot -s "$SERIAL" flash boot test.img &&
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
qbootctl
```

Confirm `bonito-sdc`, `active`, root on `/dev/mmcblk0p72` and `PARTNAME=userdata`. Check that the current slot matches fastboot and shows `Successful: 1`. If it shows `0` after a healthy boot, run `qbootctl -m` and check again.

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

## 4. Flash `system.img` to `boot`

On the host, confirm `bonito` and the same slot you recorded in step 1.

```sh
fastboot -s "$SERIAL" getvar product
fastboot -s "$SERIAL" getvar current-slot
```

```sh
fastboot -s "$SERIAL" flash boot system.img &&
fastboot -s "$SERIAL" reboot
```

Check touch input in Denial. Reconnect over serial and log in as root.

```sh
cat /proc/cmdline
systemctl is-active denial.service serial-getty@ttyGS0.service
systemctl is-enabled bonito-test.service
qbootctl
```

Expect `bonito.mode=system`, two active services, `disabled` for the test shell and a successful boot on the same slot.

## Recovery

- **Boot loop** — Hold Power and Volume Down to enter fastboot. Confirm the slot from step 1 and reflash `boot` with `test.img` during setup or `system.img` after setup.
- **Installer failure** — Run `touch /run/connected` in the USB diagnostic shell within three minutes to keep it open. Check `/rootfs/install/provision.log` and `/rootfs/install/kernel.log`.
- **Stock firmware** — Follow [Google’s factory image instructions](https://developers.google.com/android/images#bonito).
