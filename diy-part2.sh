#!/bin/bash
sed -i 's/192.168.1.1/192.168.1.1/g' package/base-files/files/bin/config_generate
rm -rf feeds/packages/lang/golang
git clone https://github.com -b 23.x feeds/packages/lang/golang
