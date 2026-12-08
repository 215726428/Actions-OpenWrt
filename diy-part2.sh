# ==============================================================================
# 【Luckychen 终极完全体增强补丁】解决所有已发现的 25.12 + 旁路由 + VPN 痛点
# ==============================================================================

# 1. 解决 OpenWrt 25.12 在线 apk update 拉取不存在的第三方源导致 error 4 的问题
mkdir -p files/etc/uci-defaults
cat << 'EOF' >> files/etc/uci-defaults/99-luckychen-init

# --- 修复 apk 软件源（注释掉本地自定义第三方源，保留官方源开箱可用） ---
sed -i '/helloworld\|kenzo\|momo\|nikki\|oaf\|small/s/^/#/' /etc/apk/repositories.d/*.list 2>/dev/null || true

# --- 解决 OpenWrt 25.12 netifd 自动抹除 tailscale0 虚拟网卡 IPv4 地址的 Bug ---
uci set network.tailscale=interface
uci set network.tailscale.proto='none'
uci set network.tailscale.device='tailscale0'

# --- 预设旁路由网络防环路与双栈基础（网关指向 iKuai 10.0.0.1，关闭 LAN DHCP） ---
uci set network.lan.gateway='10.0.0.1'
uci add_list network.lan.dns='223.5.5.5'
uci set dhcp.lan.ignore='1'

# --- 开启 LAN 区域 IP 动态伪装（保证旁路由NAT及 Tailscale 访问内网 10.0.0.x 正常回包） ---
uci set firewall.@zone[0].masq='1'
uci set net.ipv4.ip_forward=1

# --- 首次开机自动禁用非主力科学插件与 ZeroTier 自启（避免端口冲突与内存占用） ---
uci set zerotier.global.enabled='0'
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

# 2. 原生注入全简体中文【VPN -> ZeroTier】LuCI 网页管理界面（零第三方依赖，永不报错）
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
