#!/bin/bash
sed -i 's/192.168.1.1/10.0.0.2/g' package/base-files/files/bin/config_generate
rm -rf feeds/packages/net/sing-box
./scripts/feeds install -a -f -p kenzo
./scripts/feeds install -a -f -p momo
./scripts/feeds install -a -f -p helloworld
