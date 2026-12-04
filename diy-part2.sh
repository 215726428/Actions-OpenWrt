#!/bin/bash
sed -i 's/192.168.1.1/192.168.1.1/g' package/base-files/files/bin/config_generate
rm -rf feeds/packages/lang/golang
U="https://github.com"
git clone --depth=1 $U/kenzok8/golang -b 1.26 feeds/packages/lang/golang

# 1. 删除报错的 geoview 与 hysteria 独立组件
rm -rf feeds/smpackage/geoview package/feeds/smpackage/geoview feeds/small/geoview package/feeds/small/geoview
rm -rf feeds/smpackage/hysteria package/feeds/smpackage/hysteria feeds/small/hysteria package/feeds/small/hysteria
sed -i 's/+hysteria//g' feeds/smpackage/*/Makefile package/feeds/smpackage/*/Makefile feeds/small/*/Makefile package/feeds/small/*/Makefile

# 2. 移除 SSR-Plus 对已下架的 3proxy 的依赖
sed -i 's/+3proxy//g' feeds/smpackage/luci-app-ssr-plus/Makefile package/feeds/smpackage/luci-app-ssr-plus/Makefile feeds/small/luci-app-ssr-plus/Makefile package/feeds/small/luci-app-ssr-plus/Makefile

# 3. 删除与官方 24.10 文件冲突的第三方 luci-app-tailscale 和 luci-app-zerotier（保留官方 tailscale/zerotier 主程序）
rm -rf feeds/smpackage/luci-app-tailscale package/feeds/smpackage/luci-app-tailscale
rm -rf feeds/smpackage/luci-app-zerotier package/feeds/smpackage/luci-app-zerotier
./scripts/feeds update -i
