#!/bin/bash
#=================================================
# Description: OpenWrt 25.12 DIY script part 1 (Before Update feeds)
# Author: Luckychen
#=================================================

# 1. 清理可能冲突的旧源条目（彻底移除 helloworld / ssr-plus 源）
sed -i '/helloworld/d' feeds.conf.default
sed -i '/kenzo/d' feeds.conf.default
sed -i '/small/d' feeds.conf.default
sed -i '/momo/d' feeds.conf.default
sed -i '/nikki/d' feeds.conf.default
sed -i '/oaf/d' feeds.conf.default
sed -i '/istore/d' feeds.conf.default

# 2. 添加核心第三方软件源（无 SSR-Plus / 3proxy）
echo 'src-git kenzo https://github.com/kenzok8/openwrt-packages' >> feeds.conf.default
echo 'src-git small https://github.com/kenzok8/small' >> feeds.conf.default
echo 'src-git momo https://github.com/nikkinikki-org/OpenWrt-momo.git;main' >> feeds.conf.default
echo 'src-git nikki https://github.com/nikkinikki-org/OpenWrt-nikki.git;main' >> feeds.conf.default
echo 'src-git oaf https://github.com/destan19/OpenAppFilter.git' >> feeds.conf.default
echo 'src-git istore https://github.com/linkease/istore;main' >> feeds.conf.default
