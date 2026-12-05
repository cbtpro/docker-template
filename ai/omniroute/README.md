# OmniRoute

OmniRoute 是一个统一 AI 代理 / LLM 网关：对外提供 OpenAI 兼容的 `/v1` 接口，向下连接不同供应商、订阅账号和本地模型。本目录提供两种模板：

- **单容器模板**（`docker-compose.yml`）：按本机正在运行的容器整理，单机 SQLite，无 Redis / 外部数据库依赖。
  - 镜像：`diegosouzapw/omniroute:latest`，当前容器内版本 `3.8.50`
  - Dashboard：`http://127.0.0.1:20128`（根路径会跳转到 `/dashboard`）
  - API：`http://127.0.0.1:20128/v1`
  - 数据：`${DOCKER_FILE_PATH}/omniroute/data` 挂载到容器 `/app/data`
  - 重启策略：`unless-stopped`；停止宽限期：40 秒
- **官方自托管模板**（`docker-compose.selfhost.yml`）：对应上游 v3.8.51+ 的 self-host 编排，增加 Redis、API/WS 分离端口，适合新部署和需要多客户端并发的场景。

两种模板复用同一个 `${DOCKER_FILE_PATH}/omniroute/data` 目录，**二选一启动**，不能同时运行（`container_name` 都是 `omniroute`）。

## 环境变量

两套模板都只从用户目录读取全局环境文件：

- macOS / Linux / Windows：`~/.docker-template/.env`
- 模板参考：根目录 [`.env.template`](../../.env.template)

本目录不再使用 `.env`，也不再保留模块级 env 示例。在 `ai/omniroute` 下启动时必须带 `--env-file "$HOME/.docker-template/.env"`。

## 文件说明

| 文件 | 用途 |
| --- | --- |
| [`docker-compose.yml`](./docker-compose.yml) | 单容器模板，对应现有运行容器 |
| [`docker-compose.selfhost.yml`](./docker-compose.selfhost.yml) | 官方自托管模板：OmniRoute + Redis |
| [`README.md`](./README.md) | 本说明 |

本目录不再保留模块级 env 示例；所有变量统一在根目录 [`.env.template`](../../.env.template) 中说明。

## 快速启动（单容器模板）

先在 `~/.docker-template/.env` 中设置：

```dotenv
OMNIROUTE_INITIAL_PASSWORD=你的首次登录密码
# 可选
OMNIROUTE_VERSION=latest
OMNIROUTE_PORT=20128
OMNIROUTE_MEMORY_MB=2048
```

然后启动：

```bash
cd ai/omniroute

# Docker
docker compose --env-file "$HOME/.docker-template/.env" up -d
docker compose --env-file "$HOME/.docker-template/.env" ps
docker compose --env-file "$HOME/.docker-template/.env" logs -f omniroute

# Podman
podman compose --env-file "$HOME/.docker-template/.env" up -d
podman compose --env-file "$HOME/.docker-template/.env" ps
podman compose --env-file "$HOME/.docker-template/.env" logs -f omniroute
```

启动后访问：

- Dashboard：<http://127.0.0.1:20128>
- 健康检查：<http://127.0.0.1:20128/healthz>，正常返回 `ok`
- OpenAI 兼容接口：`http://127.0.0.1:20128/v1`

首次登录使用 `~/.docker-template/.env` 中的 `OMNIROUTE_INITIAL_PASSWORD`。登录后到 **Settings → Security** 修改密码；之后改 `~/.docker-template/.env` 不会覆盖已保存的密码。如果密码包含 `$`，在 `~/.docker-template/.env` 中用单引号包裹，例如 `OMNIROUTE_INITIAL_PASSWORD='my$pass'`，避免被 Compose 当作变量插值。

API Key 在 Dashboard 的 **Endpoints** 页面创建，然后配置到 Claude Code、Cursor、Cline 等客户端。

## 官方自托管模板（推荐新部署）

上游从 v3.8.51 起提供 `docker-compose.selfhost.yml`，由 OmniRoute + Redis 两个服务组成。本目录版本做了两点适配，方便与现有数据衔接：

- 数据挂载到 `${DOCKER_FILE_PATH}/omniroute/data`，已有命名卷部署需先迁移。
- Redis 使用独立目录 `${DOCKER_FILE_PATH}/omniroute/redis`，并且不向宿主机发布端口；限流、用量、缓存和 WebSocket ticket 都留在容器网络内。

### 启动

在 `~/.docker-template/.env` 中确认/设置：

```dotenv
REQUIRE_API_KEY=true
# 可选；留空则首次访问时在页面创建管理员
OMNIROUTE_INITIAL_PASSWORD=
# 可选；编码代理建议 8192 以上
OMNIROUTE_MEMORY_MB=2048
# 可选
DASHBOARD_PORT=20128
API_PORT=20129
LIVE_WS_PORT=20132
APP_BIND_HOST=127.0.0.1
AUTH_COOKIE_SECURE=false
```

启动：

```bash
cd ai/omniroute
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.selfhost.yml up -d
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.selfhost.yml ps
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.selfhost.yml logs -f omniroute
```

首次访问 <http://127.0.0.1:20128>：

- 如果 `OMNIROUTE_INITIAL_PASSWORD` 为空，会进入首次设置向导，在页面里创建管理员；
- 如果已填写，则用它登录。初始化完成后，再改 `~/.docker-template/.env` 不会覆盖已保存的密码。
- `REQUIRE_API_KEY=true` 时，到 **Endpoints** 创建 API Key，再配置客户端。

### 端口

| 服务 | 默认端口 | 用途 |
| --- | --- | --- |
| Dashboard | `20128` | 管理界面 |
| API | `20129` | OpenAI 兼容 `/v1`（分离端口） |
| Live WebSocket | `20132` | 实时连接 / Codex Responses bridge |

默认 `APP_BIND_HOST=127.0.0.1`，三个端口都只绑定回环地址。确需局域网访问时改为 `0.0.0.0`，同时必须保持 `REQUIRE_API_KEY=true`，并最好放在 TLS 反向代理之后。

### 从单容器切换

```bash
cd ai/omniroute

# 先按“数据与备份”备份
docker compose --env-file "$HOME/.docker-template/.env" down          # 保留宿主机数据目录
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.selfhost.yml up -d
```

两套模板二选一运行，共用 `${DOCKER_FILE_PATH}/omniroute/data`。已有命名卷部署需要先迁移，详见[根目录迁移说明](../../README.md#原有命名卷迁移)。切换前停止原容器，并核对目标目录中的 `storage.sqlite` 和 `server.env`。

## 与上游 selfhost 的差异

本目录统一通过全局配置中的 DOCKER_FILE_PATH 组织应用和 Redis 数据目录。两套模板都使用相同应用目录，切换前应停止原服务。

## 从现有容器迁移

先停止现有 `omniroute` 容器，记录其挂载信息并备份原数据。按照[根目录迁移步骤](../../README.md#原有命名卷迁移)将实际旧卷复制到 `${DOCKER_FILE_PATH}/omniroute/data`，确认数据库和密钥文件完整、目录可写后，移除旧容器，再用新 Compose 启动。模板使用固定容器名 `omniroute`，旧同名容器需要先移除。

## 配置项

以下变量都写在 `~/.docker-template/.env`：

| 变量 | 默认值 | 说明 |
| --- | --- | --- |
| `OMNIROUTE_VERSION` | `latest` | 镜像标签；生产环境建议固定版本，如 `3.8.50` |
| `OMNIROUTE_PORT` | `20128` | 单容器模板的宿主机监听端口，默认只绑定 `127.0.0.1` |
| `OMNIROUTE_INITIAL_PASSWORD` | 单容器模板必填 | 首次启动的管理员密码；自托管模板留空可走向导 |
| `OMNIROUTE_MEMORY_MB` | 单容器 `1024`，自托管 `2048` | Node/V8 堆上限；不是容器内存上限 |
| `REQUIRE_API_KEY` | 单容器空（false），自托管 `true` | 设为 `true` 后 `/v1` 接口强制 Bearer API Key |
| `OMNIROUTE_WS_BRIDGE_SECRET` | 空 | Codex Responses WebSocket bridge 共享密钥；生产环境必须设置 |
| `JWT_SECRET` | 自动生成 | 登录会话签名密钥；留空时写入 `/app/data/server.env` |
| `API_KEY_SECRET` | 自动生成 | API Key 加密密钥；留空时写入 `/app/data/server.env` |
| `STORAGE_ENCRYPTION_KEY` | 自动生成 | 供应商凭据加密密钥；留空时写入 `/app/data/server.env` |
| `TZ` | `Asia/Shanghai` | 容器时区 |

自托管模板额外使用：

| 变量 | 示例 | 说明 |
| --- | --- | --- |
| `DASHBOARD_PORT` | `20128` | Dashboard 的容器内/宿主机端口 |
| `API_PORT` | `20129` | 分离的 `/v1` API 端口 |
| `LIVE_WS_PORT` | `20132` | Live WebSocket 端口 |
| `APP_BIND_HOST` | `127.0.0.1` | 宿主机绑定地址；默认仅本机 |
| `AUTH_COOKIE_SECURE` | `false` | HTTPS 反向代理后改为 `true` |

`JWT_SECRET`、`API_KEY_SECRET`、`STORAGE_ENCRYPTION_KEY` 的规则与单容器模板相同：留空时首次启动自动生成到 `/app/data/server.env`。

### 内存设置

官方镜像默认 `OMNIROUTE_MEMORY_MB=1024`，适合 Dashboard 和轻量聊天。运行编码代理（Claude Code、Codex、Grok 等）时，堆和容器内存都要调大：

| 场景 | `OMNIROUTE_MEMORY_MB` | 容器内存建议 |
| --- | --- | --- |
| Dashboard / 轻量聊天 | `1024` | ≥ 2 GB |
| 单个编码代理 | `8192` | ≥ 10 GB |
| 两个并发的长上下文 `/v1/responses` | `10240`～`12288` | ≥ 12～16 GB |

Compose 默认不设置 `mem_limit`；需要硬限制时在对应 Compose 文件（`docker-compose.yml` 或 `docker-compose.selfhost.yml`）的 `omniroute` 服务下自行添加，例如 `mem_limit: 10g`，并确保它大于 `OMNIROUTE_MEMORY_MB`。

## 数据与备份

应用数据保存在 `${DOCKER_FILE_PATH}/omniroute/data`，包含 `storage.sqlite`、`server.env`、日志和缓存。`server.env` 保存加密密钥，必须与数据库一起备份。自托管模板的 Redis 数据位于 `${DOCKER_FILE_PATH}/omniroute/redis`。

首次启动前创建目录。镜像运行用户需要写入权限，在 Linux 上根据镜像实际 UID/GID 设置目录属主。

```bash
source "$HOME/.docker-template/.env"
mkdir -p "$DOCKER_FILE_PATH/omniroute"/{data,redis}
```

备份前停止服务，等待 SQLite 完成 WAL checkpoint。

```bash
cd ai/omniroute
source "$HOME/.docker-template/.env"
docker compose --env-file "$HOME/.docker-template/.env" stop
tar czf "omniroute-$(date +%F-%H%M).tgz" -C "$DOCKER_FILE_PATH" omniroute
docker compose --env-file "$HOME/.docker-template/.env" start
```

自托管模板在命令中加 `-f docker-compose.selfhost.yml`。恢复前停止服务并备份当前目录，将归档解压回 `DOCKER_FILE_PATH`，检查属主权限后再启动。

## 升级

```bash
cd ai/omniroute

# 先按上面的方法备份
docker compose --env-file "$HOME/.docker-template/.env" pull
docker compose --env-file "$HOME/.docker-template/.env" up -d

# 确认健康状态
docker compose --env-file "$HOME/.docker-template/.env" ps
docker compose --env-file "$HOME/.docker-template/.env" logs --tail=50 omniroute
```

`:latest` 会跟随最新的稳定版本。生产环境建议把`~/.docker-template/.env` 中的 `OMNIROUTE_VERSION` 固定为具体版本，升级时再改；需要回滚时改回旧版本并重新 `up -d`，数据卷保持不变。使用官方自托管模板时，把上面的 `docker compose` 命令换成 `docker compose -f docker-compose.selfhost.yml`。

## 安全建议

- 默认只发布到 `127.0.0.1`，不要在公网直接暴露 `20128` / `20129` / `20132`。远程访问请用 Nginx / Caddy / Traefik 做 TLS 反向代理。
- 单容器模板首次启动前务必修改 `OMNIROUTE_INITIAL_PASSWORD`；官方自托管模板可在首次访问时通过向导设置密码，或提前在 `~/.docker-template/.env` 中填好。
- 生产环境设置 `OMNIROUTE_WS_BRIDGE_SECRET`（可用 `openssl rand -base64 32` 生成）。
- 如果 API 需要对外提供，开启 `REQUIRE_API_KEY=true`，并为每个客户端单独创建 API Key。
- `~/.docker-template/.env` 含密码和密钥，不要提交到 Git；文件保存在用户目录。
- 容器以镜像内的 `node` 用户运行，没有 `privileged`、没有额外 capabilities；保持这个默认配置即可。

## 与当前运行容器的对照

| 项目 | 当前容器 | 模板 |
| --- | --- | --- |
| 镜像 | `diegosouzapw/omniroute:latest`（3.8.50） | 同镜像，可用 `OMNIROUTE_VERSION` 固定版本 |
| 容器名 | `omniroute` | `omniroute` |
| 端口 | `127.0.0.1:20128 -> 20128/tcp` | 相同，可用 `OMNIROUTE_PORT` 改宿主机端口 |
| 数据 | `${DOCKER_FILE_PATH}/omniroute/data:/app/data` | 相同宿主机目录 |
| 重启策略 | `unless-stopped` | 相同 |
| 停止宽限期 | 40 秒 | `stop_grace_period: 40s` |
| 健康检查 | 镜像内置 `node healthcheck.mjs`，探测 `/healthz` | 继承镜像健康检查 |
| 额外权限 | 无 | 无 |

当前容器是单机 SQLite 模式，单容器模板与之一致，没有引入 Redis、CLI sidecar 或其他外部依赖；官方自托管模板则增加 Redis 和 20129/20132 分离端口，适合新部署。

## 常见问题

**`docker compose up` 报 `name is already in use`**

先停止并删除旧容器（保留卷）：

```bash
docker stop omniroute
docker rm omniroute
```

**日志提示 `INITIAL_PASSWORD is not set` 或仍能用默认密码登录**

说明首次启动时没有设置初始密码：单容器模板对应 `OMNIROUTE_INITIAL_PASSWORD`，官方自托管模板也读取同一个变量（留空则走向导）。它只在首次初始化时生效；已经初始化过的数据卷需要到 Dashboard 的 **Settings → Security** 修改密码，或恢复一个未初始化的数据卷后重新启动。

**`/healthz` 返回 200，但日志说 event-loop lag**

这是应用自身的健康检查策略：`/healthz` 是轻量存活检查，事件循环繁忙时仍可能返回 200。不要在容器健康检查里改用深层的 `/api/monitoring/health`，否则 CPU 繁忙时容易被误判为 unhealthy 并重启。

**内存不足 / Node 堆 OOM**

调大`~/.docker-template/.env` 中的 `OMNIROUTE_MEMORY_MB`，同时确保容器内存大于该值。只调容器内存、不调堆上限，Node 仍会在默认 1 GB 左右耗尽。

**想改数据目录到宿主机**

见上面“如果更想用宿主机目录”。改之前先备份，避免新旧目录各有一份数据。

## 参考

- 模板来源：<https://github.com/cheaper-inference/OmniRoute>
- 项目主页：<https://github.com/diegosouzapw/OmniRoute>
- 官网：<https://omniroute.online>
- 镜像：<https://hub.docker.com/r/diegosouzapw/omniroute>
- 容器内文档：`/app/README.md`、`/app/docs/guides/DOCKER_GUIDE.md`
