#!/usr/bin/env bash
# 仅在不存在同名容器时使用；不要对现有容器重复执行。
set -e
if sudo docker container inspect astrbot >/dev/null 2>&1; then
  echo "容器 astrbot 已存在，请先检查：sudo docker ps -a --filter name=astrbot"
  exit 1
fi
sudo docker run -d \
  --name astrbot \
  --restart unless-stopped \
  --network qqbot-net \
  --network-alias astrbot \
  -p 127.0.0.1:6185:6185 \
  -p 127.0.0.1:6199:6199 \
  -v /opt/qqbot/astrbot/data:/AstrBot/data \
  m.daocloud.io/docker.io/soulter/astrbot:latest
