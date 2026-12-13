#!/bin/bash
#=================================================
# Description: OpenWrt 25.12 DIY script part 1 (Before Update feeds)
# Author: Luckychen
#=================================================

# 1. 清理可能冲突的旧源条目（彻底移除 helloworld / ssr-plus 源及重复源）
for feed in helloworld kenzo small momo nikki oaf istore nas nas_luci; do
    sed -i "/$feed/d" feeds.conf.default
done

# 2. 添加核心第三方软件源（无 SSR-Plus / 3proxy，完整引入 iStore 与 DiskMan 依赖源）
echo 'src-git kenzo https://github.com/kenzok8/openwrt-packages' >> feeds.conf.default
echo 'src-git small https://github.com/kenzok8/small' >> feeds.conf.default
echo 'src-git momo https://github.com/nikkinikki-org/OpenWrt-momo.git;main' >> feeds.conf.default
echo 'src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki.git;main' >> feeds.conf.default
echo 'src-git oaf https://github.com/destan19/OpenAppFilter.git' >> feeds.conf.default
echo 'src-git istore https://github.com/linkease/istore;main' >> feeds.conf.default
echo 'src-git nas https://github.com/linkease/nas-packages.git;master' >> feeds.conf.default
echo 'src-git nas_luci https://github.com/linkease/nas-packages-luci.git;main' >> feeds.conf.default
