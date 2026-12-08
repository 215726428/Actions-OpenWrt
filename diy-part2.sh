#!/bin/bash
#
# Copyright (c) 2019-2026 P3TERX <https://p3terx.com>
# Description: OpenWrt DIY script part 2 (After Update feeds)
#

# =========================================================
# 1. 解决第三方插件依赖冲突
# =========================================================

# 全自动搜索第三方源中最新版的 sing-box 并替换官方版本 (确保路径存在且包含 Makefile)
NEW_SINGBOX=$(find feeds/ -path "*/sing-box/Makefile" ! -path "feeds/packages/*" | head -n 1 | xargs dirname 2>/dev/null)
if [ -n "$NEW_SINGBOX" ] && [ -f "$NEW_SINGBOX/Makefile" ]; then
    rm -rf feeds/packages/net/sing-box
    cp -rf "$NEW_SINGBOX" feeds/packages/net/sing-box
fi


# 剔除 luci-app-ssr-plus 对失效包 3proxy 的依赖
SSR_MAKEFILE=$(find feeds/ -path "*luci-app-ssr-plus/Makefile" | head -n 1)
if [ -n "$SSR_MAKEFILE" ]; then
    sed -i 's/+3proxy//g' "$SSR_MAKEFILE"
    sed -i '/3proxy/d' "$SSR_MAKEFILE"
fi

# =========================================================
# 2. 网络与系统基础定制 (10.0.0.2 / 简体中文 / 北京时区)
# =========================================================

# 修改默认后台 IP 为 10.0.0.2
sed -i 's/192.168.1.1/10.0.0.2/g' package/base-files/files/bin/config_generate

# 修改默认主机名为 Luckychen-Router
sed -i "s/hostname='OpenWrt'/hostname='Luckychen-Router'/g" package/base-files/files/bin/config_generate

# 设置默认界面语言为简体中文 (zh_cn)
sed -i "s/option lang 'auto'/option lang 'zh_cn'/g" feeds/luci/modules/luci-base/root/etc/config/luci

# 设置默认时区为 CST-8 (Asia/Shanghai)
sed -i "s/timezone='UTC'/timezone='CST-8'/g" package/base-files/files/bin/config_generate
sed -i "/timezone='CST-8'/a\\t\tset system.@system[-1].zonename='Asia/Shanghai'" package/base-files/files/bin/config_generate

# =========================================================
# 3. 专属个性化签名 (By Luckychen)
# =========================================================

# 修改系统概览固件版本号与描述
BUILD_DATE=$(date +%y.%m.%d)
sed -i "s/DISTRIB_REVISION='.*'/DISTRIB_REVISION='R${BUILD_DATE} By Luckychen'/g" package/base-files/files/etc/openwrt_release
sed -i "s/DISTRIB_DESCRIPTION='.*'/DISTRIB_DESCRIPTION='OpenWrt 佛跳墙完全体 '/g" package/base-files/files/etc/openwrt_release

# 写入 Luckychen 专属 SSH / TTYD 登录 Banner
cat << 'EOF' > package/base-files/files/etc/banner
  _                _              _                

 | |   _   _  ___ | | ___   _ ___| |__   ___ _ __  
 | |  | | | |/ __|| |/ / | | / __| '_ \ / _ \ '_ \ 
 | |__| |_| | (__ |   <| |_| \__ \ | | |  __/ | | |
 |_____\__,_|\___||_|\_\\__, |___/_| |_|\___|_| |_|
                        |___/                      
 -----------------------------------------------------
  OpenWrt 25.12 佛跳墙完全体 | x86_64 ESXi Special
  Built by: Luckychen | Kernel 6.12 | 2GB RootFS
 -----------------------------------------------------
EOF

# 在 LuCI 网页后台底部页脚添加署名 (兼容 ucode 与旧版 luasrc)
for FOOTER in \
    "feeds/luci/themes/luci-theme-bootstrap/ucode/template/themes/bootstrap/footer.ut" \
    "feeds/luci/themes/luci-theme-bootstrap/luasrc/view/themes/bootstrap/footer.htm"; do
    if [ -f "$FOOTER" ]; then
        sed -i 's|<%= ver.distversion %>|<%= ver.distversion %> / Compiled by Luckychen|g' "$FOOTER"
        sed -i 's|<%=ver.distversion%>|<%=ver.distversion%> / Compiled by Luckychen|g' "$FOOTER"
    fi
done

# =========================================================
# 4. 自动兜底：全量勾选所有已启用插件的简体中文包 (防漏防错名)
# =========================================================

# 扫描 feeds 中所有简体中文语言包并自动追加到 .config
find feeds/ -type f -name "Makefile" | xargs grep -h "luci-i18n-.*-zh-cn" 2>/dev/null | \
sed -n 's/.*\(luci-i18n-[a-zA-Z0-9_-]*-zh-cn\).*/CONFIG_PACKAGE_\1=y/p' | \
sort -u >> .config

# =========================================================
# 5. 仅错开备用插件默认端口 (保留 PassWall/SSR/HomeProxy/OpenClash 原厂默认)
# =========================================================

# PassWall2 默认本地 Socks 端口改为 1082
find feeds/ -path "*luci-app-passwall2*" -type f -exec sed -i "s/'1080'/'1082'/g" {} +

# Momo 默认代理端口改为 7892，面板端口改为 9092
find feeds/ -path "*luci-app-momo*" -type f -exec sed -i "s/7890/7892/g; s/9090/9092/g" {} +

# Nikki 默认代理端口改为 7894，面板端口改为 9094
find feeds/ -path "*luci-app-nikki*" -type f -exec sed -i "s/7890/7894/g; s/9090/9094/g" {} +
