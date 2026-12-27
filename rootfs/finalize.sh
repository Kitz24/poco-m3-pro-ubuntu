#!/bin/bash
# Turn the package tree into the phone's system. Safe to re-run. usage: POCO_PASSWORD=... finalize.sh
set -euo pipefail
: "${POCO_PASSWORD:?set POCO_PASSWORD to the password for the user}"
P=$HOME/poco-linux; cd $P/rootfs; K=$(cat $P/out/include/config/kernel.release)
S=$(mktemp -d); trap 'rm -rf -- "$S"' EXIT
mkdir -p $S/usr/lib/modules $S/usr/lib/firmware $S/var/lib/poco
cp -a overlay/. $S/
cp -a $P/build/modroot/lib/modules/$K $S/usr/lib/modules/
cp $P/stock/firmware/{soc2_2_ram_*,WIFI_RAM_CODE_soc2_2_*,WMT_SOC.cfg,BT_FW.cfg,wifi.cfg,txpowerctrl.cfg,nt36672c_tm_01_ts_fw.bin,aw87559_pid_5a_fm_0.bin} $S/usr/lib/firmware/
printf '\n# 40 MHz channels on 2.4 GHz (the driver uses 20 without this)\nSta2gBw 1\n' >> $S/usr/lib/firmware/wifi.cfg
# this phone's own factory radio data (stock/nvdata, never published); without it Wi-Fi is untuned and Bluetooth stays off
[ -f $P/stock/nvdata/WIFI ] && cp $P/stock/nvdata/WIFI $S/var/lib/poco/wifi.bin && cp $P/stock/nvdata/BT_Addr $S/var/lib/poco/bt.bin || echo "NOTE: no factory radio data"
printf 'krishna:%s\n' "$POCO_PASSWORD" > $S/var/lib/poco/.pw
[ -f ssh-key.pub ] && cp ssh-key.pub $S/var/lib/poco/ssh-key.pub
tar -C $S -cf - . | ./in-ns.sh /bin/bash -c '
set -e
tar --no-same-owner --keep-directory-symlink -xf - -C /
chmod 755 / /etc /usr /usr/lib /var /var/lib; chmod 700 /var/lib/poco; chmod 600 /var/lib/poco/* /var/lib/poco/.pw
echo poco > /etc/hostname; printf "127.0.0.1 localhost\n127.0.1.1 poco\n::1 localhost ip6-localhost\n" > /etc/hosts
echo "LABEL=poco-ubuntu / ext4 noatime,errors=remount-ro,x-systemd.growfs 0 1" > /etc/fstab
id krishna >/dev/null 2>&1 || useradd -m -s /bin/bash krishna
for g in sudo adm audio video render input netdev bluetooth plugdev dialout lpadmin; do getent group $g >/dev/null && usermod -aG $g krishna; done
chpasswd < /var/lib/poco/.pw; rm /var/lib/poco/.pw
passwd -l root >/dev/null
if [ -f /var/lib/poco/ssh-key.pub ]; then install -d -m700 -o krishna -g krishna /home/krishna/.ssh; install -m600 -o krishna -g krishna /var/lib/poco/ssh-key.pub /home/krishna/.ssh/authorized_keys; rm /var/lib/poco/ssh-key.pub; fi
printf "PasswordAuthentication yes\nMaxAuthTries 4\nKbdInteractiveAuthentication no\nPermitRootLogin no\n" > /etc/ssh/sshd_config.d/10-poco.conf
systemctl enable poco-hw.service poco-radio.service poco-screen.service poco-sdcard.service poco-charge.service poco-charge-guard.service poco-sshkeys.service greetd.service serial-getty@ttyGS0.service bluetooth.service >/dev/null
glib-compile-schemas /usr/share/glib-2.0/schemas
ln -sf /usr/bin/fdfind /usr/local/bin/fd; ln -sf /usr/bin/batcat /usr/local/bin/bat
systemctl set-default graphical.target >/dev/null; systemctl mask NetworkManager-wait-online.service >/dev/null
locale-gen en_US.UTF-8 en_IN.UTF-8 >/dev/null 2>&1 || true; echo "LANG=en_IN.UTF-8" > /etc/default/locale
ln -sf /usr/share/zoneinfo/Asia/Kolkata /etc/localtime; echo Asia/Kolkata > /etc/timezone
: > /etc/machine-id; rm -f /var/lib/dbus/machine-id /etc/ssh/ssh_host_* /usr/sbin/policy-rc.d /etc/apt/apt.conf.d/99build
rm -f /etc/resolv.conf; ln -s ../run/systemd/resolve/stub-resolv.conf /etc/resolv.conf
apt-get clean; depmod '"$K"'
ls -ld / /home/krishna /var/lib/poco; ls /usr/lib/firmware | head -20; id krishna; ls /usr/libexec/phrog-greetd-session /usr/share/wayland-sessions; ls /etc/greetd; systemctl is-enabled greetd'
