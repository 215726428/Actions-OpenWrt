#!/bin/bash
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#
# File name: diy-part2.sh
# Description: OpenWrt 25.12 佛跳墙完全体（Argon 全中文版 + 旁路由/VPN 终极固化）
#

# ================= 1. 基础网络、主机名、时区与默认主题 =================
# 修改默认 LAN 口 IP 为 10.0.0.2
sed -i 's/192.168.1.1/10.0.0.2/g' package/base-files/files/bin/config_generate

# 修改主机名为 Luckychen-Router
sed -i 's/OpenWrt/Luckychen-Router/g' package/base-files/files/bin/config_generate

# 设置默认主题为 Argon
sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile 2>/dev/null || true
sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci-ssl-openssl/Makefile 2>/dev/null || true

# ================= 2. 植入专属签名 "By Luckychen" =================
# 2.1 系统版本号描述注入
sed -i "s/DISTRIB_DESCRIPTION='*.*'/DISTRIB_DESCRIPTION='OpenWrt 25.12 By Luckychen '/g" package/base-files/files/etc/openwrt_release 2>/dev/null || true

# 2.2 SSH / TTYD 登录 Banner 定制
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

# 2.3 LuCI 网页页脚植入专属签名
find feeds/luci/themes/luci-theme-argon -type f -name "footer*" -exec sed -i 's|Powered by|By Luckychen \& Powered by|g' {} + 2>/dev/null || true

# ================= 3. 核心依赖修复与新版 sing-box 替换 =================
# 3.1 替换官方老旧 sing-box 为第三方源最新版
rm -rf feeds/packages/net/sing-box
SB_PATH=$(find package/ feeds/ -maxdepth 4 -type d -name "sing-box" | head -n 1)
if [ -n "$SB_PATH" ]; then
    cp -rf "$SB_PATH" feeds/packages/net/sing-box
    echo ">>> 已成功替换最新版 sing-box: $SB_PATH"
fi

# 3.2 剔除 ssr-plus 对失效包 3proxy 的依赖
SSR_MK=$(find package/ feeds/ -maxdepth 4 -path "*/luci-app-ssr-plus/Makefile" | head -n 1)
if [ -n "$SSR_MK" ]; then
    sed -i 's/+3proxy//g' "$SSR_MK"
    echo ">>> 已剔除 ssr-plus 的 3proxy 依赖"
fi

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

# ================= 5. 首次开机初始化脚本（旁路由、中文、VPN、防冲突全固化） =================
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

# 5.3 解决 OpenWrt 25.12 netifd 自动抹除 tailscale0 虚拟网卡 IPv4 地址的 Bug
uci set network.tailscale=interface
uci set network.tailscale.proto='none'
uci set network.tailscale.device='tailscale0'

# 5.4 预设旁路由网络防环路与双栈基础（网关指向 iKuai 10.0.0.1，关闭 LAN DHCP）
uci set network.lan.gateway='10.0.0.1'
uci add_list network.lan.dns='223.5.5.5'
uci set dhcp.lan.ignore='1'

# 5.5 开启 LAN 区域 IP 动态伪装与内核 IPv4/IPv6 全局转发（保证旁路由 NAT 及 Tailscale 内网回包）
uci set firewall.@zone[0].masq='1'
sysctl -w net.ipv4.ip_forward=1
sysctl -w net.ipv6.conf.all.forwarding=1
grep -q "net.ipv4.ip_forward=1" /etc/sysctl.conf || echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf

# 5.6 首次开机自动禁用非主力科学插件与 ZeroTier 自启（避免端口冲突与内存占用）
uci set zerotier.global.enabled='0'

uci commit luci
uci commit system
uci commit network
uci commit dhcp
uci commit firewall
uci commit zerotier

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
