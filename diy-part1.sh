#!/bin/bash
#=================================================
# Description: OpenWrt 25.12 DIY script part 1 (Clean & Fast Feeds)
# Author: Luckychen
#=================================================

# 1. 清理冲突或不需要的旧源条目（彻底移除 helloworld / istore / nas 等冗余源）
for feed in helloworld kenzo small momo nikki oaf istore nas nas_luci; do
    sed -i "/$feed/d" feeds.conf.default
done

# 2. 添加纯净核心第三方软件源（零 SSR-Plus / 3proxy，零 iStore 拖慢）
echo 'src-git kenzo https://github.com/kenzok8/openwrt-packages' >> feeds.conf.default
echo 'src-git small https://github.com/kenzok8/small' >> feeds.conf.default
echo 'src-git momo https://github.com/nikkinikki-org/OpenWrt-momo.git;main' >> feeds.conf.default
echo 'src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki.git;main' >> feeds.conf.default
echo 'src-git oaf https://github.com/destan19/OpenAppFilter.git' >> feeds.conf.default
