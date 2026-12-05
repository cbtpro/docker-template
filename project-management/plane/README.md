# Plane

[Plane](https://plane.so/) 是开源的项目管理工具，提供 Work Items、Cycles、Modules、Views、Pages 等功能。

本目录的配置基于 [Plane 官方社区版部署文件](https://github.com/makeplane/plane/blob/master/deployments/cli/community/docker-compose.yml)，并适配本仓库约定：宿主机端口 `28082`、数据目录使用 `DOCKER_FILE_PATH`。

## 目录与端口

| 项 | 值 |
| --- | --- |
| Compose 文件 | [`docker-compose.yml`](./docker-compose.yml) |
| 端口 | 宿主机 `28082` → 代理容器 `80` |
| 访问地址 | <http://localhost:28082> |
| 数据目录 | `${DOCKER_FILE_PATH}` 下的 `plane_pgdata`、`plane_redisdata`、`plane_mqdata`、`plane_uploads`、`plane_logs`、`plane_proxy_config`、`plane_proxy_data` |

## 服务清单

| 服务 | 镜像 | 作用 |
| --- | --- | --- |
| `proxy` | `makeplane/plane-proxy:stable` | 入口代理，对外暴露 `28082` |
| `web` | `makeplane/plane-frontend:stable` | 主应用前端 |
| `space` | `makeplane/plane-space:stable` | Space 视图前端 |
| `admin` | `makeplane/plane-admin:stable` | 管理后台前端 |
| `live` | `makeplane/plane-live:stable` | 实时协作服务 |
| `api` | `makeplane/plane-backend:stable` | 后端 API |
| `worker` | `makeplane/plane-backend:stable` | 异步任务 |
| `beat-worker` | `makeplane/plane-backend:stable` | 定时任务 |
| `migrator` | `makeplane/plane-backend:stable` | 数据库迁移，执行完退出 |
| `plane-db` | `postgres:15.7-alpine` | 数据库 |
| `plane-redis` | `valkey/valkey:7.2.11-alpine` | 缓存 |
| `plane-mq` | `rabbitmq:3.13.6-management-alpine` | 消息队列 |
| `plane-minio` | `rustfs/rustfs:latest` | 对象存储（附件），S3 兼容 |

镜像版本由 `APP_RELEASE` 控制，默认 `stable`。

## 快速开始

```bash
cd project-management/plane

# Linux / macOS
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Windows
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman（本仓库约定优先使用 Podman）
podman compose --env-file "$HOME/.docker-template/.env" up -d
```

`DOCKER_FILE_PATH` 在 `~/.docker-template/.env` 中定义。**必须带 `--env-file`**，否则 Compose 会因缺少 `DOCKER_FILE_PATH` 直接报错，不会把数据写到根目录。

镜像较多（后端镜像超过 1 GB），首次拉取需要几分钟。`migrator` 在启动后执行数据库迁移，完成后容器退出，`docker compose ps` 里显示 `Exited (0)` 属于正常情况。

首次访问 <http://localhost:28082>，在页面上创建管理员账号。Plane 没有默认账号。

## 启动前必改的配置

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `SECRET_KEY` | `change-this-key-on-deployment` | Django 密钥，**必须替换**。用 `openssl rand -hex 32` 生成。 |
| `LIVE_SERVER_SECRET_KEY` | `change-this-key-on-deployment` | 实时协作服务密钥，**必须替换**。用 `openssl rand -hex 32` 生成。 |
| `POSTGRES_PASSWORD` | `plane` | 数据库密码。修改后需同步改 `DATABASE_URL`。 |
| `RABBITMQ_PASSWORD` | `plane` | 消息队列密码。修改后需同步改 `AMQP_URL`。 |
| `AWS_ACCESS_KEY_ID` / `AWS_SECRET_ACCESS_KEY` | `access-key` / `secret-key` | 对象存储凭证，同时用于 `plane-minio` 和后端，两处共用，改一处即可。 |

生成密钥：

```bash
openssl rand -hex 32
```

修改后重新执行 `up -d` 让容器重建。

## 关于原配置

原配置使用 `makeplane/plane:latest`，该镜像已从 Docker Hub 下线，拉取时会失败：

```
Error response from daemon: error from registry: 🚫 👀-> https://github.com/DaoCloud/public-image-mirror/issues/2328 🔗 这镜像不在白名单. this image is not in the allowlist.
```

同一问题在不同网络环境下提示不同：配置镜像源时是「不在白名单」，直连 Docker Hub 时是 `denied: requested access to the resource is denied / unauthorized: authentication required`。可以这样确认：

```bash
docker manifest inspect makeplane/plane:latest
# 输出 denied / unauthorized，镜像不可访问

docker manifest inspect makeplane/plane-frontend:stable
# 输出 manifest JSON，镜像可拉取
```

另外，Plane 现在的社区版由多个服务组成，单个 Web 容器无法运行：除 PostgreSQL 和 Redis 外，还需要 RabbitMQ（`AMQP_URL`）和对象存储（`AWS_S3_*`）。

## 对象存储为什么不是 MinIO

官方 Compose 使用 `minio/minio:latest`，该镜像已于 2026-09-11 从 Docker Hub 移除，`minio/mc` 同步移除，`bitnami/minio` 也已不可用；quay.io 上的 `minio/minio` 现在返回 401，匿名拉取失败：

```bash
curl https://hub.docker.com/v2/repositories/minio/minio/tags
# {"message":"object not found"}

docker pull quay.io/minio/minio:latest
# 401 UNAUTHORIZED
```

本配置改用 [`rustfs/rustfs`](https://github.com/rustfs/rustfs)，它提供 S3 兼容接口，凭证变量为 `RUSTFS_ACCESS_KEY` / `RUSTFS_SECRET_KEY`（同时兼容 `MINIO_ROOT_USER` / `MINIO_ROOT_PASSWORD`）。后端不需要改动，`AWS_S3_ENDPOINT_URL` 仍指向 `http://plane-minio:9000`。

## 修改访问端口

改端口时下面三处要同步修改，否则页面跳转和资源链接会出错：

1. `proxy` 服务的 `ports`：`'28082:80'`
2. `x-proxy-env` 中的 `APP_DOMAIN`：`localhost:28082`
3. `x-app-env` 中的 `WEB_URL` 和 `CORS_ALLOWED_ORIGINS`：`http://localhost:28082`

## 数据与备份

备份前先停止服务，保证数据库一致：

```bash
cd project-management/plane
source "$HOME/.docker-template/.env"

docker compose --env-file "$HOME/.docker-template/.env" down
tar czf "plane-$(date +%F).tar.gz" \
  -C "${DOCKER_FILE_PATH:?DOCKER_FILE_PATH is not set}" \
  plane_pgdata plane_redisdata plane_mqdata plane_uploads plane_proxy_config plane_proxy_data
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

恢复时先 `down`，把目录解压回 `DOCKER_FILE_PATH` 下，再 `up -d`。

各目录内容：`plane_pgdata` 为数据库，`plane_uploads` 为对象存储中的附件，`plane_mqdata` 为消息队列状态，`plane_redisdata` 为缓存，`plane_logs` 为各服务日志。

## 常用运维

```bash
docker compose --env-file "$HOME/.docker-template/.env" ps
docker compose --env-file "$HOME/.docker-template/.env" logs -f --tail=200 api
docker compose --env-file "$HOME/.docker-template/.env" logs -f migrator   # 迁移失败时先看这里
docker compose --env-file "$HOME/.docker-template/.env" restart api
docker compose --env-file "$HOME/.docker-template/.env" down   # 只删除容器和网络，不删除宿主机数据目录
```

## 升级

镜像 tag 由 `APP_RELEASE` 控制，默认 `stable`（跟随官方稳定版）：

```bash
# 先按上一节做备份
docker compose --env-file "$HOME/.docker-template/.env" pull
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

需要可复现环境时，把 `APP_RELEASE` 固定到具体版本号。跨大版本升级前先看官方升级说明，并提前备份。

## 注意事项

- 端口默认绑定 `0.0.0.0`。公网部署请加防火墙或反向代理，并启用 HTTPS。
- 放在 TLS 反向代理后，需要把 `WEB_URL` 改为 `https://...`，并让代理传递 `X-Forwarded-Proto` / `X-Forwarded-For`。
- 默认密码仅适用于本地/测试环境，生产环境请全部替换。
- 官方资源要求为 2 核 CPU、4 GB 内存（生产建议 8 GB），首次启动和迁移期间占用更高。
- 使用外部数据库或 S3 时，注释掉 `plane-db` / `plane-minio` 服务，并同步修改 `DATABASE_URL` / `AWS_S3_ENDPOINT_URL`。
- Apple Silicon（arm64）上 `plane-proxy` 镜像内的 `/usr/bin/caddy` 是 0 字节，启动会报 `exec /usr/bin/caddy: exec format error`。配置里已固定 `platform: linux/amd64` 走模拟运行；如果官方修复了该镜像，可以去掉这一行。

## 参考

- Plane 官网：<https://plane.so/>
- 自托管文档：<https://developers.plane.so/self-hosting/overview>
- Docker Compose 部署：<https://developers.plane.so/self-hosting/methods/docker-compose>
- 官方 Compose 文件：<https://github.com/makeplane/plane/blob/master/deployments/cli/community/docker-compose.yml>
- RustFS：<https://github.com/rustfs/rustfs>
- GitHub：<https://github.com/makeplane/plane>
