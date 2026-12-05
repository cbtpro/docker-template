# OpenProject

[OpenProject](https://www.openproject.org/) 是开源的项目管理软件，支持敏捷/瀑布、甘特图、路线图、Wiki、工时与预算等。

## 目录与端口

| 项 | 值 |
| --- | --- |
| Compose 文件 | [`docker-compose.yml`](./docker-compose.yml) |
| 镜像 | `openproject/openproject:17`（all-in-one，内置 PostgreSQL 17） |
| 端口 | 宿主机 `28081` → 容器 `80` |
| 访问地址 | <http://localhost:28081> |
| 数据目录 | `${DOCKER_FILE_PATH}/openproject_data`、`${DOCKER_FILE_PATH}/openproject_pgdata` |

## 快速开始

```bash
cd project-management/open-project

# Linux / macOS
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Windows
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman（本仓库约定优先使用 Podman）
podman compose --env-file "$HOME/.docker-template/.env" up -d
```

`DOCKER_FILE_PATH` 在 `~/.docker-template/.env` 中定义，用于把数据放到宿主机指定目录；换机器时按 [`.env.template`](../../.env.template) 修改。**必须带 `--env-file`**，否则 Compose 会因缺少 `DOCKER_FILE_PATH` 直接报错，不会把数据写到根目录。

首次启动会初始化数据库，需要几分钟，可用 `docker compose logs -f openproject` 观察进度。

## 首次访问

- 地址：<http://localhost:28081>
- 默认账号：`admin` / `admin`
- 登录后请立即修改管理员密码。

默认密码来自 OpenProject 官方 Docker 部署说明；只有使用全新的数据目录时初始密码才是 `admin`。

## 启动前必改的配置

| 变量 | 当前值 | 说明 |
| --- | --- | --- |
| `SECRET_KEY_BASE` | `your_random_32_hex_string_here` | Rails 密钥，**必须替换**。用 `openssl rand -hex 64` 生成。 |
| `OPENPROJECT_HOST__NAME` | `localhost:28081` | 浏览器实际访问的 `host[:port]`，不要带协议。局域网访问改为 `192.168.x.x:28081`，域名改为 `pm.example.com`。填错会导致链接、邮件和登录跳转异常。 |
| `OPENPROJECT_HTTPS` | `false` | 直接 HTTP 访问用 `false`；放在 TLS 反向代理后改为 `true`。 |
| `OPENPROJECT_DEFAULT__LANGUAGE` | `zh-CN` | 默认界面语言。 |

生成并替换密钥：

```bash
openssl rand -hex 64
```

把输出填入 `SECRET_KEY_BASE`，然后重新执行 `up -d` 让容器重建。已经部署后再修改密钥只会让现有会话失效，不影响数据。

## 配置说明

- 这是 all-in-one 镜像：OpenProject 与 PostgreSQL 17 运行在同一个容器内，不需要额外的数据库服务。
- 需要 SMTP、LDAP、OAuth 等能力时，按 OpenProject 官方环境变量命名规则添加，例如 `OPENPROJECT_SMTP__ADDRESS`、`OPENPROJECT_SMTP__PORT`、`OPENPROJECT_SMTP__USER_NAME`、`OPENPROJECT_SMTP__PASSWORD`。
- 修改访问端口时，`ports` 与 `OPENPROJECT_HOST__NAME` 要一起改。

## 数据与备份

- `openproject_data`：附件、上传文件等 assets 数据。
- `openproject_pgdata`：内置 PostgreSQL 的数据目录。
- 两个目录缺一不可，备份和迁移时要一起处理。

推荐停容器后冷备，保证数据库一致：

```bash
cd project-management/open-project
source "$HOME/.docker-template/.env"

docker compose --env-file "$HOME/.docker-template/.env" stop openproject
tar czf "openproject-$(date +%F).tar.gz" \
  -C "${DOCKER_FILE_PATH:?DOCKER_FILE_PATH is not set}" \
  openproject_data openproject_pgdata
docker compose --env-file "$HOME/.docker-template/.env" start openproject
```

恢复时先 `stop`，把两个目录解压回 `DOCKER_FILE_PATH` 下，再 `up -d`。

如果 assets 目录出现权限错误，可修正为镜像内应用用户的 UID：

```bash
sudo chown -R 1000:1000 "$DOCKER_FILE_PATH/openproject_data"
```

## 常用运维

```bash
docker compose --env-file "$HOME/.docker-template/.env" ps
docker compose --env-file "$HOME/.docker-template/.env" logs -f --tail=200 openproject
docker compose --env-file "$HOME/.docker-template/.env" restart openproject
docker compose --env-file "$HOME/.docker-template/.env" down   # 只删除容器和网络，不删除宿主机数据目录
```

## 升级

```bash
# 先按上一节做冷备
docker compose --env-file "$HOME/.docker-template/.env" pull
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

- `17` 是浮动 tag，会跟随 17.x 小版本更新（截至 2026-10 为 17.9.2）。需要可复现环境时固定为具体版本，例如 `openproject/openproject:17.9.2`。
- 跨大版本（如 17 → 18）不能直接跳版，请按官方升级文档逐个大版本升级，并提前备份。
- 升级时容器会自动执行数据库迁移，首次启动较慢。

## 注意事项

- 端口默认绑定 `0.0.0.0`。公网部署请加防火墙或反向代理，并启用 HTTPS。
- 反向代理需传递 `X-Forwarded-Proto` / `X-Forwarded-For`，同时把 `OPENPROJECT_HTTPS` 设为 `true`。
- 建议至少 4 GB 内存；首次启动和升级期间占用更高。
- 修改 `OPENPROJECT_HOST__NAME` 后需要重启容器生效。

## 参考

- OpenProject Docker 安装：<https://www.openproject.org/docs/installation-and-operations/installation/docker/>
- Docker Compose 安装：<https://www.openproject.org/docs/installation-and-operations/installation/docker-compose/>
- 配置项说明：<https://www.openproject.org/docs/installation-and-operations/configuration/>
