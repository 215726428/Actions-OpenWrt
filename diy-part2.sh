#!/bin/bash
# 1. 设置默认后台管理 IP（默认 192.168.1.1）
sed -i 's/192.168.1.1/192.168.1.1/g' package/base-files/files/bin/config_generate

# 2. 替换新版 Golang，确保所有代理插件及最新 Core 顺利编译
rm -rf feeds/packages/lang/golang
git clone https://github.com -b 23.x feeds/packages/lang/golang

# 3. 解决后期 opkg 安装官方 kmod 内核模块时“内核版本/哈希不一致”报错的问题
mkdir -p files/etc
cat << 'EOF' > files/etc/opkg.conf
dest root /
dest ram /tmp
lists_dir ext /var/opkg-lists
option overlay_root /overlay
option check_signature
arch all 1
arch noarch 1
arch x86_64 10
EOF
