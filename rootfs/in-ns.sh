#!/bin/bash
# Run a command inside the Ubuntu tree as a fake root (no real root needed). usage: in-ns.sh CMD...
set -e; R=$HOME/poco-linux/rootfs/ubuntu
exec unshare --user --map-auto --map-root-user --mount --pid --fork --kill-child bash -c '
R=$1; shift
mount --bind "$R" "$R"; mount --rbind /dev "$R/dev"; mount -t proc proc "$R/proc" 2>/dev/null || mount --rbind /proc "$R/proc"
mount -t tmpfs tmpfs "$R/run"; mkdir -p "$R/run/lock"; mount -t tmpfs tmpfs "$R/tmp"
cp /etc/resolv.conf "$R/run/resolv.conf"
export PATH=/usr/sbin:/usr/bin:/sbin:/bin HOME=/root LANG=C.UTF-8 DEBIAN_FRONTEND=noninteractive
exec chroot "$R" "$@"' _ "$R" "$@"
