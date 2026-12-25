#!/system/bin/sh
# Ubuntu XFCE on the phone screen via Termux:X11 (display :0, no network ports)
U=/data/local/ubuntu
LOG=/data/local/tmp/ubuntu-desktop.log
[ "$(id -u)" = 0 ] || exec su -c "sh $0"
# Top priority, like the app on screen; everything started below inherits it
for g in cpuset stune cpuctl; do echo $$ > /dev/$g/top-app/cgroup.procs; done 2>/dev/null
[ "$(cut -d' ' -f19 /proc/$$/stat)" = 0 ] && renice -n -5 -p $$
m(){ grep -q " $U/$1 " /proc/mounts || { mkdir -p $U/$1; mount $2 $U/$1; }; }
m dev "-o bind /dev"
m dev/pts "-t devpts devpts"
m dev/shm "-t tmpfs -o size=512m,mode=1777 tmpfs"
m proc "-t proc proc"
m sys "-t sysfs sysfs"
m sdcard "-o bind /data/media/0"
mkdir -p $U/tmp; chmod 1777 $U/tmp
if ! pgrep -f com.termux.x11.CmdEntryPoint >/dev/null; then
  rm -rf $U/tmp/.X0-lock $U/tmp/.X11-unix/X0
  CLASSPATH=$(pm path com.termux.x11 | head -1 | cut -d: -f2) TMPDIR=$U/tmp \
  XKB_CONFIG_ROOT=$U/usr/share/X11/xkb \
  setsid /system/bin/app_process / com.termux.x11.CmdEntryPoint :0 >$LOG 2>&1 </dev/null &
fi
am start -n com.termux.x11/com.termux.x11.MainActivity >/dev/null 2>&1
i=0; while [ ! -S $U/tmp/.X11-unix/X0 ] && [ $i -lt 20 ]; do sleep 1; i=$((i+1)); done
[ -S $U/tmp/.X11-unix/X0 ] || { echo "X server did not start, see $LOG"; exit 1; }
# Sound: Termux PulseAudio, reachable only from inside the phone
T=/data/data/com.termux/files
if [ -x $T/usr/bin/pulseaudio ] && ! pgrep -x pulseaudio >/dev/null; then
  su $(stat -c %u $T/home) -c "HOME=$T/home PREFIX=$T/usr TMPDIR=$T/usr/tmp PATH=$T/usr/bin:/system/bin LD_LIBRARY_PATH=$T/usr/lib $T/usr/bin/pulseaudio --start --exit-idle-time=-1 --load='module-native-protocol-tcp listen=127.0.0.1 auth-ip-acl=127.0.0.1 auth-anonymous=1'" >>$LOG 2>&1
fi
if ! pgrep -x xfce4-session >/dev/null; then
  setsid chroot $U /usr/bin/env -i HOME=/root USER=root LANG=C.UTF-8 TERM=xterm-256color DISPLAY=:0 \
    GDK_SCALE=2 XCURSOR_SIZE=48 NO_AT_SPI=1 PULSE_SERVER=127.0.0.1 PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
    dbus-launch --exit-with-session startxfce4 >>$LOG 2>&1 </dev/null &
fi
echo "Ubuntu desktop started"
