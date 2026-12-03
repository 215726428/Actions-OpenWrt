#!/bin/bash
# 添加 kenzok8 综合插件源及核心依赖源（含 PassWall、SSR+、OpenClash、HomeProxy、MosDNS、KMS、家长控制等）
sed -i '$a src-git smpackage https://github.com' feeds.conf.default
sed -i '$a src-git small https://github.com' feeds.conf.default

# 添加 Nikki (Mihomo) 与 Momo (sing-box) 官方源
sed -i '$a src-git nikki https://github.com' feeds.conf.default
sed -i '$a src-git momo https://github.com' feeds.conf.default
