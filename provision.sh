#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
root=${1:?Phonewave root required}
[[ $root == "$PWD/work/cache/image/out/root" && -f $root/etc/arch-release ]]
release=$(cat work/kernel/include/config/kernel.release)
modules=$root/usr/lib/modules/$release

cp -a work/kernel-root/lib/modules/. "$root/usr/lib/modules/"
cp -a work/firmware/usr/lib/firmware/. "$root/usr/lib/firmware/"
install -Dm644 bluetooth/bonito-bluetooth.service "$root/usr/lib/systemd/system/bonito-bluetooth.service"
chroot "$root" systemctl enable bonito-bluetooth.service
printf 'remoteproc-start=4080000.remoteproc\nrtc-offset=on\n' > "$modules/phone.conf"
install -Dm644 kernel/70-phone-sleep.conf "$modules/systemd/sleep.conf.d/70-phone-sleep.conf"
install -Dm644 kernel/rmtfs.conf "$root/etc/systemd/system/rmtfs.service.d/bonito.conf"
install -Dm644 /dev/stdin "$root/etc/systemd/system/remoteproc-start.service.d/bonito.conf" <<'UNIT'
[Unit]
Wants=rmtfs.service tqftpserv.service
After=rmtfs.service tqftpserv.service
Before=NetworkManager.service
UNIT

ucm=$root/usr/share/alsa/ucm2
install -Dm644 -t "$ucm/Google/sargo" audio/{sargo,HiFi}.conf
install -Dm644 audio/60-droidloom-playback.conf "$root/etc/pipewire/client.conf.d/60-droidloom-playback.conf"
install -Dm644 audio/60-bonito.conf "$root/etc/wireplumber/wireplumber.conf.d/60-bonito.conf"
install -Dm644 audio/LICENSE "$root/usr/share/licenses/bonito-audio/LICENSE"
mkdir -p "$ucm/conf.d/sdm660"
ln -s ../../Google/sargo/sargo.conf "$ucm/conf.d/sdm660/Google Pixel 3a.conf"

printf 'bonito\n' > "$root/etc/hostname"
printf '\nscale=DSI-1,2.5\n' >> "$root/etc/denial/outputs.conf"
python3 - "$root" <<'PYTHON'
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
for home in ("etc/skel", "var/lib/denial-setup"):
    path = root / home / ".config/denial/settings.json"
    settings = json.loads(path.read_text())
    settings.setdefault("apps", {})["scale"] = 1.0
    path.write_text(json.dumps(settings, indent=2) + "\n")
PYTHON
chroot "$root" systemctl disable sshd.service
chroot "$root" systemctl enable serial-getty@ttyGS0.service
chroot "$root" systemctl mask getty@tty1.service
printf 'units=denial.service serial-getty@ttyGS0.service\nsettle=60\n' > "$root/etc/slot-success.conf"

chroot "$root" pacman -Dk
chroot "$root" pacman -Q denial denial-flutter-engine epiphany droidloom-base droidloom-runtime droidloom-image
chroot "$root" /usr/bin/deniald --version
chroot "$root" /usr/bin/droidloomctl --version
for module in usb_f_acm panel-samsung-sofef00-bonito rmi_i2c ath10k_snoc snd_soc_sm8250 snd_soc_cs35l36 imx363 lc898219xi venus_dec qcom_stats; do
    modprobe -d "$root/usr" -S "$release" --show-depends "$module" >/dev/null
done
for unit in denial.service NetworkManager.service serial-getty@ttyGS0.service phonewave-droidloom.service; do
    chroot "$root" systemctl is-enabled "$unit"
done
test -s "$modules/phone.conf"
test -s "$root/usr/lib/firmware/qcom/sdm670/sargo/wlanmdsp.mbn.zst"
test -s "$ucm/conf.d/sdm660/Google Pixel 3a.conf"
grep -qx User=denial-setup "$root/etc/systemd/system/denial.service.d/user.conf"
test ! -s "$root/etc/machine-id"
test ! -e "$root/etc/pacman.d/gnupg"
private=$(find "$root" -xdev \( -name 'ssh_host_*' -o -name '*.nmconnection' -o -name authorized_keys \) -print -quit)
[[ -z $private ]] || { echo "Private file in image: $private" >&2; exit 1; }
[[ -z $(ls -A "$root/home") ]]
printf 'bonito-sdc\n' > "$root/etc/bonito-denial"
