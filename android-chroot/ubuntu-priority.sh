#!/system/bin/sh
# Give running Ubuntu programs the same top priority as the app on screen
[ "$(id -u)" = 0 ] || exec su -c "sh $0"
ps=$(ls -l /proc/[0-9]*/root 2>/dev/null | grep -- '-> /data/local/ubuntu$' | grep -oE '/proc/[0-9]+' | cut -d/ -f3)
x=$(pgrep -f com.termux.x11.CmdEntryPoint)
for g in cpuset stune cpuctl; do for p in $x $ps; do echo $p > /dev/$g/top-app/cgroup.procs; done; done 2>/dev/null
up(){ n=$1; shift; t=$(for p in "$@"; do cat /proc/$p/task/*/stat; done 2>/dev/null | sed 's/^\([0-9]*\) (.*) /\1 /' | awk '$18==0{print $1}'); [ -n "$t" ] && renice -n $n -p $t; }
up -8 $x; up -5 $ps
echo "raised $(echo $x $ps | wc -w) Ubuntu programs"
