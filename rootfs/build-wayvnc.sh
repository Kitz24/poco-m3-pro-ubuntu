#!/bin/bash
# Build wayvnc with our one-line patch. Run as root on the phone (or any arm64 Ubuntu 26.04), with w.tgz
# (https://github.com/any1/wayvnc/archive/refs/tags/v0.9.1.tar.gz) and the patch in the current folder.
# Leaves ./wayvnc here and removes the build packages again.
set -e; export LC_ALL=C; export DEBIAN_FRONTEND=noninteractive; H=$PWD
dpkg-query -W -f '${Package}\n' | sort > before.txt
clean() { cd "$H"; dpkg-query -W -f '${Package}\n' | sort > now.txt; comm -13 before.txt now.txt > added.txt; [ -s added.txt ] || return 0
  # remove only what this script added: stop if apt wants to take anything else along
  apt-get purge -s $(cat added.txt) | sed -n 's/^Purg \([^ ]*\).*/\1/p' | sort -u > plan.txt
  if [ -n "$(comm -23 plan.txt added.txt)" ]; then echo "not cleaning up, apt would also remove:"; comm -23 plan.txt added.txt; return 1; fi
  apt-get purge -y -q $(cat added.txt) 2>&1 | tail -1; }
trap clean EXIT
apt-get install -y -q --no-install-recommends gcc libc6-dev meson ninja-build pkg-config patch scdoc libneatvnc-dev libaml-dev libdrm-dev libgbm-dev \
  libpixman-1-dev libwayland-dev libxkbcommon-dev libjansson-dev libpam0g-dev > install.log 2>&1 || { tail -5 install.log; exit 1; }
rm -rf wayvnc-0.9.1; tar xzf w.tgz; cd wayvnc-0.9.1; patch -p1 < ../wayvnc-no-output-power.patch
meson setup build --buildtype=release -Dman-pages=disabled -Dtests=false > ../meson.log 2>&1 || { tail -15 ../meson.log; exit 1; }
ninja -C build > ../ninja.log 2>&1 || { tail -15 ../ninja.log; exit 1; }
strip -o ../wayvnc build/wayvnc; ls -l ../wayvnc
