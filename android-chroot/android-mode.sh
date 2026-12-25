#!/system/bin/sh
# Rollback: switch back on exactly what ubuntu-mode.sh switched off
D=/data/local/ubuntu-mode; [ "$(id -u)" = 0 ] || exec su -c "sh $0"
rm -f $D/active; ok=0; : > $D/.left
for p in $(cat $D/disabled-by-us.txt); do
  if pm enable --user 0 "$p" >/dev/null 2>&1; then ok=$((ok+1)); else echo "$p" >> $D/.left; echo "could not enable $p"; fi
done
mv $D/.left $D/disabled-by-us.txt
cmd package set-home-activity com.mi.android.globallauncher/com.miui.home.launcher.Launcher >/dev/null 2>&1
am start-user 999 >/dev/null 2>&1
echo "switched back on: $ok. Reboot to finish."
