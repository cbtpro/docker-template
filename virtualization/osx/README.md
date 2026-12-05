# Docker macOS

在 Docker 容器中运行 macOS。`Dockerfile` 基于 [`sickcodes/docker-osx`](https://github.com/sickcodes/docker-osx)，`docker-compose.yml` 负责构建镜像并启动虚拟机。

> 这是实验性配置，只适合学习、测试和开发验证。请自行确认 Apple 软件许可协议的适用范围。

## 前置条件

- **Linux 宿主机**，内核支持 KVM，且存在 `/dev/kvm`。可通过 `ls -l /dev/kvm` 确认。
- macOS 上的 Docker Desktop 没有 KVM，**不能**运行本配置；Windows 需要开启嵌套虚拟化并自行验证。
- X11 环境（`/tmp/.X11-unix` 和 `DISPLAY`）；无图形界面的服务器需要额外的 VNC/远程桌面方案。
- 建议至少 8 GB 内存、50 GB 可用磁盘；首次启动要从 Recovery 下载并安装 macOS，耗时较长。
- 需要能访问 Apple Recovery 服务，网络不稳定时可能卡在安装阶段。

## 端口

| 项 | 值 |
| --- | --- |
| Compose 文件 | [`docker-compose.yml`](./docker-compose.yml) |
| 构建文件 | [`Dockerfile`](./Dockerfile) |
| SSH | 宿主机 `50922` → 容器 `10022` |
| 默认系统 | `SHORTNAME=sequoia`（macOS 15） |

## 启动

```bash
cd virtualization/osx

# 首次启动需要构建镜像（变量统一从~/.docker-template/.env 读取）
docker compose --env-file "$HOME/.docker-template/.env" up -d --build

# Podman
podman compose --env-file "$HOME/.docker-template/.env" up -d --build

# 查看构建/启动日志
docker compose --env-file "$HOME/.docker-template/.env" logs -f

# 停止并删除容器（不删除已经安装的磁盘数据）
docker compose --env-file "$HOME/.docker-template/.env" down
```

修改 `Dockerfile` 或 Compose 后重新构建：

```bash
cd virtualization/osx
docker compose --env-file "$HOME/.docker-template/.env" build --no-cache
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

## 连接

macOS 安装完成并在系统设置中开启「远程登录」后，可以通过映射端口 SSH：

```bash
ssh -p 50922 <macOS 用户名>@<宿主机地址>
```

容器内的图形输出依赖宿主机的 X11；远程服务器建议改用 VNC 版本或自行配置显示转发。

## 数据与重置

安装后的 macOS 磁盘数据由 `sickcodes/docker-osx` 的卷/镜像层保存。执行 `docker compose down` 不会删除这些数据；如果要彻底重装，需要同时删除对应的容器卷或镜像缓存，操作前先确认备份。

## 注意事项

- `privileged: true` 和 `/dev/kvm` 是本配置能启动虚拟机的必要条件，不要随意删除。
- 首次启动会从网络下载安装介质，时间可能从十几分钟到数小时，取决于网络。
- `MASTER_PLIST_URL`、`GENERATE_UNIQUE`、`CPU`、`CPUID_FLAGS` 等变量用于生成唯一的序列号和 CPU 特征；不要在多台机器上复用同一份生成结果。
- 公网暴露 SSH 端口有风险，建议只监听内网或通过跳板机访问。
