# FastGPT

FastGPT v4.14 自托管部署（PostgreSQL 向量库版），包含 FastGPT 主服务、PostgreSQL、MongoDB、Redis、MinIO、代码沙盒、MCP Server、插件服务、AI Proxy 等。

## 目录与端口

| 项 | 值 |
| --- | --- |
| Compose 文件 | [`docker-compose.pg.yml`](./docker-compose.pg.yml) |
| 环境变量 | `~/.docker-template/.env`；不再使用本目录 `.env` |
| FastGPT | `3100` → 容器 `3000`，<http://localhost:3100> |
| MinIO API | `9100` |
| MinIO 控制台 | `9101`，<http://localhost:9101> |
| MCP Server | `3103` |
| 数据根目录 | `${DOCKER_FILE_PATH}/fastgpt`（配置、数据库、缓存及对象存储） |

端口由 `~/.docker-template/.env` 中的 `FASTGPT_PORT`、`MINIO_API_PORT`、`MINIO_CONSOLE_PORT`、`MCP_PORT` 控制；不设置时使用上面的默认值。

## 启动

```bash
cd ai/fastgpt
source "$HOME/.docker-template/.env"   # 仅供下面的 mkdir/cp 使用；Compose 仍显式带 --env-file

# 首次启动前：把仓库里的 config.json 复制到数据目录
mkdir -p "$DOCKER_FILE_PATH/fastgpt"
cp config.json "$DOCKER_FILE_PATH/fastgpt/config.json"

# Docker
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml up -d

# Podman（本仓库约定优先使用 Podman）
podman compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml up -d

# 查看状态
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml ps

# 跟踪主服务日志
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml logs -f fastgpt-app

# 停止（保留数据卷）
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml down
```

Compose 里的 `config.json` 路径使用了 `${DOCKER_FILE_PATH:?…}`，未在 `~/.docker-template/.env` 中设置该变量时会直接报错。所有变量都写在 `~/.docker-template/.env`，启动命令必须带 `--env-file`。修改仓库里的 `config.json` 后需要重新复制到数据目录。

首次启动要拉取多个较大镜像，耗时从几分钟到十几分钟不等。等 `fastgpt-app`、`fastgpt-pg`、`fastgpt-mongo`、`fastgpt-redis`、`fastgpt-minio` 都正常后再访问。

## 首次使用

1. 打开 <http://localhost:3100>。
2. 按页面提示登录或初始化管理员账号；默认凭据以`~/.docker-template/.env` 和启动日志为准，首次登录后立即修改密码。
3. 在模型配置中添加上游模型渠道；如果需要使用沙盒、MCP 或插件服务，确认对应容器已启动。
4. MinIO 控制台在 <http://localhost:9101>，默认账号密码在 `~/.docker-template/.env` 中。

## 配置

启动前至少检查`~/.docker-template/.env` 中的以下内容：

- `DOCKER_FILE_PATH`：宿主机数据根目录；`config.json` 从 `${DOCKER_FILE_PATH}/fastgpt/config.json` 挂载。
- `FASTGPT_PORT`、`MINIO_API_PORT`、`MINIO_CONSOLE_PORT`、`MCP_PORT`：端口冲突时修改。
- 数据库、MongoDB、Redis、MinIO 的默认账号密码。
- `FE_DOMAIN` 与实际访问地址保持一致；局域网/域名访问时不要继续用 `localhost`。
- AI Proxy、插件服务、MCP 相关 Token。

修改`~/.docker-template/.env` 后重新执行 `up -d` 让容器使用新配置。

## 数据与升级

数据统一保存在 `${DOCKER_FILE_PATH}/fastgpt` 下，PostgreSQL、MongoDB、Redis、MinIO、AI Proxy 数据库分别使用 `postgres`、`mongo`、`redis`、`minio`、`aiproxy-postgres` 子目录。`config.json` 使用同一根目录中的配置文件。

已有命名卷部署先按[根目录迁移说明](../../README.md#原有命名卷迁移)停机迁移，再启动新模板。首次使用可提前创建这些子目录，并按镜像运行用户设置写入权限。备份应停止服务后整体备份 `fastgpt` 目录。Docker socket 和内联沙盒配置按原用途挂载。

升级：

```bash
cd ai/fastgpt
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml pull
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml up -d
```

升级前先备份 `.env`、`${DOCKER_FILE_PATH}/fastgpt/config.json` 和 Compose 中的数据卷；跨大版本升级请先看官方说明。

## 注意事项

- 环境变量只在 `~/.docker-template/.env` 中维护；在 `ai/fastgpt` 下启动时必须带 `--env-file "$HOME/.docker-template/.env"`。
- 默认账号密码、Token 只适合本地/测试，公网部署前必须替换。
- 端口默认绑定 `0.0.0.0`；公网访问请加防火墙和 TLS 反向代理。
- 官方文档：<https://doc.fastgpt.io/zh-CN/docs/self-host/deploy/docker>
