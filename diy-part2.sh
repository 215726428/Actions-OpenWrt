#!/bin/bash
#=================================================
# Description: OpenWrt 25.12 DIY script part 2 (Top-Menu Material/Design + Argon 3.0 + Pure Chinese, By Luckychen)
# Author: Luckychen
#=================================================

# 1. 默认 IP 与主机名
sed -i 's/192.168.1.1/10.0.0.2/g' package/base-files/files/bin/config_generate
sed -i 's/OpenWrt/OpenWrt_CCL/g' package/base-files/files/bin/config_generate

# 1.1 编译期源码级写入 By Luckychen 签名（同时覆盖版本栏、os-release 与 SSH 横幅）
sed -i 's/^VERSION_DIST:=.*/VERSION_DIST:=OpenWrt By Luckychen/g' include/version.mk
sed -i 's/DISTRIB_DESCRIPTION=.*/DISTRIB_DESCRIPTION="OpenWrt 25.12 Custom By Luckychen"/g' package/base-files/files/etc/openwrt_release 2>/dev/null || true
if [ -f package/base-files/files/etc/banner ]; then
    echo " Custom Firmware By Luckychen (OpenWrt 25.12 x86_64)" >> package/base-files/files/etc/banner
fi

# 2. 替换最新 Argon 3.0 主题（彻底移除旧版 argon-config），并确保顶部菜单主题 Design & Material 存在
rm -rf feeds/luci/themes/luci-theme-argon
rm -rf feeds/kenzo/luci-theme-argon
rm -rf feeds/kenzo/luci-app-argon-config
rm -rf feeds/small/luci-app-argon-config
rm -rf package/luci-theme-argon
rm -rf package/luci-app-argon-config
git clone --depth=1 https://github.com/jerrykuku/luci-theme-argon.git package/luci-theme-argon
rm -rf package/luci-theme-argon/luci-app-argon-config

# 确保现代扁平顶部菜单主题 luci-theme-design 存在（保留 kenzo 源版本或从官方仓库克隆）
if [ ! -d "feeds/kenzo/luci-theme-design" ] && [ ! -d "package/luci-theme-design" ]; then
    git clone --depth=1 https://github.com/0x676e67/luci-theme-design.git package/luci-theme-design 2>/dev/null || true
fi

# 编译期直接写入所有主题（Material / Design / Argon 3.0 / Bootstrap）页脚签名
for footer in $(find package/ feeds/luci/ feeds/kenzo/ -name "footer.ut" -o -name "footer.htm" 2>/dev/null); do
    if ! grep -q "By Luckychen" "$footer"; then
        sed -i 's|Powered by|Custom Firmware By Luckychen \| Powered by|g' "$footer" 2>/dev/null || true
    fi
done

# 3. 彻底清理 SSR-Plus、3proxy 及不需要的 iStore/DiskMan（消除前端渲染拖慢与多余体积）
rm -rf feeds/kenzo/luci-app-ssr-plus feeds/small/luci-app-ssr-plus
rm -rf feeds/kenzo/3proxy feeds/small/3proxy package/network/services/3proxy
rm -rf feeds/kenzo/luci-app-store feeds/kenzo/quickstart feeds/kenzo/luci-lib-taskd feeds/kenzo/taskd feeds/kenzo/luci-app-diskman

# 4. 确保 Lucky 全能反代与 DDNS 存在
if [ ! -d "feeds/kenzo/luci-app-lucky" ] && [ ! -d "feeds/kenzo/lucky" ]; then
    git clone --depth=1 https://github.com/gdy666/luci-app-lucky.git package/luci-app-lucky
fi

# 5. 核心排雷：锁定 small 源 sing-box (1.15.0_alpha18)，彻底清除旧版与 libcronet/NAIVE_OUTBOUND
mkdir -p /tmp/singbox_keep
if [ -d "feeds/small/sing-box" ]; then
    cp -rf feeds/small/sing-box/* /tmp/singbox_keep/
else
    echo "ERROR: feeds/small/sing-box 不存在！" && exit 1
fi

find feeds/ package/ -maxdepth 4 -type d -name "sing-box" -exec rm -rf {} + 2>/dev/null || true
mkdir -p feeds/packages/net/sing-box
cp -rf /tmp/singbox_keep/* feeds/packages/net/sing-box/
rm -rf /tmp/singbox_keep

sed -i '/libcronet/d' feeds/packages/net/sing-box/Makefile
sed -i '/NAIVE_OUTBOUND/d' feeds/packages/net/sing-box/Makefile
sed -i 's/+libcronet//g; s/with_cronet//g; s/with_naive_outbound//g; s/default y if PACKAGE_sing-box-full/default n/g' feeds/packages/net/sing-box/Makefile

# 5.6 原生注入全中文「系统 -> 关机」与「系统 -> 定时重启」面板
rm -rf feeds/kenzo/luci-app-poweroff* feeds/small/luci-app-poweroff* package/luci-app-poweroff*
rm -rf feeds/kenzo/luci-app-autoreboot* feeds/small/luci-app-autoreboot* package/luci-app-autoreboot*

# 5.6.1 系统关机面板 (luci-app-poweroff-custom)
mkdir -p package/luci-app-poweroff-custom/luasrc/controller
mkdir -p package/luci-app-poweroff-custom/luasrc/view/poweroff

cat << 'EOF' > package/luci-app-poweroff-custom/Makefile
include $(TOPDIR)/rules.mk

LUCI_TITLE:=LuCI support for System Poweroff Button (Chinese)
LUCI_DEPENDS:=+luci-compat
PKG_VERSION:=1.0
PKG_RELEASE:=1

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
EOF

cat << 'EOF' > package/luci-app-poweroff-custom/luasrc/controller/poweroff.lua
module("luci.controller.poweroff", package.seeall)

function index()
	entry({"admin", "system", "poweroff"}, template("poweroff/poweroff"), _("关机"), 92).dependent = true
	entry({"admin", "system", "poweroff", "exec"}, call("act_poweroff")).leaf = true
end

function act_poweroff()
	luci.http.prepare_content("application/json")
	luci.http.write_json({ ok = true })
	luci.sys.call("(sleep 1; /sbin/poweroff) >/dev/null 2>&1 &")
end
EOF

cat << 'EOF' > package/luci-app-poweroff-custom/luasrc/view/poweroff/poweroff.htm
<%+header%>
<h2 name="content"><%:系统关机%></h2>
<div class="cbi-map-descr"><%:点击下方按钮将安全关闭 OpenWrt 系统电源（关闭后需在 ESXi 管理界面手动开启虚拟机）。%></div>
<fieldset class="cbi-section">
	<p id="poweroff_msg" style="font-size:14px; color:#b91c1c; font-weight:bold;"></p>
	<input type="button" class="btn cbi-button cbi-button-reset" value="立即关闭系统电源" onclick="doPoweroff()" />
</fieldset>
<script type="text/javascript">//<![CDATA[
function doPoweroff() {
	if (confirm('确定要立即关闭 OpenWrt 系统电源吗？')) {
		document.getElementById('poweroff_msg').textContent = '正在执行安全关机指令，请稍候...';
		XHR.get('<%=url([[admin]], [[system]], [[poweroff]], [[exec]])%>', null, function() {});
	}
}
//]]></script>
<%+footer%>
EOF

# 5.6.2 系统定时重启面板 (luci-app-autoreboot-custom)
mkdir -p package/luci-app-autoreboot-custom/luasrc/controller
mkdir -p package/luci-app-autoreboot-custom/luasrc/model/cbi/autoreboot
mkdir -p package/luci-app-autoreboot-custom/root/etc/config
mkdir -p package/luci-app-autoreboot-custom/root/etc/init.d

cat << 'EOF' > package/luci-app-autoreboot-custom/Makefile
include $(TOPDIR)/rules.mk

LUCI_TITLE:=LuCI support for Scheduled AutoReboot (Chinese)
LUCI_DEPENDS:=+luci-compat
PKG_VERSION:=1.0
PKG_RELEASE:=1

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
EOF

cat << 'EOF' > package/luci-app-autoreboot-custom/root/etc/config/autoreboot
config autoreboot 'settings'
	option enable '0'
	option week '7'
	option hour '4'
	option minute '0'
EOF

cat << 'EOF' > package/luci-app-autoreboot-custom/root/etc/init.d/autoreboot
#!/bin/sh /etc/rc.common

START=98
STOP=10

start() {
	config_load autoreboot
	local enable week hour minute
	config_get_bool enable settings enable 0
	config_get week settings week "7"
	config_get hour settings hour "4"
	config_get minute settings minute "0"

	mkdir -p /etc/crontabs
	touch /etc/crontabs/root
	sed -i '/# LUCKYCHEN_AUTOREBOOT/d' /etc/crontabs/root

	if [ "$enable" -eq 1 ]; then
		local cron_w="*"
		[ "$week" != "0" ] && cron_w="$week"
		echo "$minute $hour * * $cron_w sleep 5 && touch /etc/banner && reboot # LUCKYCHEN_AUTOREBOOT" >> /etc/crontabs/root
	fi

	/etc/init.d/cron restart >/dev/null 2>&1 || true
}

stop() {
	if [ -f /etc/crontabs/root ]; then
		sed -i '/# LUCKYCHEN_AUTOREBOOT/d' /etc/crontabs/root
		/etc/init.d/cron restart >/dev/null 2>&1 || true
	fi
}

restart() {
	start
}
EOF
chmod +x package/luci-app-autoreboot-custom/root/etc/init.d/autoreboot

cat << 'EOF' > package/luci-app-autoreboot-custom/luasrc/controller/autoreboot.lua
module("luci.controller.autoreboot", package.seeall)

function index()
	entry({"admin", "system", "autoreboot"}, cbi("autoreboot/settings"), _("定时重启"), 88).dependent = true
end
EOF

cat << 'EOF' > package/luci-app-autoreboot-custom/luasrc/model/cbi/autoreboot/settings.lua
m = Map("autoreboot", translate("定时重启"), translate("设置系统自动定时重启计划（默认禁用，按需勾选启用并保存）。"))

s = m:section(NamedSection, "settings", "autoreboot", translate("计划任务设置"))
s.addremove = false

o = s:option(Flag, "enable", translate("启用定时重启"))
o.rmempty = false
o.default = 0

o = s:option(ListValue, "week", translate("执行周期"))
o:value("0", translate("每天"))
o:value("1", translate("每周一"))
o:value("2", translate("每周二"))
o:value("3", translate("每周三"))
o:value("4", translate("每周四"))
o:value("5", translate("每周五"))
o:value("6", translate("每周六"))
o:value("7", translate("每周日"))
o.default = "7"

o = s:option(Value, "hour", translate("小时 (0-23)"))
o.datatype = "range(0,23)"
o.default = "4"

o = s:option(Value, "minute", translate("分钟 (0-59)"))
o.datatype = "range(0,59)"
o.default = "0"

function m.on_commit(self)
	luci.sys.call("/etc/init.d/autoreboot restart >/dev/null 2>&1 &")
end

return m
EOF

# 6. 原生注入全中文 VPN -> ZeroTier 控制面板
rm -rf feeds/kenzo/luci-app-zerotier* feeds/small/luci-app-zerotier* package/luci-app-zerotier*

mkdir -p package/luci-app-zerotier-custom/luasrc/controller
mkdir -p package/luci-app-zerotier-custom/luasrc/model/cbi/zerotier
mkdir -p package/luci-app-zerotier-custom/luasrc/view/zerotier

cat << 'EOF' > package/luci-app-zerotier-custom/Makefile
include $(TOPDIR)/rules.mk

LUCI_TITLE:=LuCI support for ZeroTier (Chinese)
LUCI_DEPENDS:=+zerotier +luci-compat
PKG_VERSION:=1.1
PKG_RELEASE:=1

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
EOF

cat << 'EOF' > package/luci-app-zerotier-custom/luasrc/controller/zerotier.lua
module("luci.controller.zerotier", package.seeall)

function index()
	if not nixio.fs.access("/etc/config/zerotier") then
		return
	end
	entry({"admin", "vpn"}, firstchild(), _("VPN"), 45).dependent = false
	entry({"admin", "vpn", "zerotier"}, cbi("zerotier/settings"), _("ZeroTier"), 90).dependent = true
	entry({"admin", "vpn", "zerotier", "status"}, call("act_status")).leaf = true
end

function act_status()
	local e = {}
	e.running = luci.sys.call("pgrep zerotier-one >/dev/null") == 0
	luci.http.prepare_content("application/json")
	luci.http.write_json(e)
end
EOF

cat << 'EOF' > package/luci-app-zerotier-custom/luasrc/model/cbi/zerotier/settings.lua
m = Map("zerotier", translate("ZeroTier 异地组网"), translate("基于 P2P 的虚拟局域网组网工具（默认禁用，按需勾选启用）。"))
m:section(SimpleSection).template = "zerotier/zerotier_status"

s = m:section(NamedSection, "sample_config", "zerotier", translate("基本设置"))
s.addremove = false

o = s:option(Flag, "enabled", translate("启用 ZeroTier"))
o.rmempty = false

o = s:option(DynamicList, "join", translate("ZeroTier 网络 ID"))
o.datatype = "and(hexstring,rangelength(16,16))"

o = s:option(Flag, "nat", translate("自动允许客户端 NAT"))
o.description = translate("允许远程 ZeroTier 客户端通过本机访问内网子网（10.0.0.0/24）。")
o.default = 0

function m.on_commit(self)
	luci.sys.call("/etc/init.d/zerotier restart >/dev/null 2>&1 &")
end

return m
EOF

cat << 'EOF' > package/luci-app-zerotier-custom/luasrc/view/zerotier/zerotier_status.htm
<script type="text/javascript">//<![CDATA[
XHR.poll(3, '<%=url([[admin]], [[vpn]], [[zerotier]], [[status]])%>', null,
	function(x, data) {
		var tb = document.getElementById('zerotier_status');
		if (data && tb) {
			if (data.running) {
				tb.innerHTML = '<em style="color:green"><b>ZeroTier 运行中</b></em>';
			} else {
				tb.innerHTML = '<em style="color:red"><b>ZeroTier 未运行</b></em>';
			}
		}
	}
);
//]]></script>
<fieldset class="cbi-section">
	<p id="zerotier_status">
		<em><%:正在获取运行状态...%></em>
	</p>
</fieldset>
EOF

# 6.5 原生注入全中文 VPN -> Tailscale 启停开关与网页授权绑定面板
rm -rf feeds/kenzo/luci-app-tailscale* feeds/small/luci-app-tailscale* package/luci-app-tailscale*

mkdir -p package/luci-app-tailscale-custom/luasrc/controller
mkdir -p package/luci-app-tailscale-custom/luasrc/model/cbi/tailscale
mkdir -p package/luci-app-tailscale-custom/luasrc/view/tailscale
mkdir -p package/luci-app-tailscale-custom/root/etc/config
mkdir -p package/luci-app-tailscale-custom/root/etc/init.d

cat << 'EOF' > package/luci-app-tailscale-custom/Makefile
include $(TOPDIR)/rules.mk

LUCI_TITLE:=LuCI support for Tailscale & Headscale Toggle Control (Chinese)
LUCI_DEPENDS:=+tailscale +luci-compat
PKG_VERSION:=1.5
PKG_RELEASE:=1

include $(TOPDIR)/feeds/luci/luci.mk

# call BuildPackage - OpenWrt buildroot signature
EOF

cat << 'EOF' > package/luci-app-tailscale-custom/root/etc/config/tailscale_ui
config tailscale 'settings'
	option enabled '1'
	option port '41641'
	option login_server ''
	option authkey ''
	option accept_routes '0'
	option exit_node '1'
	option subnet_routes '10.0.0.0/24'
	option extra_flags ''
EOF

cat << 'EOF' > package/luci-app-tailscale-custom/root/etc/init.d/tailscale-helper
#!/bin/sh /etc/rc.common

START=99
STOP=10

start() {
	config_load tailscale_ui
	local enabled port login_server authkey accept_routes exit_node subnet_routes extra_flags
	config_get_bool enabled settings enabled 1
	config_get port settings port "41641"
	config_get login_server settings login_server ""
	config_get authkey settings authkey ""
	config_get_bool accept_routes settings accept_routes 0
	config_get_bool exit_node settings exit_node 1
	config_get subnet_routes settings subnet_routes "10.0.0.0/24"
	config_get extra_flags settings extra_flags ""

	rm -f /tmp/tailscale_up.log /tmp/tailscale_auth_url

	if [ "$enabled" -eq 0 ]; then
		/usr/sbin/tailscale down >/dev/null 2>&1
		/etc/init.d/tailscale stop >/dev/null 2>&1
		/etc/init.d/tailscale disable >/dev/null 2>&1
		return 0
	fi

	if [ -n "$port" ] && uci -q get tailscale.settings >/dev/null 2>&1; then
		uci set tailscale.settings.port="$port"
		uci commit tailscale
	fi

	/etc/init.d/tailscale enable >/dev/null 2>&1
	if ! pgrep tailscaled >/dev/null 2>&1; then
		/etc/init.d/tailscale start >/dev/null 2>&1
		sleep 2
	fi

	local args="--reset"
	[ -n "$login_server" ] && args="$args --login-server=$login_server"
	[ -n "$authkey" ] && args="$args --authkey=$authkey"
	[ "$accept_routes" -eq 1 ] && args="$args --accept-routes"
	[ "$exit_node" -eq 1 ] && args="$args --advertise-exit-node"
	[ -n "$subnet_routes" ] && args="$args --advertise-routes=$subnet_routes"
	[ -n "$extra_flags" ] && args="$args $extra_flags"

	/usr/sbin/tailscale up $args >/tmp/tailscale_up.log 2>&1 &
}

stop() {
	rm -f /tmp/tailscale_up.log /tmp/tailscale_auth_url
	/usr/sbin/tailscale down >/dev/null 2>&1
	/etc/init.d/tailscale stop >/dev/null 2>&1
}

restart() {
	start
}
EOF
chmod +x package/luci-app-tailscale-custom/root/etc/init.d/tailscale-helper

cat << 'EOF' > package/luci-app-tailscale-custom/luasrc/controller/tailscale.lua
module("luci.controller.tailscale", package.seeall)

function index()
	entry({"admin", "vpn"}, firstchild(), _("VPN"), 45).dependent = false
	entry({"admin", "vpn", "tailscale"}, cbi("tailscale/settings"), _("Tailscale"), 85).dependent = true
	entry({"admin", "vpn", "tailscale", "status"}, call("act_status")).leaf = true
	entry({"admin", "vpn", "tailscale", "logout"}, call("act_logout")).leaf = true
	entry({"admin", "vpn", "tailscale", "reauth"}, call("act_reauth")).leaf = true
end

function act_status()
	local e = {}
	e.running = luci.sys.call("pgrep tailscaled >/dev/null") == 0
	if not e.running then
		e.backend = "Stopped"
		e.auth_url = ""
		e.ts_ip = ""
		luci.http.prepare_content("application/json")
		luci.http.write_json(e)
		return
	end

	local status_out = luci.sys.exec("timeout 1 tailscale status --json 2>/dev/null")
	local backend = status_out:match('"BackendState"%s*:%s*"([^"]+)"') or "Starting"
	local auth_url = status_out:match('"AuthURL"%s*:%s*"([^"]+)"') or ""

	if auth_url == "" and nixio.fs.access("/tmp/tailscale_up.log") then
		local log_txt = nixio.fs.readfile("/tmp/tailscale_up.log") or ""
		auth_url = log_txt:match("(https://[^%s\"']+)") or ""
	end

	local ts_ip = luci.sys.exec("timeout 1 tailscale ip -4 2>/dev/null"):gsub("%s+", "")
	e.backend = backend
	e.auth_url = auth_url
	e.ts_ip = ts_ip
	luci.http.prepare_content("application/json")
	luci.http.write_json(e)
end

function act_logout()
	luci.sys.call("timeout 2 tailscale logout >/dev/null 2>&1; rm -f /tmp/tailscale_up.log")
	luci.http.prepare_content("application/json")
	luci.http.write_json({ ok = true })
end

function act_reauth()
	luci.sys.call("/etc/init.d/tailscale-helper restart >/dev/null 2>&1 &")
	luci.http.prepare_content("application/json")
	luci.http.write_json({ ok = true })
end
EOF

cat << 'EOF' > package/luci-app-tailscale-custom/luasrc/model/cbi/tailscale/settings.lua
m = Map("tailscale_ui", translate("Tailscale / Headscale 组网中心"), translate("纯网页可视化控制：勾选启用并保存后，下方状态栏会自动弹出官网/Headscale 绑定链接，全程无需命令行。"))
m:section(SimpleSection).template = "tailscale/tailscale_status"

s = m:section(NamedSection, "settings", "tailscale", translate("开关与核心参数"))
s.addremove = false

o = s:option(Flag, "enabled", translate("启用 Tailscale 开关"))
o.description = translate("勾选并点击「保存并应用」立即启动并生成绑定链接；取消勾选则立即下线并停止后台进程。")
o.rmempty = false
o.default = 1

o = s:option(Value, "port", translate("UDP 监听端口"))
o.description = translate("与主路由 iKuai UDP 端口映射保持一致（默认 41641，利于公网直连打洞）。")
o.datatype = "port"
o.default = "41641"

o = s:option(Value, "login_server", translate("Headscale 私有服务器地址"))
o.description = translate("可选。填写自建 Headscale 完整 URL（例如 https://hs.yourdomain.com），留空则连接官方 Tailscale 服务器。")
o.placeholder = "https://headscale.example.com"
o.optional = true

o = s:option(Value, "authkey", translate("预授权密钥 (AuthKey)"))
o.description = translate("可选。若留空，启用后上方会自动弹出网页绑定按钮；若填写 tskey-auth-xxx 则免跳转自动绑定。")
o.password = true
o.optional = true

o = s:option(Flag, "exit_node", translate("作为出口节点 (Exit Node)"))
o.description = translate("允许外网设备通过本旁路由全流量出口访问家庭网络与科学网络。")
o.default = 1

o = s:option(Value, "subnet_routes", translate("广播子网路由 (Subnet Routes)"))
o.description = translate("允许远程设备访问局域网内其他设备（如 iKuai、ESXi、Alpine），留空则不广播。")
o.default = "10.0.0.0/24"

o = s:option(Flag, "accept_routes", translate("接受对端路由 (Accept Routes)"))
o.description = translate("作为旁路由网关时建议保持关闭，避免多节点路由表冲突。")
o.default = 0

o = s:option(Value, "extra_flags", translate("附加启动参数"))
o.description = translate("可选高级参数（例如 --snat-subnet-routes=false），通常留空即可。")
o.optional = true

function m.on_commit(self)
	luci.sys.call("/etc/init.d/tailscale-helper restart >/dev/null 2>&1 &")
end

return m
EOF

cat << 'EOF' > package/luci-app-tailscale-custom/luasrc/view/tailscale/tailscale_status.htm
<script type="text/javascript">//<![CDATA[
XHR.poll(2, '<%=url([[admin]], [[vpn]], [[tailscale]], [[status]])%>', null,
	function(x, data) {
		var tb = document.getElementById('tailscale_status');
		var authBox = document.getElementById('tailscale_auth_box');
		var authBtn = document.getElementById('tailscale_auth_btn');
		var authTxt = document.getElementById('tailscale_auth_txt');
		if (!data || !tb) return;

		if (data.running && data.backend === 'Running') {
			tb.innerHTML = '<em style="color:green"><b>● Tailscale 已连接运行中</b></em>' +
				(data.ts_ip ? ' &nbsp;|&nbsp; 虚拟内网 IP: <b style="color:#0066cc">' + data.ts_ip + '</b>' : '');
			if (authBox) authBox.style.display = 'none';
		} else if (data.running && data.auth_url) {
			tb.innerHTML = '<em style="color:#d97706"><b>● 等待账号授权绑定（请点击下方蓝色按钮完成登录）</b></em>';
			if (authBox && authBtn && authTxt) {
				authBox.style.display = 'block';
				authBtn.href = data.auth_url;
				authTxt.textContent = data.auth_url;
			}
		} else if (data.running) {
			tb.innerHTML = '<em style="color:#d97706"><b>● 正在连接控制服务器生成绑定链接，请稍候... (' + data.backend + ')</b></em>';
			if (authBox) authBox.style.display = 'none';
		} else {
			tb.innerHTML = '<em style="color:red"><b>● Tailscale 已关闭 (未运行)</b></em>';
			if (authBox) authBox.style.display = 'none';
		}
	}
);
function tsReauth() {
	XHR.get('<%=url([[admin]], [[vpn]], [[tailscale]], [[reauth]])%>', null, function() {
		alert('已触发重新获取绑定链接，请等待 2~3 秒查看上方提示。');
	});
}
function tsLogout() {
	if (confirm('确定要注销当前账号/节点绑定吗？注销后可重新点击绑定链接登录。')) {
		XHR.get('<%=url([[admin]], [[vpn]], [[tailscale]], [[logout]])%>', null, function() {
			alert('已发送注销指令，正在刷新状态...');
		});
	}
}
//]]></script>
<fieldset class="cbi-section">
	<p id="tailscale_status" style="font-size:14px;">
		<em><%:正在获取 Tailscale 运行状态...%></em>
	</p>
	<div id="tailscale_auth_box" style="display:none; margin:12px 0; padding:12px; background:#eff6ff; border:1px solid #93c5fd; border-radius:6px;">
		<p style="margin:0 0 8px 0; color:#1e3a8a; font-weight:bold;">检测到设备尚未绑定账号，请直接点击下方按钮在浏览器中完成授权：</p>
		<a id="tailscale_auth_btn" href="#" target="_blank" class="btn cbi-button cbi-button-apply" style="text-decoration:none; font-weight:bold;">前往 Tailscale / Headscale 网页授权绑定</a>
		<p style="margin:8px 0 0 0; font-size:12px; color:#4b5563; word-break:break-all;">授权地址：<span id="tailscale_auth_txt"></span></p>
	</div>
	<p style="margin-top:10px;">
		<input type="button" class="btn cbi-button cbi-button-action" value="刷新 / 获取绑定链接" onclick="tsReauth()" />
		&nbsp;
		<input type="button" class="btn cbi-button cbi-button-reset" value="注销当前账号绑定" onclick="tsLogout()" />
	</p>
</fieldset>
EOF

# 7. 出厂首次启动固化脚本（99-luckychen-init）
mkdir -p package/base-files/files/etc/uci-defaults
cat << 'EOF' > package/base-files/files/etc/uci-defaults/99-luckychen-init
#!/bin/sh

# 7.1 精准注册并锁定简体中文 zh-cn、默认顶部菜单主题 Material（可在后台随时切换 Design / Argon / Bootstrap）与上海时区
uci set luci.languages.zh_cn='简体中文 (Chinese Simplified)'
uci set luci.main.lang='zh_cn'
uci set luci.main.mediaurlbase='/luci-static/material'
uci set system.@system[0].hostname='OpenWrt_CCL'
uci set system.@system[0].zonename='Asia/Shanghai'
uci set system.@system[0].timezone='CST-8'
uci commit luci
uci commit system

# 7.2 永久写入 By Luckychen 个性化签名（确保状态概览页「固件版本」栏与页脚同时显示）
sed -i 's/DISTRIB_DESCRIPTION=.*/DISTRIB_DESCRIPTION="OpenWrt 25.12 Custom By Luckychen"/g' /etc/openwrt_release 2>/dev/null || true
sed -i 's/PRETTY_NAME=.*/PRETTY_NAME="OpenWrt 25.12 Custom By Luckychen"/g' /etc/os-release 2>/dev/null || true
for footer in $(find /usr/share/ucode /www/luci-static -name "footer.ut" -o -name "footer.htm" 2>/dev/null); do
    if ! grep -q "By Luckychen" "$footer"; then
        sed -i 's|Powered by|Custom Firmware By Luckychen \| Powered by|g' "$footer" 2>/dev/null || true
    fi
done

# 7.3 彻底解除 uhttpd 默认 3 并发限制并开启长连接提速（根治 LuCI “加载视图”慢卡顿）
uci set uhttpd.main.max_requests='200'
uci set uhttpd.main.max_connections='200'
uci set uhttpd.main.script_timeout='60'
uci set uhttpd.main.network_timeout='30'
uci set uhttpd.main.tcp_keepalive='1'
uci set uhttpd.main.http_keepalive='20'
uci commit uhttpd

# 7.4 固化双 IP（10.0.0.2 + 浮动网关 10.0.0.250）及旁路由参数
uci set network.lan.proto='static'
uci set network.lan.ipaddr='10.0.0.2'
uci set network.lan.netmask='255.255.255.0'
uci set network.lan.gateway='10.0.0.1'
uci del network.lan.dns 2>/dev/null
uci add_list network.lan.dns='10.0.0.1'
uci set network.lan.delegate='0'

uci set network.lan_vip=interface
uci set network.lan_vip.proto='static'
uci set network.lan_vip.device='br-lan'
uci set network.lan_vip.ipaddr='10.0.0.250'
uci set network.lan_vip.netmask='255.255.255.0'

uci set network.tailscale=interface
uci set network.tailscale.proto='none'
uci set network.tailscale.device='tailscale0'
uci commit network

# 7.5 关闭 LAN 口 DHCPv4/IPv6 并允许非本地网段 DNS 查询（localservice='0'）
uci set dhcp.lan.ignore='1'
uci set dhcp.lan.dhcpv6='disabled'
uci set dhcp.lan.ra='disabled'
uci set dhcp.@dnsmasq[0].localservice='0'
uci commit dhcp

# 7.6 防火墙开启 LAN 区域动态伪装（masq='1'）并纳管 lan_vip 与 tailscale
uci set firewall.@zone[0].masq='1'
uci set firewall.@zone[0].mtu_fix='1'
uci del firewall.@zone[0].network 2>/dev/null
uci add_list firewall.@zone[0].network='lan'
uci add_list firewall.@zone[0].network='lan_vip'
uci add_list firewall.@zone[0].network='tailscale'
uci commit firewall

# 7.7 清理不存在的第三方远程 apk 源（消除 apk 警告与页面后台检测阻塞）
if [ -f /etc/apk/repositories ]; then
    sed -i '/file:/d' /etc/apk/repositories
    sed -i '/istore\|kenzo\|momo\|nas\|nikki\|oaf\|small/d' /etc/apk/repositories
fi

# 7.8 开启 ttyd 与 tailscale-helper 统一自启；其余科学引擎、ZeroTier 与定时重启出厂默认禁用
if [ -f /etc/init.d/ttyd ]; then
    uci set ttyd.@ttyd[0].interface=''
    uci commit ttyd
    /etc/init.d/ttyd enable
fi

if [ -f /etc/init.d/tailscale-helper ]; then
    /etc/init.d/tailscale-helper enable
fi

for svc in passwall passwall2 homeproxy openclash momo nikki mosdns zerotier lucky autoreboot; do
    if [ -f "/etc/init.d/$svc" ]; then
        /etc/init.d/$svc disable
    fi
done

# 7.9 清理旧版 LuCI 缓存并重建中文翻译索引
rm -rf /tmp/luci-indexcache* /tmp/luci-modulecache/

exit 0
EOF
chmod +x package/base-files/files/etc/uci-defaults/99-luckychen-init

# 8. 刷新 package/ 顶层索引
./scripts/feeds update -i
./scripts/feeds install -a -f

# 9. 编译前自检断言
if grep -rnE "libcronet|NAIVE_OUTBOUND" feeds/packages/net/sing-box/Makefile 2>/dev/null; then
    echo "ERROR: sing-box Makefile 仍残留 libcronet/NAIVE_OUTBOUND 依赖！" && exit 1
fi
if ! grep -q "1\.15\." feeds/packages/net/sing-box/Makefile; then
    echo "ERROR: sing-box 版本不是 1.15.x，会与 homeproxy 冲突！" && exit 1
fi
if [ -f "package/luci-app-tailscale-custom/root/etc/config/tailscale" ]; then
    echo "ERROR: 检测到与官方 tailscale 冲突的 /etc/config/tailscale 文件！" && exit 1
fi
if [ ! -f "package/luci-app-poweroff-custom/Makefile" ] || [ ! -f "package/luci-app-autoreboot-custom/Makefile" ]; then
    echo "ERROR: 自定义 关机/定时重启 LuCI 面板生成不完整！" && exit 1
fi
if [ ! -f "package/luci-app-tailscale-custom/root/etc/config/tailscale_ui" ] || [ ! -f "package/luci-app-zerotier-custom/Makefile" ]; then
    echo "ERROR: 自定义 Tailscale/ZeroTier LuCI 面板生成不完整！" && exit 1
fi
echo "SUCCESS: diy-part2.sh 全部校验通过！"
