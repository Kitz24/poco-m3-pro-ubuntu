#!/system/bin/sh
while [ "$(getprop sys.boot_completed)" != 1 ]; do sleep 2; done
echo 0 > /data/local/ubuntu-mode/boot-fails
