#!/bin/bash
sed -i 's/192.168.1.1/192.168.1.1/g' package/base-files/files/bin/config_generate
rm -rf feeds/packages/lang/golang
U="https://github.com"
git clone --depth=1 $U/kenzok8/golang -b 1.26 feeds/packages/lang/golang

# 1. 移除报错的 geoview 与 hysteria 独立组件
rm -rf feeds/smpackage/geoview package/feeds/smpackage/geoview feeds/small/geoview package/feeds/small/geoview
rm -rf feeds/smpackage/hysteria package/feeds/smpackage/hysteria feeds/small/hysteria package/feeds/small/hysteria
sed -i 's/+hysteria//g' feeds/smpackage/*/Makefile package/feeds/smpackage/*/Makefile feeds/small/*/Makefile package/feeds/small/*/Makefile

# 2. 移除 SSR-Plus 对已下架的 3proxy 的强依赖
sed -i 's/3proxy//g' feeds/smpackage/luci-app-ssr-plus/Makefile package/feeds/smpackage/luci-app-ssr-plus/Makefile feeds/small/luci-app-ssr-plus/Makefile package/feeds/small/luci-app-ssr-plus/Makefile

# 3. 用 small 源里最新的 sing-box (1.15+) 覆盖官方旧版，彻底解决 HomeProxy 版本报错
rm -rf feeds/packages/net/sing-box package/feeds/packages/sing-box
cp -r feeds/small/sing-box feeds/packages/net/sing-box

# 4. 解决 luci-app-tailscale / zerotier 与官方包的文件冲突
rm -rf feeds/smpackage/luci-app-tailscale/root/etc/config/tailscale feeds/smpackage/luci-app-tailscale/root/etc/init.d/tailscale
rm -rf package/feeds/smpackage/luci-app-tailscale/root/etc/config/tailscale package/feeds/smpackage/luci-app-tailscale/root/etc/init.d/tailscale
rm -rf feeds/smpackage/luci-app-zerotier/root/etc/init.d/zerotier package/feeds/smpackage/luci-app-zerotier/root/etc/init.d/zerotier

./scripts/feeds update -i && ./scripts/feeds install -f sing-box
