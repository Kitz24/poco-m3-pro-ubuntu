#!/bin/bash
# Unpack Ubuntu's ARM base and install all packages into rootfs/ubuntu (fake root; needs qemu-user binfmt for aarch64).
set -euo pipefail
cd "$HOME/poco-linux/rootfs"
[ -d ubuntu/etc ] || { mkdir -p ubuntu; unshare --user --map-auto --map-root-user tar -xpzf ubuntu-base-26.04.1-base-arm64.tar.gz -C ubuntu --numeric-owner; }
./in-ns.sh /bin/bash -c "set -e
rm -f /etc/resolv.conf; ln -s /run/resolv.conf /etc/resolv.conf
printf '#!/bin/sh\nexit 101\n' > /usr/sbin/policy-rc.d; chmod +x /usr/sbin/policy-rc.d
printf 'Acquire::Retries \"3\";\nDpkg::Use-Pty \"0\";\nAPT::Sandbox::User \"root\";\n' > /etc/apt/apt.conf.d/99build
echo 'path-exclude=/usr/share/doc/*' > /etc/dpkg/dpkg.cfg.d/build
apt-get -qq update; apt-get -y -q --no-install-recommends install $(tr '\n' ' ' < packages.txt)"
