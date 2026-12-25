#!/system/bin/sh
# If Android fails to finish booting 3 times in a row, restore the original app states
D=/data/local/ubuntu-mode; F=/data/system/users/0/package-restrictions.xml
n=$(( $(cat $D/boot-fails 2>/dev/null || echo 0) + 1 )); echo $n > $D/boot-fails
if [ $n -gt 3 ] && [ -s $D/package-restrictions.orig.xml ]; then
  cat $D/package-restrictions.orig.xml > $F; echo 0 > $D/boot-fails; echo "restored $(date)" >> $D/failsafe.log
fi
