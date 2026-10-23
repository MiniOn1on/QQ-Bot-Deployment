#!/usr/bin/env bash
# 参考命令：网络已存在时不要重复创建。
set -e
sudo mkdir -p /opt/qqbot/astrbot/data
sudo mkdir -p /opt/qqbot/napcat/qq
sudo mkdir -p /opt/qqbot/napcat/config
sudo mkdir -p /opt/qqbot/napcat/plugins
if ! sudo docker network inspect qqbot-net >/dev/null 2>&1; then
  sudo docker network create qqbot-net
else
  echo "Docker 网络 qqbot-net 已存在，跳过创建。"
fi
