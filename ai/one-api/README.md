# One API

[One API](https://github.com/songquanpeng/one-api) 是 OpenAI 接口管理与分发系统：把多个上游模型渠道统一成 OpenAI 兼容接口，并提供 Web 管理后台、令牌和额度管理。

## 目录与端口

| 项 | 值 |
| --- | --- |
| Compose 文件 | [`docker-compose.yml`](./docker-compose.yml) |
| 镜像 | `justsong/one-api` |
| 宿主机端口 | `3000` → 容器 `3000` |
| 访问地址 | <http://localhost:3000> |
| 数据目录 | `${DOCKER_FILE_PATH}/one-api/data`（SQLite 数据库 `one-api.db` 等） |

## 启动

```bash
cd ai/one-api

# Docker
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman（本仓库约定优先使用 Podman）
podman compose --env-file "$HOME/.docker-template/.env" up -d

# 查看状态和日志
docker compose --env-file "$HOME/.docker-template/.env" ps
docker compose --env-file "$HOME/.docker-template/.env" logs -f

# 停止（保留数据）
docker compose --env-file "$HOME/.docker-template/.env" down
```

Compose 里的路径使用了 `${DOCKER_FILE_PATH:?…}`，未在 `~/.docker-template/.env` 中设置该变量时会直接报错，避免把数据写到根目录。首次启动会拉取镜像；`DOCKER_FILE_PATH` 指向的父目录必须存在且可写，`"$DOCKER_FILE_PATH/one-api/data"` 会由 Docker 自动创建。升级镜像：

```bash
cd ai/one-api
docker compose --env-file "$HOME/.docker-template/.env" pull
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

## 首次使用

1. 打开 <http://localhost:3000>。
2. 默认管理员账号为 `root`，密码为 `123456`，登录后立即修改密码。
3. 在「渠道」中添加至少一个上游（OpenAI、Azure、Claude、国内模型等），填写 Base URL 和 API Key。
4. 在「令牌」中创建令牌，客户端把 Base URL 指向 `http://<宿主机地址>:3000/v1`。

## 数据与备份

所有状态都在 `${DOCKER_FILE_PATH}/one-api/data`，备份时停止容器后打包该目录即可：

```bash
cd ai/one-api
source "$HOME/.docker-template/.env"
docker compose --env-file "$HOME/.docker-template/.env" down
tar czf "one-api-$(date +%F).tar.gz" -C "$DOCKER_FILE_PATH/one-api" data
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

恢复时先 `down`，把 `data` 解压回 `$DOCKER_FILE_PATH/one-api/`，再 `up -d`。

## 注意事项

- `docker-compose.yml` 中保留了 `privileged: true`，One API 通常不需要特权模式；没有特殊需求时可以删除这一行再启动。
- 默认密码和明文 HTTP 只适合本地/测试环境。公网部署请改强密码，并通过 TLS 反向代理暴露。
- 多副本部署不要共用同一个 SQLite 数据目录；需要横向扩展时改用 MySQL/PostgreSQL 并参考上游文档。
