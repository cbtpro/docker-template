# Grafana

Grafana 数据可视化面板，Compose 已配置数据目录、`custom.ini` 和固定管理员账号。

## 目录与端口

| 项 | 值 |
| --- | --- |
| Compose 文件 | [`docker-compose.yml`](./docker-compose.yml) |
| 镜像 | `grafana/grafana:latest` |
| 宿主机端口 | `11000` → 容器 `3000` |
| 访问地址 | <http://localhost:11000> |
| 数据目录 | `${DOCKER_FILE_PATH}/grafana/data` |
| 配置文件 | `${DOCKER_FILE_PATH}/grafana/config/custom.ini` → `/etc/grafana/grafana.ini`（仓库里的 [`config/custom.ini`](./config/custom.ini) 是初始模板） |
| 默认账号 | `admin` / `admin` |

## 启动

```bash
cd monitoring/grafana
source "$HOME/.docker-template/.env"   # 仅供下面的 mkdir/cp 使用

# 首次启动前：创建数据/配置目录，并把仓库里的 custom.ini 复制到数据目录
mkdir -p "$DOCKER_FILE_PATH/grafana/data" "$DOCKER_FILE_PATH/grafana/config"
cp config/custom.ini "$DOCKER_FILE_PATH/grafana/config/custom.ini"

# Docker
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman（本仓库约定优先使用 Podman）
podman compose --env-file "$HOME/.docker-template/.env" up -d

# 查看状态和日志
docker compose --env-file "$HOME/.docker-template/.env" ps
docker compose --env-file "$HOME/.docker-template/.env" logs -f grafana

# 停止（保留数据）
docker compose --env-file "$HOME/.docker-template/.env" down
```

Compose 里的路径使用了 `${DOCKER_FILE_PATH:?…}`，未在 `~/.docker-template/.env` 中设置该变量时会直接报错。`custom.ini` 从 `${DOCKER_FILE_PATH}/grafana/config/custom.ini` 读取；修改仓库里的模板不会自动同步，需要重新复制或直接编辑数据目录中的文件。

如果 Linux 上启动报权限错误，把数据目录交给容器内的 `472` 用户：

```bash
sudo chown -R 472:472 "$DOCKER_FILE_PATH/grafana/data"
cd monitoring/grafana
docker compose --env-file "$HOME/.docker-template/.env" restart grafana
```

## 首次使用

1. 打开 <http://localhost:11000>。
2. 使用 `admin` / `admin` 登录，按提示修改密码。
3. 在「Connections」中添加 Prometheus、Loki、MySQL 等数据源，再创建 Dashboard。

`custom.ini` 通过 bind mount 挂载；修改 `${DOCKER_FILE_PATH}/grafana/config/custom.ini` 后需要重启容器：

```bash
cd monitoring/grafana
docker compose --env-file "$HOME/.docker-template/.env" restart grafana
```

## 数据与备份

Grafana 的数据库、插件和上传文件都在 `${DOCKER_FILE_PATH}/grafana/data`，配置在 `${DOCKER_FILE_PATH}/grafana/config`。备份时先停止容器，再打包整个 `grafana` 目录：

```bash
cd monitoring/grafana
source "$HOME/.docker-template/.env"
docker compose --env-file "$HOME/.docker-template/.env" down
tar czf "grafana-$(date +%F).tar.gz" -C "$DOCKER_FILE_PATH" grafana
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

恢复时先 `down`，把 `grafana` 目录解压回 `$DOCKER_FILE_PATH/`，再 `up -d`。

## 注意事项

- Compose 使用 `grafana/grafana:latest`，升级前先备份；需要可复现环境时把镜像固定到具体版本。
- 默认 `admin/admin` 仅适合本地环境，生产环境请改强密码，并配置 TLS 反向代理。
- 端口是 `11000`，不是 Grafana 默认的 `3000`；如果改了 `ports`，访问地址也要同步修改。
- 数据目录在 `DOCKER_FILE_PATH` 下，换机器或清理 Docker 时注意不要误删。
