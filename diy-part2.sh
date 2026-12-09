#!/bin/bash
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#
# File name: diy-part2.sh
# Description: OpenWrt 25.12 佛跳墙终极完全体（Argon 全中文 + 旁路由高可用 + 全插件固化版）
#

# ================= 1. 基础网络、主机名与默认主题 =================
sed -i 's/192.168.1.1/10.0.0.2/g' package/base-files/files/bin/config_generate
sed -i 's/OpenWrt/Luckychen-Router/g' package/base-files/files/bin/config_generate
sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile 2>/dev/null || true
sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci-ssl-openssl/Makefile 2>/dev/null || true

# ================= 2. 植入专属签名 "By Luckychen" =================
sed -i "s/DISTRIB_DESCRIPTION='*.*'/DISTRIB_DESCRIPTION='OpenWrt 25.12 By Luckychen '/g" package/base-files/files/etc/openwrt_release 2>/dev/null || true

cat << 'EOF' > package/base-files/files/etc/banner
  _______                     ________        __

 |       |.-----.-----.-----.|  |  |  |.----.|  |_
 |   -   ||  _  |  -__|     ||  |  |  ||   _||   _|
 |_______||   __|_____|__|__||________||__|  |____|
          |__| W I R E L E S S   F R E E D O M
 -----------------------------------------------------
  OpenWrt 25.12 佛跳墙完全体 | Built By Luckychen
 -----------------------------------------------------
EOF

find feeds/luci/themes/luci-theme-argon -type f -name "footer*" -exec sed -i 's|Powered by|By Luckychen \& Powered by|g' {} + 2>/dev/null || true

# ================= 3. 核心依赖修复与新版 sing-box / 3proxy 补齐 =================
rm -rf feeds/packages/net/sing-box
SB_PATH=$(find package/ feeds/ -maxdepth 4 -type d -name "sing-box" | head -n 1)
if [ -n "$SB_PATH" ]; then
    cp -rf "$SB_PATH" feeds/packages/net/sing-box
    echo ">>> 已成功替换最新版 sing-box: $SB_PATH"
fi

# 强制清理所有源中可能存在的残缺/冲突 3proxy（防止干扰判断与优先级覆盖）
find package/ feeds/ -maxdepth 4 -type d -name "3proxy" -exec rm -rf {} + 2>/dev/null || true

# 无条件从 coolsnowwolf/packages 拉取完整 3proxy 源码
mkdir -p package/network/services/3proxy
git clone --depth=1 --filter=blob:none --sparse https://github.com/coolsnowwolf/packages.git /tmp/lean-pkgs
(cd /tmp/lean-pkgs && git sparse-checkout set net/3proxy)
cp -rf /tmp/lean-pkgs/net/3proxy/* package/network/services/3proxy/
rm -rf /tmp/lean-pkgs

# 精准向 Makefile 注入新版 GCC (GCC 14/15) 与 Musl 1.2.5 强力容错参数
sed -i '/include \$(INCLUDE_DIR)\/package.mk/a TARGET_CFLAGS += -Wno-error -Wno-implicit-function-declaration -Wno-int-conversion -Wno-incompatible-pointer-types -fcommon' package/network/services/3proxy/Makefile
# 防止源码自带的 Makefile.Linux 覆盖掉我们的 CFLAGS
find package/network/services/3proxy/ -type f -name "Makefile*" -exec sed -i 's/-Wall/-Wall -Wno-error -Wno-implicit-function-declaration -Wno-int-conversion -Wno-incompatible-pointer-types -fcommon/g' {} + 2>/dev/null || true
echo ">>> 已成功强制拉取并完成 GCC 14/15 兼容加固的 3proxy 源码包"


# ================= 4. 全量扫描简体中文包并强制写入底层必装列表 =================
I18N_PKGS="luci-theme-argon luci-app-argon-config luci-i18n-base-zh-cn luci-i18n-firewall-zh-cn luci-i18n-package-manager-zh-cn luci-i18n-tailscale-community-zh-cn"
for dir in $(find package/ feeds/ -maxdepth 4 -type d \( -name "zh_Hans" -o -name "zh-cn" \) 2>/dev/null); do
    pkg_dir=$(dirname "$(dirname "$dir")")
    pkg_name=$(basename "$pkg_dir")
    if [[ "$pkg_name" == luci-app-* ]]; then
        i18n_name="luci-i18n-${pkg_name#luci-app-}-zh-cn"
        I18N_PKGS="$I18N_PKGS $i18n_name"
    fi
done
I18N_PKGS=$(echo "$I18N_PKGS" | tr ' ' '\n' | sort -u | tr '\n' ' ')
sed -i "s/^DEFAULT_PACKAGES:=/DEFAULT_PACKAGES:=${I18N_PKGS} /g" include/target.mk

# ================= 5. 首次开机初始化脚本（全部实战痛点 100% 固化） =================
mkdir -p files/etc/uci-defaults
cat << 'EOF' > files/etc/uci-defaults/99-luckychen-init
#!/bin/sh

# 5.1 锁定系统简体中文、北京时区与 Argon 主题
uci set luci.main.lang='zh_cn'
uci set luci.main.mediaurlbase='/luci-static/argon'
uci set system.@system[0].hostname='Luckychen-Router'
uci set system.@system[0].zonename='Asia/Shanghai'
uci set system.@system[0].timezone='CST-8'

# 5.2 修复 OpenWrt 25.12 在线 apk update 拉取本地自定义源报错 error 4
sed -i '/helloworld\|kenzo\|momo\|nikki\|oaf\|small/s/^/#/' /etc/apk/repositories.d/*.list 2>/dev/null || true

# 5.3 修复网页版 TTYD 终端默认拒绝连接的问题
uci set ttyd.@ttyd[0].enable='1'
uci -q delete ttyd.@ttyd[0].interface

# 5.4 解决 OpenWrt 25.12 netifd 自动抹除 tailscale0 虚拟网卡 IPv4 地址的 Bug
uci set network.tailscale=interface
uci set network.tailscale.proto='none'
uci set network.tailscale.device='tailscale0'

# 5.5 预设旁路由网络（主 IP 10.0.0.2 + 独立别名浮动网关 10.0.0.250 对接 Alpine 双活哨兵）
uci set network.lan.ipaddr='10.0.0.2'
uci set network.lan.netmask='255.255.255.0'
uci set network.lan.gateway='10.0.0.1'
uci add_list network.lan.dns='223.5.5.5'
uci set dhcp.lan.ignore='1'

uci set network.lan_vip=interface
uci set network.lan_vip.proto='static'
uci set network.lan_vip.device='@lan'
uci set network.lan_vip.ipaddr='10.0.0.250'
uci set network.lan_vip.netmask='255.255.255.0'

# 5.6 开启 LAN 区域 IP 动态伪装、纳入 lan_vip 到 lan 区域并开启内核全球转发
uci set firewall.@zone[0].masq='1'
uci add_list firewall.@zone[0].network='lan_vip'
sysctl -w net.ipv4.ip_forward=1
sysctl -w net.ipv6.conf.all.forwarding=1
grep -q "net.ipv4.ip_forward=1" /etc/sysctl.conf || echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf

# 5.7 首次开机自动禁用非主力科学插件与 ZeroTier 自启（避免端口冲突与内存占用）
uci set zerotier.global.enabled='0'
uci set tailscale.settings.enabled='0'
uci commit luci
uci commit system
uci commit ttyd
uci commit network
uci commit dhcp
uci commit firewall
uci commit zerotier
uci commit tailscale
/etc/init.d/tailscale disable 2>/dev/null || true
/etc/init.d/ttyd enable 2>/dev/null || true
/etc/init.d/zerotier disable 2>/dev/null || true
for svc in passwall passwall2 openclash shadowsocksr momo nikki; do
    [ -x "/etc/init.d/$svc" ] && /etc/init.d/$svc disable
done

exit 0
EOF

# ================= 6. 原生注入全简体中文【VPN -> ZeroTier】LuCI 网页管理界面 =================
mkdir -p files/usr/share/luci/menu.d files/usr/share/rpcd/acl.d files/www/luci-static/resources/view/zerotier

cat << 'EOF' > files/usr/share/luci/menu.d/luci-app-zerotier.json
{
	"admin/vpn": {
		"title": "VPN",
		"order": 45,
		"action": {
			"type": "firstchild",
			"recurse": true
		}
	},
	"admin/vpn/zerotier": {
		"title": "ZeroTier",
		"order": 10,
		"action": {
			"type": "view",
			"path": "zerotier/settings"
		},
		"depends": {
			"acl": [ "luci-app-zerotier" ]
		}
	}
}
EOF

cat << 'EOF' > files/usr/share/rpcd/acl.d/luci-app-zerotier.json
{
	"luci-app-zerotier": {
		"description": "Grant UCI and file access for luci-app-zerotier",
		"read": {
			"uci": [ "zerotier" ]
		},
		"write": {
			"uci": [ "zerotier" ]
		}
	}
}
EOF

cat << 'EOF' > files/www/luci-static/resources/view/zerotier/settings.js
'use strict';
'require view';
'require form';
'require uci';

return view.extend({
	load: function() {
		return uci.load('zerotier');
	},
	render: function() {
		var m, s, o;
		m = new form.Map('zerotier', _('ZeroTier 异地组网'),
			_('ZeroTier 是一个基于 P2P 的虚拟局域网内网穿透工具，平时禁用不占内存，随时开启即可加入虚拟网络。'));

		s = m.section(form.NamedSection, 'global', 'zerotier', _('全局设置'));
		s.addremove = false;

		o = s.option(form.Flag, 'enabled', _('启用 ZeroTier'), _('勾选后点击“保存并应用”即可启动 ZeroTier 服务。'));
		o.rmempty = false;

		o = s.option(form.Flag, 'nat', _('自动允许客户端 NAT'), _('允许异地组网客户端通过本机访问内网（10.0.0.0/24）其他设备。'));
		o.rmempty = false;

		s = m.section(form.TypedSection, 'network', _('虚拟网络列表'));
		s.anonymous = true;
		s.addremove = true;

		o = s.option(form.Value, 'id', _('16位网络 ID (Network ID)'), _('请填写 ZeroTier Central 控制台分配的 16 位网络 ID。'));
		o.datatype = 'and(hexstring,rangelength(16,16))';
		o.rmempty = false;

		o = s.option(form.Flag, 'allow_managed', _('允许分配托管 IP'), _('允许 ZeroTier 控制器为本机分配虚拟局域网 IP。'));
		o.default = '1';

		o = s.option(form.Flag, 'allow_default', _('允许默认路由'), _('允许将本机所有外网流量路由至 ZeroTier 出口节点。'));
		o.default = '0';

		return m.render();
	}
});
EOF

chmod +x files/etc/uci-defaults/99-luckychen-init
