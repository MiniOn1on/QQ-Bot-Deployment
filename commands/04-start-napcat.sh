#!/usr/bin/env bash
# 仅在不存在同名容器时使用；不要对现有容器重复执行。
set -e
if sudo docker container inspect napcat >/dev/null 2>&1; then
  echo "容器 napcat 已存在，请先检查：sudo docker ps -a --filter name=napcat"
  exit 1
fi
sudo docker run -d \
  --name napcat \
  --restart unless-stopped \
  --network qqbot-net \
  -p 127.0.0.1:6099:6099 \
  -p 127.0.0.1:3001:3001 \
  -v /opt/qqbot/napcat/qq:/app/.config/QQ \
  -v /opt/qqbot/napcat/config:/app/napcat/config \
  -v /opt/qqbot/napcat/plugins:/app/napcat/plugins \
  docker.m.daocloud.io/mlikiowa/napcat-docker:latest
