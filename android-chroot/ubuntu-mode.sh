#!/system/bin/sh
# Switch off everything in disable.txt. Undo with android-mode.sh
D=/data/local/ubuntu-mode; [ "$(id -u)" = 0 ] || exec su -c "sh $0"
touch $D/active $D/disabled-by-us.txt; pm list packages -e --user 0 | sed 's/package://' > $D/.enabled
ok=0; bad=0
for p in $(cat $D/disable.txt); do
  grep -qxF "$p" $D/.enabled || continue
  if pm disable-user --user 0 "$p" >/dev/null 2>$D/.err; then
    grep -qxF "$p" $D/disabled-by-us.txt || echo "$p" >> $D/disabled-by-us.txt
    am force-stop --user 0 "$p"; ok=$((ok+1))
  else echo "could not disable $p: $(head -c 160 $D/.err)"; bad=$((bad+1)); fi
done
echo "switched off: $ok, refused: $bad"
# Stop Xiaomi's empty "Dual apps" profile (its data is kept)
[ -z "$(pm list packages -3 --user 999 2>/dev/null)" ] && am stop-user -f 999 >/dev/null 2>&1
exit 0
