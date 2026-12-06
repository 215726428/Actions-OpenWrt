#!/bin/bash
sed -i 's/192.168.1.1/10.0.0.2/g' package/base-files/files/bin/config_generate

# 1. 用最新的 sing-box 源码替换官方旧版（满足 homeproxy >= 1.15.0 和 momo）
rm -rf feeds/packages/net/sing-box
git clone --depth=1 https://github.com/nikkinikki-org/OpenWrt-momo.git /tmp/momo_repo
cp -rf /tmp/momo_repo/sing-box feeds/packages/net/sing-box 2>/dev/null || git clone --depth=1 https://github.com/kenzok8/openwrt-packages.git /tmp/kenzo_repo
[ ! -d feeds/packages/net/sing-box ] && cp -rf /tmp/kenzo_repo/sing-box feeds/packages/net/sing-box

# 2. 移除 ssr-plus 对已失效包 3proxy 的强制依赖
sed -i 's/+3proxy//g' feeds/small/luci-app-ssr-plus/Makefile feeds/helloworld/luci-app-ssr-plus/Makefile 2>/dev/null
# 3. 刷新索引
./scripts/feeds update -i
./scripts/feeds install -a
