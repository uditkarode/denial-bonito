# Install DenialWM on the Pixel 3a XL

**Flashing erases `userdata` for both slots, clears the device tree overlay on slot B, and replaces the slot B boot image.** The setup image gives anyone connected over USB a root shell. Use a trusted computer until you verify the serial login.

Hardware testing used a staged installation on bootloader `b4s4-0.4-8048689`. The combined installer has passed build and filesystem checks.

## 1. Identify the device

Use a computer with `adb`, `fastboot` and a serial terminal such as GNU Screen. Connect the Pixel while Android is running and check the model and display.

```sh
adb shell getprop ro.product.device
adb shell logcat -b kernel -d | grep -i 'Successfully bind display panel'
```

Confirm `bonito` and `dsi_sofef00_sdc_1080p_cmd_display` (Samsung SOFEF00) before proceeding.

[Build the images](README.md#build) and run the following commands from `out/`. If you built on another computer, copy all three images and verify their SHA-256 hashes against the build output.

```sh
ls -lh userdata.img test.img system.img
adb reboot bootloader
fastboot devices
```

Replace the example serial with the one from fastboot. Keep this shell open.

```sh
export SERIAL='YOUR_FASTBOOT_SERIAL'
fastboot -s "$SERIAL" getvar product
fastboot -s "$SERIAL" getvar unlocked
fastboot -s "$SERIAL" getvar current-slot
fastboot -s "$SERIAL" getvar version-bootloader
```

Proceed when the product is `bonito`, the bootloader is unlocked and the current slot is `b`.

## 2. Install the filesystem and first boot image

The kernel includes the Samsung device tree. **Stay in fastboot from the moment you erase `dtbo_b` until `test.img` finishes flashing to `boot_b`.** Rebooting midway can cause a boot loop.

```sh
fastboot -s "$SERIAL" erase dtbo_b &&
fastboot -s "$SERIAL" erase userdata &&
fastboot -s "$SERIAL" -S 128M flash userdata userdata.img &&
fastboot -s "$SERIAL" flash boot_b test.img &&
fastboot -s "$SERIAL" reboot
```

Resolve any errors in fastboot before rebooting. The first boot installs packages from `/install`. Wait for the Denial welcome screen.

## 3. Finish provisioning over USB

The phone appears as **Denial diagnostic**. Allow access if macOS prompts you. Open the serial port using its actual device name (`/dev/cu.usbmodem*` on macOS or `/dev/ttyACM*` on Linux).

```sh
screen /dev/ttyACM0 115200
```

In the **serial terminal**, press Return, type `stty sane` and press Return again to restore keyboard echo. Then check the installation.

```sh
cat /etc/bonito-denial
systemctl is-active denial.service
findmnt -rn -o SOURCE /
grep '^PARTNAME=' /sys/class/block/mmcblk0p72/uevent
qbootctl -c
qbootctl -n 1
```

Confirm `bonito-sdc`, an active Denial session, root on `/dev/mmcblk0p72`, `PARTNAME=userdata` and slot B (index 1) before continuing. The qbootctl service marks the boot successful. If that step fails after a healthy boot, run `qbootctl -m` and verify with `qbootctl -n 1`.

Set a unique root password for the serial login. The graphical session starts automatically as `pixel`.

```sh
passwd root
passwd -S root
```

Confirm password status `P`. Expand ext4 to fill `userdata` and switch the serial console to password login on the next boot.

```sh
resize2fs /dev/mmcblk0p72
df -h /
systemctl enable serial-getty@ttyGS0.service
systemctl disable bonito-test.service
systemctl is-enabled serial-getty@ttyGS0.service
sync
```

Once the getty reports `enabled`, reboot into fastboot and exit the temporary shell.

```sh
systemctl reboot --reboot-argument=bootloader --no-block
exit
```

## 4. Replace the installer and verify

Back on the **host**, confirm the same device and slot B again.

```sh
fastboot -s "$SERIAL" getvar product
fastboot -s "$SERIAL" getvar current-slot
```

Flash the normal boot image, **`system.img`**, to **`boot_b`**.

```sh
fastboot -s "$SERIAL" flash boot_b system.img &&
fastboot -s "$SERIAL" reboot
```

Check that Denial opens and responds to touch. Reconnect the serial terminal. It should show a login prompt. Log in as root with the password you set, then check the running system.

```sh
cat /proc/cmdline
systemctl is-active denial.service serial-getty@ttyGS0.service
systemctl is-enabled bonito-test.service
qbootctl -n 1
journalctl -b -u denial.service --no-pager | tail -60
nmcli device wifi list
timedatectl
```

Expect `bonito.mode=system`, two active services, `disabled` for the test service and a successful slot B. If USB still opens a root shell automatically, keep the phone on a trusted computer and recheck the slot and boot image.

The default timezone is `Asia/Tokyo`. Set your zone with `timedatectl set-timezone` and check clock synchronization once online.

## Recovery and logs

- If the phone loops at the Google logo, hold Power and Volume Down until Fastboot Mode appears. Recheck the active slot. Reflash `boot_b` with `test.img` during setup or `system.img` after provisioning.
- On a provisioning error, the test image starts a BusyBox diagnostic shell. In that shell, run `touch /run/connected` within three minutes to cancel the diagnostic reboot timer. If the root filesystem mounted, read `/rootfs/install/provision.log` and `/rootfs/install/kernel.log`. After a successful boot the same logs are under `/install`.
- To return to stock, follow [Google’s factory image instructions for bonito](https://developers.google.com/android/images#bonito). A stock boot requires matching boot and overlay images. Keep the bootloader unlocked while custom images are installed.
