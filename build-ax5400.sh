#!/bin/bash
set -e
sudo apt-get update
sudo apt-get install -y build-essential clang flex bison g++ gawk gcc-multilib g++-multilib gettext libncurses-dev libssl-dev python3-setuptools rsync swig unzip zlib1g-dev file wget zstd
git clone -b c3po-tag-8021q https://github.com/kuncy7/openwrt-nss-edma.git openwrt
cd openwrt
git config user.email "ci@local"
git config user.name "ci"
H=$(git log --oneline | grep -i "debug aids" | head -1 | cut -d" " -f1)
if [ -n "$H" ]; then git revert --no-edit $H; fi
echo >> feeds.conf.default
cat >> feeds.conf.default <<"EOF"
src-git passwall_packages https://github.com/Openwrt-Passwall/openwrt-passwall-packages.git;main
src-git passwall https://github.com/Openwrt-Passwall/openwrt-passwall.git;main
EOF
./scripts/feeds update -a
./scripts/feeds install -a
cp .github/ci/ipq50xx/common.config .config
cat .github/ci/ipq50xx/std.config >> .config
cat .github/ci/ipq50xx/kmods-extra.config >> .config
cat ../ax5400-passwall.config >> .config
make defconfig
for k in CONFIG_PACKAGE_nss-tools-dwmac CONFIG_PACKAGE_luci-app-passwall CONFIG_PACKAGE_dnsmasq-full CONFIG_PACKAGE_xray-core CONFIG_PACKAGE_kmod-tun CONFIG_TARGET_qualcommax_ipq50xx_DEVICE_xiaomi_redmi-ax5400; do
  grep -q "^$k=y" .config || { echo "MISSING $k"; exit 1; }
done
grep -q "CONFIG_TARGET_MULTI_PROFILE is not set" .config || echo "WARN: multi profile may be on"
make -j$(nproc) download V=s
make -j$(nproc) V=s || make -j1 V=s
ls -l bin/targets/qualcommax/ipq50xx/
