#!/system/bin/sh
# Start Ubuntu once the phone has booted and been unlocked the first time
while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done
while [ ! -d /data/data/com.termux/files/home ]; do sleep 2; done
# MIUI turns some apps back on at boot: switch them off again unless android-mode was used
[ -e /data/local/ubuntu-mode/active ] && sh /data/local/ubuntu-mode/ubuntu-mode.sh > /data/local/ubuntu-mode/run.log 2>&1 &
sleep 3; sh /data/local/ubuntu-desktop.sh > /data/local/tmp/ubuntu-autostart.log 2>&1
