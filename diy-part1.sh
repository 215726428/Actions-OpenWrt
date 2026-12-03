#!/bin/bash
U="https://github.com"
echo "src-git smpackage $U/kenzok8/small-package" >> feeds.conf.default
echo "src-git small $U/kenzok8/small" >> feeds.conf.default
echo "src-git nikki $U/nikkinikki-org/OpenWrt-nikki.git;main" >> feeds.conf.default
echo "src-git momo $U/nikkinikki-org/OpenWrt-momo.git;main" >> feeds.conf.default
