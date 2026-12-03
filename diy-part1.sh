#!/bin/bash
sed -i '$a src-git smpackage https://github.com' feeds.conf.default
sed -i '$a src-git small https://github.com' feeds.conf.default
sed -i '$a src-git nikki https://github.com' feeds.conf.default
sed -i '$a src-git momo https://github.com' feeds.conf.default
