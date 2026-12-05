# 禅道（ZenTao）

[禅道](https://www.zentao.net/) 是国产开源的全生命周期项目管理软件，覆盖产品、项目、质量管理，以及文档、组织和事务管理。

## 目录与端口

| 项 | 值 |
| --- | --- |
| Compose 文件 | [`docker-compose.yml`](./docker-compose.yml) |
| 镜像 | `hub.zentao.net/app/zentao:latest`（当前为 22.7） |
| 端口 | 宿主机 `28080` → 容器 `80` |
| 访问地址 | <http://localhost:28080> |
| 数据目录 | `${DOCKER_FILE_PATH}/zentao_data` → 容器 `/data` |
| 数据库 | 默认内置 MariaDB 10.6（`MYSQL_INTERNAL=true`） |

## 快速开始

```bash
cd project-management/zentao

# Linux / macOS
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Windows
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman（本仓库约定优先使用 Podman）
podman compose --env-file "$HOME/.docker-template/.env" up -d
```

`DOCKER_FILE_PATH` 在 `~/.docker-template/.env` 中定义。**必须带 `--env-file`**，否则 Compose 会因缺少 `DOCKER_FILE_PATH` 直接报错，不会把数据写到根目录。

首次启动会初始化 `/data` 下的文件，通常需要 1～3 分钟，可执行 `docker compose logs -f zentao` 观察。

## 首次访问：安装向导

1. 打开 <http://localhost:28080>。
2. 首次访问会进入禅道安装向导，使用内置数据库（Compose 已设置 `MYSQL_INTERNAL=true`）。
3. 如果向导要求填写数据库信息，内置库的默认值为：主机 `127.0.0.1`、端口 `3306`、用户 `root`、密码 `123456`、库名 `zentao`。新版镜像通常会自动带入这些值。
4. 在向导中设置公司名称、管理员账号和密码（账号密码由你自行设定，请使用强密码），按需决定是否导入 demo 数据。
5. 安装完成后用刚创建的管理员账号登录。

> **注意**：22.x 镜像没有固定的禅道登录账号/密码，管理员必须在安装向导中创建；`root` / `123456` 只是内置 MySQL 的数据库账号，不是禅道登录账号。

## 数据库模式

### 内置 MySQL（当前配置）

- `MYSQL_INTERNAL=true` 会启动镜像自带的 MariaDB 10.6，数据保存在 `${DOCKER_FILE_PATH}/zentao_data/mysql`。
- 数据库只在容器内部监听，没有映射到宿主机端口。
- 适合测试和小团队；数据量大或对性能、备份有要求时建议使用外部 MySQL。

### 外部 MySQL

Compose 中已经写好了被注释的 `mysql` 服务和 `ZT_MYSQL_*` 变量，思路如下：

1. 取消 `mysql` 服务的注释；数据目录已写成 `${DOCKER_FILE_PATH}/zentao_mysql`，不会落在仓库目录里。同时设置强密码。
2. 修改 `zentao` 的环境变量，显式关闭内置库：

   ```yaml
   environment:
     - MYSQL_INTERNAL=false
     - ZT_MYSQL_HOST=mysql
     - ZT_MYSQL_PORT=3306
     - ZT_MYSQL_USER=root
     - ZT_MYSQL_PASSWORD=change-me
     - ZT_MYSQL_DB=zentao
   ```

3. 两个服务都接入 `zentao-net` 网络。
4. 启动后仍然需要在浏览器里走安装向导：这些环境变量只负责连接数据库，不会跳过安装流程。
5. 外部库版本可参考官方示例的 `mysql:5.7`；生产环境请按禅道官方兼容性列表选择版本，并做好备份。

> 如果保留 `MYSQL_INTERNAL=true`，镜像仍会启动内置数据库。使用外部库时一定要把它改成 `false` 或删除这一行。

## 常用环境变量

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `MYSQL_INTERNAL` | `true`（本仓库） | `true` 启动内置 MariaDB；使用外部库时设为 `false`。 |
| `ZT_MYSQL_HOST` / `ZT_MYSQL_PORT` | - | 外部数据库地址和端口。 |
| `ZT_MYSQL_USER` / `ZT_MYSQL_PASSWORD` | - | 外部数据库账号和密码。 |
| `ZT_MYSQL_DB` | `zentao` | 禅道数据库名。 |
| `ZT_AUTO_UPGRADE` | `false` | 启动时自动升级。建议保持 `false`，升级前先手工备份。 |
| `PHP_MEMORY_LIMIT` | `256M` | PHP 内存上限，项目较大时可调到 `512M`。 |
| `PHP_UPLOAD_MAX_FILESIZE` / `PHP_POST_MAX_SIZE` | `128M` | 附件上传和 POST 大小限制，两者应保持一致。 |
| `PHP_MAX_EXECUTION_TIME` | `120` | 最大执行时间（秒）。 |
| `PROTOCOL_TYPE` | `https`（镜像默认） | 生成链接和邮件配置时使用的协议。纯 HTTP 访问时建议显式设为 `http`。 |
| `APP_DOMAIN` | `*`（镜像默认） | 对外域名，配合反向代理时可设置为实际域名。 |
| `TZ` | `Asia/Shanghai` | 镜像内置时区。 |
| `ZT_ADMINER_ENABLE` | `true` | 是否启用内置数据库管理工具，生产环境建议设为 `false`。 |
| `REDIS_INTERNAL` / `ZT_REDIS_HOST` | `false` / 空 | 多实例部署时可用 Redis 保存 Session。 |

## 数据与备份

`/data` 下主要包含：

- `zentao/`：附件、配置、临时文件和日志。
- `mysql/`：内置 MariaDB 的数据目录（仅内置模式）。
- `php/`：PHP 日志和 Session。

冷备（内置数据库时最稳妥）：

```bash
cd project-management/zentao
source "$HOME/.docker-template/.env"

docker compose --env-file "$HOME/.docker-template/.env" stop zentao
tar czf "zentao-$(date +%F).tar.gz" \
  -C "${DOCKER_FILE_PATH:?DOCKER_FILE_PATH is not set}" \
  zentao_data
docker compose --env-file "$HOME/.docker-template/.env" start zentao
```

使用外部 MySQL 时，除上面的 `/data` 外还要单独导出数据库：

```bash
docker compose --env-file "$HOME/.docker-template/.env" exec mysql \
  mysqldump -uroot -p zentao > "zentao-db-$(date +%F).sql"
```

恢复时先停容器，把 `zentao_data` 解压回原路径（外部库再导入 SQL），然后重新 `up -d`。

## 升级

`latest` 会跟随官方最新版本。需要稳定环境时，建议把镜像固定到具体版本，例如：

```yaml
image: hub.zentao.net/app/zentao:22.7
```

升级步骤：

1. 先按上一节备份数据（以及外部数据库）。
2. 修改 tag 或直接 `docker compose --env-file "$HOME/.docker-template/.env" pull`。
3. `docker compose --env-file "$HOME/.docker-template/.env" up -d`。
4. 按页面提示完成升级流程；升级期间不要中断容器。

跨多个大版本升级时，请按禅道官方升级文档逐版本进行，不要直接跳版。

## 常用运维

```bash
docker compose --env-file "$HOME/.docker-template/.env" ps
docker compose --env-file "$HOME/.docker-template/.env" logs -f --tail=200 zentao
docker compose --env-file "$HOME/.docker-template/.env" restart zentao
docker compose --env-file "$HOME/.docker-template/.env" down   # 只删除容器和网络，不删除宿主机数据目录
```

## 注意事项

- 端口默认绑定 `0.0.0.0`。公网部署请配置防火墙或反向代理，并启用 HTTPS。
- 内置 MySQL 的 `root` 密码默认为 `123456`，仅适合本地/测试环境；生产环境建议使用外部数据库并设置强密码。
- 安装向导完成后，确认安装入口已锁定，并立即修改管理员密码。
- 镜像默认开启 `ZT_ADMINER_ENABLE`，会提供数据库管理入口；生产环境应关闭，至少不要暴露到公网。
- 修改 `DOCKER_FILE_PATH` 前先迁移 `zentao_data`，否则相当于全新安装。

## 参考

- 禅道官网：<https://www.zentao.net/>
- 官方镜像：<https://hub.zentao.net/app/zentao>
- 镜像源码与说明：<https://github.com/quicklyon/zentao-docker>
- Docker 部署文档：<https://www.zentao.net/book/zentaopms/docker-1111.html>
