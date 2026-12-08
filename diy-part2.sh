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

# 修改默认后台 IP 为 10.0.0.2，主机名为 Luckychen-Router
sed -i 's/192.168.1.1/10.0.0.2/g' package/base-files/files/bin/config_generate
sed -i "s/hostname='OpenWrt'/hostname='Luckychen-Router'/g" package/base-files/files/bin/config_generate

# 设置默认界面语言为简体中文 & 北京时区
sed -i "s/option lang 'auto'/option lang 'zh_cn'/g" feeds/luci/modules/luci-base/root/etc/config/luci
sed -i "s/timezone='UTC'/timezone='CST-8'/g" package/base-files/files/bin/config_generate
sed -i "/timezone='CST-8'/a\\t\tset system.@system[-1].zonename='Asia/Shanghai'" package/base-files/files/bin/config_generate

# 写入首次开机自动初始化脚本 (确保简体中文、Argon主题在首次开机后100%锁定生效)
mkdir -p package/base-files/files/etc/uci-defaults
cat << 'EOF' > package/base-files/files/etc/uci-defaults/99-luckychen-init
uci set luci.main.lang='zh_cn'
uci set luci.main.mediaurlbase='/luci-static/argon'
uci commit luci
rm -rf /tmp/luci-*
exit 0
EOF

# =========================================================
# 3. 专属个性化签名 (By Luckychen)
# =========================================================

BUILD_DATE=$(date +%y.%m.%d)
sed -i "s/DISTRIB_REVISION='.*'/DISTRIB_REVISION='R${BUILD_DATE} By Luckychen'/g" package/base-files/files/etc/openwrt_release
sed -i "s/DISTRIB_DESCRIPTION='.*'/DISTRIB_DESCRIPTION='OpenWrt 佛跳墙完全体 '/g" package/base-files/files/etc/openwrt_release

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

for FOOTER in \
    "feeds/luci/themes/luci-theme-bootstrap/ucode/template/themes/bootstrap/footer.ut" \
    "feeds/luci/themes/luci-theme-bootstrap/luasrc/view/themes/bootstrap/footer.htm" \
    "package/luci-theme-argon/ucode/template/themes/argon/footer.ut" \
    "package/luci-theme-argon/luasrc/view/themes/argon/footer.htm"; do
    if [ -f "$FOOTER" ]; then
        sed -i 's|<%= ver.distversion %>|<%= ver.distversion %> / Compiled by Luckychen|g' "$FOOTER"
        sed -i 's|<%=ver.distversion%>|<%=ver.distversion%> / Compiled by Luckychen|g' "$FOOTER"
    fi
done

# =========================================================
# 4. 精准检测翻译目录并写入底层 target.mk 必装列表 (100% 零漏包零报错)
# =========================================================

# 注入 Argon 主题与基础系统中文包
for base_pkg in luci-theme-argon luci-app-argon-config luci-i18n-base-zh-cn luci-i18n-firewall-zh-cn luci-i18n-package-manager-zh-cn; do
    sed -i "s/DEFAULT_PACKAGES:=/DEFAULT_PACKAGES:=$base_pkg /g" include/target.mk
done

# 逐个核对所有已选插件的源码目录中是否存在 po/zh_Hans 或 po/zh-cn，存在则注入必装列表
APP_LIST="argon-config passwall passwall2 homeproxy ssr-plus openclash mosdns momo nikki oaf eqos access-control control-weburl upnp diskman ddns ttyd vlmcsd tailscale zerotier"

for app in $APP_LIST; do
    APP_DIR=$(find feeds/ package/ -maxdepth 4 -type d -name "luci-app-$app" | head -n 1)
    if [ -n "$APP_DIR" ] && { [ -d "$APP_DIR/po/zh_Hans" ] || [ -d "$APP_DIR/po/zh-cn" ]; }; then
        sed -i "s/DEFAULT_PACKAGES:=/DEFAULT_PACKAGES:=luci-i18n-$app-zh-cn /g" include/target.mk
    fi
done

# =========================================================
# 5. 仅错开备用插件默认端口 (保留 PassWall/SSR/HomeProxy/OpenClash 原厂默认)
# =========================================================

find feeds/ -path "*luci-app-passwall2*" -type f -exec sed -i "s/'1080'/'1082'/g" {} +
find feeds/ -path "*luci-app-momo*" -type f -exec sed -i "s/7890/7892/g; s/9090/9092/g" {} +
find feeds/ -path "*luci-app-nikki*" -type f -exec sed -i "s/7890/7894/g; s/9090/9094/g" {} +
