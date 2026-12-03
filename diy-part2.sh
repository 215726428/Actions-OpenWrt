#!/bin/bash
sed -i 's/192.168.1.1/192.168.1.1/g' package/base-files/files/bin/config_generate
rm -rf feeds/packages/lang/golang
U="https://github.com"
git clone $U/sbwml/packages_lang_golang -b 23.x feeds/packages/lang/golang

# 删除导致编译报错的 geoview 软件包
rm -rf feeds/smpackage/geoview
rm -rf package/feeds/smpackage/geoview
