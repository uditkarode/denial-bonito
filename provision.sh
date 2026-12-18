#!/bin/bash
set -euo pipefail
cd /install
sha256sum --quiet -c SHA256SUMS
export DEBIAN_FRONTEND=noninteractive
apt-get -y --no-install-recommends install ./*.deb
rm -f /usr/sbin/policy-rc.d
dpkg --audit
depmod -a 7.3.7-sdm670
if ! id pixel >/dev/null 2>&1; then
    useradd -m -s /bin/bash -G audio,video,render,plugdev,netdev pixel
fi
install -m644 denial.service /etc/systemd/system/
mkdir -p /etc/systemd/system/denial.service.d
cat > /etc/systemd/system/denial.service.d/user.conf <<EOF
[Service]
User=pixel
Environment=TERMINAL=foot
EOF
printf 'DENIAL_SHELL_PROFILE=mobile\n' >> /etc/denial/session.conf
echo 'scale=DSI-1,2.5' >> /etc/denial/outputs.conf
cat > /etc/systemd/system/bonito-test.service <<'EOF'
[Unit]
Description=Bonito temporary test console
ConditionKernelCommandLine=bonito.mode=test
After=dev-ttyGS0.device
[Service]
ExecStart=/bin/bash -c 'stty -echo -icanon min 1 time 0; exec /bin/bash'
TTYPath=/dev/ttyGS0
StandardInput=tty-force
StandardOutput=tty
StandardError=tty
Restart=always
RestartSec=1
[Install]
WantedBy=multi-user.target
EOF
systemctl disable ssh.service ssh.socket || true
systemctl mask getty@tty1.service
systemctl enable NetworkManager systemd-resolved denial.service bonito-test.service
ln -sf /run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
ln -sf /usr/share/zoneinfo/Asia/Tokyo /etc/localtime
echo 'Asia/Tokyo' > /etc/timezone
echo 'LANG=C.UTF-8' > /etc/default/locale
systemctl enable qbootctl.service
echo 'bonito-sdc' > /etc/bonito-denial
echo 'Installed Denial on bonito'
