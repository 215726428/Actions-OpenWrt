#!/bin/bash
sed -i 's/192.168.1.1/10.0.0.2/g' package/base-files/files/bin/config_generate

# 1. 用最新的 sing-box 源码替换官方旧版（满足 homeproxy >= 1.15.0 和 momo）
rm -rf feeds/packages/net/sing-box
git clone --depth=1 https://github.com/nikkinikki-org/OpenWrt-momo.git /tmp/momo_repo
cp -rf /tmp/momo_repo/sing-box feeds/packages/net/sing-box 2>/dev/null || git clone --depth=1 https://github.com/kenzok8/openwrt-packages.git /tmp/kenzo_repo
[ ! -d feeds/packages/net/sing-box ] && cp -rf /tmp/kenzo_repo/sing-box feeds/packages/net/sing-box

# 2. 直接补全 ssr-plus 所需的 3proxy 源码
# 2. 直接补全 ssr-plus 所需的 3proxy 源码（从 kenzo 源获取）
rm -rf feeds/packages/net/3proxy
[ ! -d /tmp/kenzo_repo ] && git clone --depth=1 https://github.com/kenzok8/openwrt-packages.git /tmp/kenzo_repo
cp -rf /tmp/kenzo_repo/3proxy feeds/packages/net/3proxy

# 3. 刷新索引
./scripts/feeds update -i
./scripts/feeds install -a
