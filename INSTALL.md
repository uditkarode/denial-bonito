# Installing on bonito with the Samsung panel

This is the procedure used on one unlocked Pixel 3a XL with **slot B active**, adjusted for the combined package set in this repository. The new images have been build-tested only. Read [the hardware checks and limitations](README.md) first. The tested bootloader was `b4s4-0.4-8048689`.

**This erases userdata, clears the slot B device tree overlay and replaces the boot image on slot B.** Both slots share userdata. Switching slots cannot restore it. Keep the phone connected only to a trusted computer until you finish the console setup. The test image gives anyone with USB access a root shell.

## 1. Identify the device

Use a computer with adb, fastboot and a serial terminal such as GNU Screen. Confirm the panel in Android before rebooting. Connect only the intended phone.

```sh
adb shell getprop ro.product.device
adb shell logcat -b kernel -d | grep -i 'Successfully bind display panel'
```

Continue only for `bonito` and `dsi_sofef00_sdc_1080p_cmd_display`. Build the images with [build.sh](build.sh) first. If you built elsewhere, copy the three image files to the flashing computer and compare their SHA-256 hashes with the build output. Run the host commands below from the directory containing the images.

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

Check for `bonito`, an unlocked bootloader and `b`. Stop if these checks disagree. Slot A and the Tianma panel have not been tested.

## 2. Install the filesystem and first boot image

The kernel already includes the Samsung device tree. Clear the old overlay and write the matching boot image in the same fastboot session. **Do not reboot between erasing dtbo and flashing boot.** The original boot image looped at the Google logo with the overlay erased.

```sh
fastboot -s "$SERIAL" erase dtbo_b &&
fastboot -s "$SERIAL" erase userdata &&
fastboot -s "$SERIAL" -S 128M flash userdata userdata.img &&
fastboot -s "$SERIAL" flash boot_b test.img &&
fastboot -s "$SERIAL" reboot
```

If any command fails, stay in fastboot and resolve the error before rebooting. The first boot installs Debian packages from `/install` on the phone. Wait for the Denial welcome screen. The USB device can appear before the installer finishes.

## 3. Finish provisioning over USB

The gadget identifies itself as **Denial diagnostic**. Allow it if macOS asks. Look for the new serial port. Typical names are `/dev/cu.usbmodem*` on macOS and `/dev/ttyACM*` on Linux. Substitute the actual port in this example.

```sh
screen /dev/ttyACM0 115200
```

In the **serial terminal**, press Return and type `stty sane` even if the characters are invisible. The temporary shell starts with echo disabled. Check the installation before changing passwords or resizing anything.

```sh
cat /etc/bonito-denial
systemctl is-active denial.service
findmnt -rn -o SOURCE /
grep '^PARTNAME=' /sys/class/block/mmcblk0p72/uevent
qbootctl -c
qbootctl -n 1
```

Expect `bonito-sdc`, an active session, root on `/dev/mmcblk0p72`, `PARTNAME=userdata` and slot B (index 1). The bundled qbootctl service marks a successful boot. If slot B is still unmarked after a healthy boot, run `qbootctl -m` and check `qbootctl -n 1` again. Stop if the device or partition differs.

Set a unique root password interactively and confirm that it succeeded. The graphical session starts automatically as `pixel`. A root password protects the serial login only.

```sh
passwd root
passwd -S root
```

Check for status `P`. Expand ext4 to fill userdata and enable the normal serial login for the next boot. Leave off `--now` so the two services never compete for the console.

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

**`system.img` is a boot image. Its destination is `boot_b`.** Leave userdata in place.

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

Look for `bonito.mode=system`, two active services, a disabled test service and a successful slot. The test unit also requires `bonito.mode=test` to run. If you still get an automatic root shell, keep USB private and recheck the active slot and boot image.

The initial timezone is `Asia/Tokyo`. Use `timedatectl set-timezone` with your zone as needed. If the clock is far off, set the current time before relying on TLS and check synchronization once online.

## Recovery and logs

- If the phone loops at the Google logo, hold Power and Volume Down until Fastboot Mode appears. Recheck the active slot. For an incomplete installation, flash `test.img` to `boot_b` again. For an already provisioned system, flash `system.img` to `boot_b` again.
- On a provisioning error, the test image starts a BusyBox diagnostic shell. In that shell, run `touch /run/connected` within three minutes to cancel the diagnostic reboot timer. If the root filesystem mounted, read `/rootfs/install/provision.log` and `/rootfs/install/kernel.log`. After a successful boot the same logs are under `/install`.
- To return to stock, follow [Google’s factory image instructions for bonito](https://developers.google.com/android/images#bonito). A stock boot requires matching boot and overlay images. Keep the bootloader unlocked while custom images are installed.
