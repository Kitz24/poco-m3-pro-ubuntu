#!/bin/bash
# ext4 image of the system. Grows to the full partition on the first start. usage: [SHARE=1] make-image.sh OUT.img   SHARE=1 leaves out the factory radio data and the SSH key
set -euo pipefail
cd $HOME/poco-linux/rootfs; rm -f "$1"; truncate -s 6G "$1"
[ "${SHARE:-}" ] && HIDE='mount -t tmpfs -o mode=700 t ubuntu/var/lib/poco; mount -t tmpfs -o mode=700,uid=1000,gid=1000 t ubuntu/home/krishna/.ssh' || HIDE=true
unshare --user --map-auto --map-root-user --mount bash -c "set -e; $HIDE; "'exec "$@"' _ mke2fs -q -t ext4 -L poco-ubuntu -m 1 -O ^orphan_file,^metadata_csum_seed -E lazy_itable_init=0,lazy_journal_init=0 -d ubuntu "$1"
e2fsck -fn "$1" | tail -2; du -h "$1"
