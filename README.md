# 阿里云 ECS 部署 AstrBot + NapCatQQ ``（保姆级教程）``

本文整理的是一套使用 **Docker 命令逐个创建容器** 的部署流程。本教程对应的现有环境是通过 Docker 命令管理和部署 AstrBot 和 NapCat 容器。

**重要说明**：本文环境：云端ECS设备，Docker，Linux，云端大模型API，本教程并未采用Docker compose而是逐个Docker命令。

>
> - 本文根据部署记录整理；服务器上的实际镜像标签、容器名、端口和挂载路径可能会随版本变化。
> - 命令中的镜像为当时使用的镜像地址，不保证永久可用。使用前请查看项目官方文档和镜像说明。（附结尾）
> - 如果服务器上已经有同名容器或占用端口，请先检查现状，不要直接重复执行创建命令。
> - 本文不包含 QQ 登录态、真实 API Key、WebUI Token 或其他秘密信息。

**repository结构：**
```qqbot-ecs-deployment-guide/
├── README.md
├── commands/
│   ├── 01-install-docker.sh
│   ├── 02-create-network.sh
│   ├── 03-start-astrbot.sh
│   └── 04-start-napcat.sh
├── config/
│   └── astrbot-onebot.example.json
└── .gitignore
```
## 0. 部署前准备

开始前请确认：

- 已购买并启动阿里云 ECS。
- ECS 安装 Ubuntu 22.04，拥有 sudo 权限。
- 已在阿里云安全组中配置 SSH 入方向规则。
  默认 SSH 端口通常为 TCP 22，请只允许可信来源 IP 访问。
- 已准备一个用于运行机器人的 QQ 账号。
- 已准备可用的大模型 API Key，并了解对应服务的计费方式。
- 本地电脑可以使用 Windows PowerShell 和 SSH。
- 已确认 ECS 有足够的内存、磁盘空间和网络访问能力。

安全注意事项：

- 不要将 SSH 密码、API Key、QQ 登录态或 WebUI Token 提交到 GitHub。
- AstrBot 和 NapCat 的管理端口默认只绑定 ECS 的 127.0.0.1。
- 不要为了方便而将管理面板端口直接开放给公网。
## 1. 部署结构

```text
QQ 用户
   │
   ▼
QQ 客户端登录态（NapCat）
   │ OneBot v11 反向 WebSocket
   ▼
AstrBot ── DeepSeek API（云端模型）
   │
   └── Docker 网络 qqbot-net

本机浏览器 ── SSH 隧道 ── ECS 上仅监听 127.0.0.1 的管理端口
```

本部署调用 DeepSeek 云端 API，并不是在 ECS 上下载、运行完整的本地大模型。

## 2. 已记录的环境

- 系统：Ubuntu 22.04
- 容器运行时：Docker
- 容器网络：`qqbot-net`
- AstrBot 容器：`astrbot`
- NapCat 容器：`napcat`
- AstrBot Web 面板：ECS 本机 `127.0.0.1:6185`
- AstrBot 反向 WebSocket：ECS 本机 `127.0.0.1:6199`
- NapCat WebUI：ECS 本机 `127.0.0.1:6099`
- NapCat 另一个端口：ECS 本机 `127.0.0.1:3001`


## 3. 安装 Docker
先在你的powershell中远程ssh进入ECS中
```
ssh 用户名@你的ECS公网IP
```
再输入密码（不显示是正常现象）

接着安装Docker，部署时使用了 Ubuntu 软件包管理器安装 Docker。可参考以下命令；执行前应确认服务器当前状态，避免重复安装或覆盖已有配置。

```bash
sudo apt update
sudo apt install -y docker.io docker-compose-plugin
sudo systemctl enable --now docker
docker --version
docker compose version
```

说明：安装 `docker-compose-plugin` 不代表本次部署使用了 Compose；本教程的容器创建步骤使用 `docker run`。

## 4. 创建目录和 Docker 网络

部署时使用的主机目录如下：

```bash
sudo mkdir -p /opt/qqbot/astrbot/data
sudo mkdir -p /opt/qqbot/napcat/qq
sudo mkdir -p /opt/qqbot/napcat/config
sudo mkdir -p /opt/qqbot/napcat/plugins
```

创建 Docker 网络前先检查是否已经存在：

```bash
sudo docker network inspect qqbot-net
```

如果网络不存在，再创建Docker网络，便于容器间交互而不向外暴露接口：

```bash
sudo docker network create qqbot-net
```

不要在网络已存在时重复创建。后续命令假设网络名为 `qqbot-net`。

## 5. 创建 AstrBot 容器

当时使用的镜像为：

`m.daocloud.io/docker.io/soulter/astrbot:latest`
>仅为当时镜像，最新镜像请查看官方文档

参考创建命令：

```bash
sudo docker run -d \
  --name astrbot \
  --restart unless-stopped \
  --network qqbot-net \
  --network-alias astrbot \
  -p 127.0.0.1:6185:6185 \
  -p 127.0.0.1:6199:6199 \
  -v /opt/qqbot/astrbot/data:/AstrBot/data \
  m.daocloud.io/docker.io/soulter/astrbot:latest
```

如果名为 `astrbot` 的容器已经存在，不要再次执行这条命令。先检查：

```bash
sudo docker ps -a --filter name=astrbot
sudo docker logs --tail 100 astrbot
```

## 6. 创建 NapCat 容器

当时使用的镜像为：

`docker.m.daocloud.io/mlikiowa/napcat-docker:latest`
>仅为当时镜像，最新镜像请查看官方文档

参考创建命令：

```bash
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
```

如果容器已经存在，先检查，不要重复创建：

```bash
sudo docker ps -a --filter name=napcat
sudo docker logs --tail 100 napcat
```

## 7. 配置 AstrBot 与 NapCat 的 OneBot 连接

这一部分分为两处配置：

1. **ECS 上的 AstrBot 配置文件**：配置反向 WebSocket 服务监听端口。
2. **NapCat WebUI**：配置反向 WebSocket 客户端连接到 AstrBot。

### 7.1 在 ECS 上编辑 AstrBot 配置文件

AstrBot 的数据目录挂载在 ECS 的 `/opt/qqbot/astrbot/data`，本教程使用的适配器配置文件路径是：

```text
/opt/qqbot/astrbot/data/cmd_config.json
```

先通过 SSH 登录 ECS，然后执行以下命令打开编辑器：

```bash
sudo nano /opt/qqbot/astrbot/data/cmd_config.json
```

在 `cmd_config.json` 中找到 OneBot v11 / `aiocqhttp` 适配器对应的配置项，确认内容与下面一致：

```json
{
  "id": "default",
  "type": "aiocqhttp",
  "enable": true,
  "ws_reverse_host": "0.0.0.0",
  "ws_reverse_port": 6199,
  "ws_reverse_token": ""
}
```

**不要把这段 JSON 直接追加到文件末尾。** 如果文件中已有其他适配器配置，应保留原有内容，只修改对应的 `aiocqhttp` 配置项；整个文件必须保持合法 JSON 格式。如果该配置项已经存在且一致，就不需要修改。

在 `nano` 中保存：按 `Ctrl+O`，按 `Enter` 确认，再按 `Ctrl+X` 退出。

可以使用下面的命令检查文件内容：

```bash
sudo cat /opt/qqbot/astrbot/data/cmd_config.json
```

确认配置修改后，重启 AstrBot 让配置重新加载：

```bash
sudo docker restart astrbot
```

查看最近日志：

```bash
sudo docker logs --since 5m astrbot 2>&1 | tail -n 80
```

### 7.2 在 NapCat WebUI 配置反向 WebSocket

1. 获取 NapCat WebUI 登录 Token
在 ECS 终端执行：
```
sudo docker inspect napcat --format '{{range .Config.Env}}{{println .}}{{end}}' | grep '^WEBUI_TOKEN='
```

输出会包含类似这样的内容：
```
WEBUI_TOKEN=这里是实际的Token
```

把 = 后面的实际值复制下来，不要将真实 Token 上传到 GitHub，也不要发到聊天里。
2. 登录 NapCat WebUI
先在自己电脑的 PowerShell 中建立 SSH 隧道：
```
ssh -N -L 6099:127.0.0.1:6099 用户名@你的服务器公网IP
```
然后输入密码，输入完后没反应是正常的

保持 PowerShell 窗口开启，然后访问：

http://127.0.0.1:6099/webui/

根据页面提示填写刚才获取的 WebUI Token。

在 NapCat WebUI 的网络配置中，找到 **新建 WebSocket 客户端**，添加或编辑连接地址：

```text
ws://astrbot:6199/ws
```

如图：
![img/ws_client.png](https://cdn.jsdelivr.net/gh/On10N801/QQ-Bot-Deployment@main/img/bot_create.png
)


这里的 `astrbot` 是 Docker 网络 `qqbot-net` 中 AstrBot 容器的网络别名；`6199` 是 AstrBot 的反向 WebSocket 端口。URL 末尾的 `/ws` 不可省略。

本教程示例中 `ws_reverse_token` 为空，因此 NapCat 对应的反向 WebSocket Token 也保持为空。不要将 NapCat WebUI 登录 Token 当成 OneBot 反向 WebSocket Token。

保存 NapCat 网络配置后，查看 AstrBot 日志确认适配器已连接：

```bash
sudo docker logs --since 5m astrbot 2>&1 | grep -iE 'aiocqhttp|OneBot|WebSocket|连接|错误'
```

如果日志显示适配器已连接，即表示这条 OneBot 连接已建立。若出现 `405`，优先检查连接地址是否写成了 `ws://astrbot:6199/ws`，而不是省略 `/ws` 的地址。
## 8. AstrBot WebUI设置

```powershell
ssh -N -L 6185:127.0.0.1:6185 -o PreferredAuthentications=password -o PubkeyAuthentication=no 用户名@你的ECS公网地址
```
然后输入密码，输入完后没反应是正常的

保持 PowerShell 窗口打开，然后在本机浏览器访问：

`http://127.0.0.1:6185`

> 账号密码查看
```
sudo docker logs astrbot 2>&1 | grep -iE 'username|user name|账号|用户名|admin|password|密码|login|登录'
```
之后将账号密码输入WebUI登陆界面即可，最好重设一次密码。

在AstrBot WebUI页面选择机器人，创建机器人，然后按图片设置
![img/bot_create.png](https://cdn.jsdelivr.net/gh/On10N801/QQ-Bot-Deployment@main/img/ws_client.png
)


## 9. 配置大模型

在 AstrBot 管理面板添加 DeepSeek (或其他大模型)提供商，并在模型列表中选择可用模型作为默认文本模型。模型列表会随服务商更新而变化，本文不把某个模型名称视为永久固定值。

请将 API Key 只填写在服务器上的管理界面或安全的秘密配置中。**不要把真实 API Key 写进 GitHub、截图、日志或公开配置文件。**




## 10. 在本机访问管理面板（SSH 隧道）

以下命令在自己的 Windows PowerShell 中运行，不是在 ECS SSH 终端里运行。

### AstrBot 面板

```powershell
ssh -N -L 6185:127.0.0.1:6185 -o PreferredAuthentications=password -o PubkeyAuthentication=no 用户名@你的ECS公网地址
```

**保持 PowerShell 窗口打开**，然后在本机浏览器访问：

`http://127.0.0.1:6185`

>如要更改chatbot的回复设置可在AstrBot面板中的配置文件设置。
### Napcat 面板
```powershell
ssh -N -L 6099:127.0.0.1:6099 用户名@你的ECS公网IP
```
**保持 PowerShell 窗口打开**，然后在本机浏览器访问：
`http://127.0.0.1:6099/webui/`


## 11. 本教程的范围

这是 **Docker 命令（`docker run`）部署版**，不是 Docker Compose 实际部署记录。仓库不需要 `compose.yaml` 才能完成本教程。若以后添加 Compose 版本，应单独标注为可选替代方案，并在干净测试环境中验证后再发布。

## 官方文档
- [AstrBot Docker 部署](https://docs.astrbot.app/deploy/astrbot/docker.html)
- [AstrBot OneBot 接入](https://docs.astrbot.app/en/platform/aiocqhttp.html)
- [NapCat Docker 及官方联合部署模板（含Docker compose）](https://github.com/NapNeko/NapCat-Docker)
