#!/usr/bin/env bash
# 参考命令：执行前请检查服务器现状。
set -e
sudo apt update
sudo apt install -y docker.io docker-compose-plugin
sudo systemctl enable --now docker
docker --version
docker compose version
