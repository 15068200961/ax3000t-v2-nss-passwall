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
git clone --depth 1 https://github.com/vernesong/OpenClash.git /tmp/OpenClash
cp -r /tmp/OpenClash/luci-app-openclash package/luci-app-openclash
./scripts/feeds update -a
./scripts/feeds install -a
cp .github/ci/ipq50xx/common.config .config
cat .github/ci/ipq50xx/256m.config >> .config
cat .github/ci/ipq50xx/kmods-extra.config >> .config
cat ../ax3000t-openclash.config >> .config
make defconfig
echo "=== openclash / ruby / deps in .config ==="
grep -iE "openclash|ruby|nft-tproxy|dnsmasq_full" .config || true
for k in CONFIG_PACKAGE_nss-tools-dwmac CONFIG_PACKAGE_dnsmasq-full CONFIG_PACKAGE_luci-app-openclash CONFIG_PACKAGE_ruby-yaml CONFIG_PACKAGE_kmod-nft-tproxy CONFIG_TARGET_qualcommax_ipq50xx_DEVICE_xiaomi_mi-router-ax3000t-v2; do
  grep -q "^$k=y" .config || { echo "MISSING $k"; exit 1; }
done
make -j$(nproc) download V=s
make -j$(nproc) V=s || make -j1 V=s
ls -l bin/targets/qualcommax/ipq50xx/
