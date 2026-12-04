#!/bin/bash
sed -i 's/192.168.1.1/192.168.1.1/g' package/base-files/files/bin/config_generate
rm -rf feeds/packages/lang/golang
U="https://github.com"
git clone $U/sbwml/packages_lang_golang -b 26.x feeds/packages/lang/golang || git clone $U/sbwml/packages_lang_golang -b 25.x feeds/packages/lang/golang || git clone $U/sbwml/packages_lang_golang -b 24.x feeds/packages/lang/golang

# 彻底删除报错的 geoview 与 hysteria，解除依赖并重建索引
rm -rf feeds/smpackage/geoview package/feeds/smpackage/geoview
rm -rf feeds/smpackage/hysteria package/feeds/smpackage/hysteria
sed -i 's/+hysteria//g' feeds/smpackage/*/Makefile package/feeds/smpackage/*/Makefile
./scripts/feeds update -i
