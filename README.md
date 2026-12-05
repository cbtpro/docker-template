# docker-template

常用的 Docker / Podman 一键部署配置集合。所有 Compose 文件兼容 Podman，优先使用 Podman 启动。仓库按用途分类，每个分类下可以放多个独立模块。

## 目录分类

| 分类 | 目录 | 包含的模块 |
| --- | --- | --- |
| AI | [ai/](./ai/) | [FastGPT](./ai/fastgpt/README.md)、[One API](./ai/one-api/README.md)、[OmniRoute](./ai/omniroute/README.md)、[Next AI Draw.io](./ai/next-ai-draw-io/README.md) |
| 项目管理 | [project-management/](./project-management/README.md) | [禅道](./project-management/zentao/README.md)、[OpenProject](./project-management/open-project/README.md)、[Plane](./project-management/plane/README.md) |
| 数据库 | [database/](./database/) | [MySQL 主从集群](./database/mysql/README.md)、[Redis 集群](./database/redis/README.md) |
| 消息队列 | [message-queue/](./message-queue/README.md) | 暂无独立服务；Plane 内置 RabbitMQ |
| 监控 | [monitoring/](./monitoring/) | [Grafana](./monitoring/grafana/README.md) |
| 代码质量 | [code-quality/](./code-quality/) | [SonarQube](./code-quality/sonnar/README.md) |
| 文档工具 | [document-tools/](./document-tools/) | [Stirling-PDF](./document-tools/stirlingpdf/README.md) |
| 虚拟化 | [virtualization/](./virtualization/) | [Docker macOS](./virtualization/osx/README.md) |

仓库按用途分类；模块的数据路径仍由 `${DOCKER_FILE_PATH}` 决定，已有数据继续按原路径使用，不需要迁移。

## 通用约定

### 全局配置

所有模板统一从 `~/.docker-template/.env` 读取配置。仓库中的 [`.env.template`](./.env.template) 是变量说明与默认值样板，本机路径和密钥保存在用户目录。

在仓库根目录执行以下命令。脚本需要 Bash、awk 和 OpenSSL，Windows 可在 Git Bash 中运行。

```bash
./scripts/generate-env.sh       # macOS / Linux
./scripts/generate-env.sh win   # Windows，默认数据根目录 D:/docker_files
```

首次初始化时，如果仓库存在对应平台的旧 `.env.unix` / `.env.win`，脚本会导入其变量。已有全局文件时只补齐缺失项，并在旁边备份原文件。已有值（包括空值）优先保留。新补充的 OmniRoute 和 Redis 密钥随机生成，请按实际部署检查后再启动。

编辑 `~/.docker-template/.env`，设置持久化根目录和所用模块的配置。不要将本机全局文件、备份或密钥提交到仓库。

```dotenv
# 绝对路径，不使用 ~。Windows 可填写 D:/docker_files。
DOCKER_FILE_PATH=/Volumes/WD_BLACK/docker/docker_files
TZ=Asia/Shanghai

# 模块配置示例
NEXT_AI_DRAW_IO_PORT=13000
NEXT_AI_DRAW_IO_PROVIDER=openai
NEXT_AI_DRAW_IO_MODEL=gpt-4o
NEXT_AI_DRAW_IO_OPENAI_API_KEY='填写实际密钥'
NEXT_AI_DRAW_IO_OPENAI_BASE_URL=https://api.openai.com/v1
```

全局文件供 Compose 解析，变量须被 Compose 引用或通过 `environment` 映射才会进入容器。默认值使用 `${VAR:-fallback}`，必填值使用 `${VAR:?message}`。不要使用 `${VAR:fallback}`。密钥包含 `$` 时使用单引号包裹以避免插值。建议用实际绝对路径配置 `DOCKER_FILE_PATH`，减少多层引用。

进入模块目录后，所有 Compose 操作都显式指定全局文件。

```bash
cd database/mysql
docker compose --env-file "$HOME/.docker-template/.env" config --quiet
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

Podman 把 `docker compose` 换成 `podman compose`。Windows PowerShell 也使用 `"$HOME/.docker-template/.env"`。Compose 的 `--env-file` 不会自动把变量导出到当前 shell，准备目录或备份时可在 Bash 中读取不含 shell 特殊内容的配置，或手工设置 `DOCKER_FILE_PATH`。运行完整的 `config` 会显示展开后的配置和密钥，请勿公开输出。

旧的仓库环境文件只作为首次初始化时的导入来源。切换配置后先检查数据根目录和账号是否与原部署一致，再重新创建容器。

### 数据目录

所有 bind mount 的宿主机路径统一以 `DOCKER_FILE_PATH` 开头，包括数据目录和需要持久化的配置文件。FastGPT 的数据库/对象存储和 OmniRoute 数据也使用该根目录。`/var/run/docker.sock`、`/tmp/.X11-unix` 等系统路径保持原样，这些系统接口保留其实际路径。FastGPT 的内联 `configs` 配置由 Compose 生成。

### 原有命名卷迁移

FastGPT 和 OmniRoute 从命名卷切换为下表中的宿主机目录。已有部署必须先停止相关服务，找到实际旧卷并复制数据、保留文件属主，再用新模板启动。仅修改配置不会自动迁移数据，空目录会触发应用重新初始化。

| 原卷标识 | 新目录（相对 DOCKER_FILE_PATH） |
| --- | --- |
| FastGPT `fastgpt-pg` | `fastgpt/postgres` |
| FastGPT `fastgpt-mongo` | `fastgpt/mongo` |
| FastGPT `fastgpt-redis` | `fastgpt/redis` |
| FastGPT `fastgpt-minio` | `fastgpt/minio` |
| FastGPT `fastgpt-aiproxy_pg` | `fastgpt/aiproxy-postgres` |
| `omniroute-data` | `omniroute/data` |
| `omniroute-redis-data` | `omniroute/redis` |

FastGPT 实际卷名通常带 Compose 项目前缀，请用 `docker volume ls` 和旧容器的挂载信息核对。以 OmniRoute 为例，先停止原容器，然后复制到空的目标目录。

```bash
# 在 shell 中设置与全局文件相同的绝对路径
DOCKER_FILE_PATH=/实际的数据根目录
mkdir -p "$DOCKER_FILE_PATH/omniroute/data"
docker run --rm --user 0 \
  -v omniroute-data:/source:ro \
  -v "$DOCKER_FILE_PATH/omniroute/data:/target" \
  alpine sh -c 'cp -a /source/. /target/'
```

复制后核对数据和 UID/GID 写入权限。OmniRoute 的 `storage.sqlite` 与 `server.env` 必须一起迁移。数据库的数据目录需在停机状态下复制。确认新挂载正常后再自行处理旧卷。

### 新增模板规范（包括 AI 创建模板）

新增模板时，按以下规则配置和检查持久化卷。

1. **读取全局配置**。启动、停止、日志、升级和校验命令统一带 `--env-file "$HOME/.docker-template/.env"`。将新增变量的说明和默认值补入根目录 `.env.template`，并在模块文档中说明如何追加到全局文件。
2. **统一宿主机路径**。应用数据、配置、缓存和日志等需要挂载的目录使用 `${DOCKER_FILE_PATH:?DOCKER_FILE_PATH is not set}/<模块名>/<用途>`。全局配置中的 `DOCKER_FILE_PATH` 必须是绝对路径。避免硬编码本机用户名、磁盘路径，或将运行数据写入仓库相对目录。
3. **确认容器目标路径**。先核对上游文档、Dockerfile 或应用源码，确定实际读写目录和容器运行用户。仅挂载应用实际使用的目录，避免覆盖镜像中的程序、依赖或静态资源。挂载文件前创建真实配置文件，防止 Compose 将缺失文件创建成目录。
4. **交代准备和权限**。模块 README 必须列出完整挂载关系、首次创建目录或复制配置文件的命令，以及容器 UID/GID 对应的写入权限要求。说明挂载内容属于业务数据、配置还是缓存，并记录图表等用户内容的实际保存和备份方式。
5. **说明特殊挂载**。新增模板优先使用上述 bind mount 约定。确需命名卷、系统 socket 或设备路径时，在模块文档中说明依据和用途。
6. **验证最终配置**。使用 Compose 的 `config` 命令检查变量展开后的宿主机路径、容器目标路径和读写权限配置。缺少 `DOCKER_FILE_PATH` 时必须报错。同步更新根目录模块索引和模块 README。

例如，Next AI Draw.io 的缓存卷使用以下配置。

```yaml
services:
  next-ai-draw-io:
    volumes:
      - "${DOCKER_FILE_PATH:?DOCKER_FILE_PATH is not set}/next-ai-draw-io/cache:/app/.next/cache"
```

从模块目录读取全局配置并校验。

```bash
docker compose --env-file "$HOME/.docker-template/.env" config --quiet
```

检查具体挂载路径可运行同样命令并去掉 `--quiet`。完整展开结果可能包含密钥，检查时避免将其提交或公开。

### 容器引擎

Compose 文件同时兼容 Docker 和 Podman，命令差别仅在于 `docker compose` / `podman compose`。本仓库约定优先使用 Podman。

### 命令约定

下面所有命令都从仓库根目录开始，先 `cd` 进入对应模块目录。停止服务时，`down` 默认只删除容器和网络，不删除数据；**不要**随意使用 `down -v`，除非确认要删除命名卷。

少数首次准备/备份命令需要 `$DOCKER_FILE_PATH` 这个 shell 变量，文档里会用：

```bash
source "$HOME/.docker-template/.env"
```

它只是为了给当前 shell 提供路径变量；Compose 命令仍然显式带 `--env-file`，不依赖 shell 导出。

## AI

### Next AI Draw.io

通过对话生成和编辑 draw.io 图表，采用官方预构建镜像，默认访问地址为 <http://localhost:13000>。本模块使用用户目录的 `~/.docker-template/.env`，配置变量以 `NEXT_AI_DRAW_IO_` 开头，缓存挂载到 `${DOCKER_FILE_PATH}/next-ai-draw-io/cache`。将 [`.env.template`](./.env.template) 中对应配置段添加到全局文件后填写模型接口配置。

```bash
cd ai/next-ai-draw-io
podman compose --env-file "$HOME/.docker-template/.env" up -d
# Docker 用户将 podman compose 换成 docker compose
```

详细配置、启动和升级说明见 [Next AI Draw.io 文档](./ai/next-ai-draw-io/README.md)。


### FastGPT

基于官方 PG 版本 Compose 改造，包含以下服务：

- `fastgpt-app`（FastGPT 主服务）、`fastgpt-pg`（PG 向量库）、`fastgpt-mongo`、`fastgpt-redis`、`fastgpt-minio`（对象存储）
- `fastgpt-code-sandbox`（代码沙盒）、`fastgpt-mcp-server`、`fastgpt-plugin`（插件服务）
- `opensandbox-server`（沙盒控制器）、`fastgpt-volume-manager`（卷管理）
- `fastgpt-aiproxy` + `fastgpt-aiproxy-pg`（AI 代理）

端口在`~/.docker-template/.env` 中配置：`FASTGPT_PORT=3100`、`MINIO_API_PORT=9100`、`MINIO_CONSOLE_PORT=9101`、`MCP_PORT=3103`，不填时 Compose 使用同样的默认值。启动前按需修改各服务的默认账密和 Token。

```bash
cd ai/fastgpt
source "$HOME/.docker-template/.env"

# 首次启动前：复制 config.json 到数据目录
mkdir -p "$DOCKER_FILE_PATH/fastgpt"
cp config.json "$DOCKER_FILE_PATH/fastgpt/config.json"

# Docker
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml up -d

# Podman
podman compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml up -d

# 查看状态 / 日志
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml ps
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml logs -f fastgpt-app

# 停止
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.pg.yml down
```

访问 <http://localhost:3100>。首次启动需要拉取多个大镜像，等待时间较长。详细说明见 [ai/fastgpt/README.md](./ai/fastgpt/README.md)。

官方文档：<https://doc.fastgpt.io/zh-CN/docs/self-host/deploy/docker>

### One API

OpenAI 接口管理及分发系统，宿主机端口 3000，数据存 `${DOCKER_FILE_PATH}/one-api/data`。

```bash
cd ai/one-api
docker compose --env-file "$HOME/.docker-template/.env" up -d
docker compose --env-file "$HOME/.docker-template/.env" logs -f
```

访问 <http://localhost:3000>，默认管理员 `root` / `123456`，登录后立即修改密码。详细说明见 [ai/one-api/README.md](./ai/one-api/README.md)。

### OmniRoute

统一 LLM 网关，兼容 OpenAI `/v1`。目录里有两套模板：单容器模板（Dashboard/API 共用 20128，单机 SQLite）和官方自托管模板（额外 Redis，Dashboard/API/WS 使用 20128/20129/20132 分离端口）。两者都使用 `${DOCKER_FILE_PATH}/omniroute/data`，二选一启动。

两套模板都只读`~/.docker-template/.env`。单容器模板：

```bash
cd ai/omniroute
# 先确认 ~/.docker-template/.env 中已设置 OMNIROUTE_INITIAL_PASSWORD
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

官方自托管模板（推荐新部署，使用前先停掉单容器模板）：

```bash
cd ai/omniroute
# 至少确认 REQUIRE_API_KEY=true；需要固定首次密码时填 OMNIROUTE_INITIAL_PASSWORD
docker compose --env-file "$HOME/.docker-template/.env" -f docker-compose.selfhost.yml up -d
```

访问 <http://127.0.0.1:20128>，API 地址为 `http://127.0.0.1:20128/v1`（自托管模板的分离 API 为 `http://127.0.0.1:20129/v1`），API Key 在 Dashboard 的 **Endpoints** 页面创建。默认只监听本机回环地址，远程访问请走反向代理。运行编码代理时把 `OMNIROUTE_MEMORY_MB` 调到 8192 以上，并给容器留足内存。迁移、备份、恢复和升级见 [ai/omniroute/README.md](./ai/omniroute/README.md)。

## 项目管理（project-management）

| 项目 | 定位 | 端口 | 数据目录 |
| --- | --- | --- | --- |
| 禅道（ZenTao） | 国产研发全流程管理：产品、项目、Bug、用例、发布 | 28080 | `${DOCKER_FILE_PATH}/zentao_data` |
| OpenProject | 国际化项目管理：敏捷/瀑布、甘特图、Wiki、工时 | 28081 | `${DOCKER_FILE_PATH}/openproject_data`、`openproject_pgdata` |
| Plane | 现代化界面：Work Items、Cycles、Modules、Pages | 28082 | `${DOCKER_FILE_PATH}/plane_pgdata`、`plane_uploads` 等 |

三套工具都依赖全局配置的 `DOCKER_FILE_PATH`，启动前先确认路径存在且可写。下面三条命令依次执行（也可以分别进入对应目录单独执行）：

```bash
# 禅道
cd project-management/zentao
docker compose --env-file "$HOME/.docker-template/.env" up -d

# OpenProject
cd ../open-project
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Plane
cd ../plane
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman 把 docker compose 换成 podman compose
```

访问地址分别是 <http://localhost:28080>、<http://localhost:28081>、<http://localhost:28082>。首次启动需要初始化，各项目的安装向导、默认账号、备份和升级见子目录文档：

- [禅道](./project-management/zentao/README.md)
- [OpenProject](./project-management/open-project/README.md)
- [Plane](./project-management/plane/README.md)

## 数据库

### MySQL 主从集群

MySQL 8.0，一主两从，宿主机端口 3307（主）/ 3308 / 3309（从）。数据目录统一为 `${DOCKER_FILE_PATH}/mysql/mysql-master`、`mysql-slave1`、`mysql-slave2`，配置文件在 `${DOCKER_FILE_PATH}/mysql/config`。附带脚本：

- `init-replication.sh`：初始化主从复制
- `auto-fix-replication.sh`：主从同步自动检测与修复

```bash
cd database/mysql

# 首次启动前按 database/mysql/README.md 创建目录并复制 my.cnf / init-primary.sql
docker compose --env-file "$HOME/.docker-template/.env" up -d

# 等三个容器 healthy 后初始化复制
bash init-replication.sh

# 检查并自动修复
bash auto-fix-replication.sh

# 查看状态 / 停止
docker compose --env-file "$HOME/.docker-template/.env" ps
docker compose --env-file "$HOME/.docker-template/.env" down
```

默认主库账号 `root` / `rootpass`，业务库 `user_db`，业务用户 `myuser` / `secret`。这些默认值只适合本地测试，生产环境需同时修改 Compose 和脚本中的密码。详细说明见 [database/mysql/README.md](./database/mysql/README.md)。

### Redis 集群

Redis 7.2，6 节点（3 主 3 从），宿主机端口 7001 ～ 7006，自带集群初始化容器，首次 `up -d` 后自动完成集群创建。数据在 `${DOCKER_FILE_PATH}/redis/cluster-data/node-*`，配置为 `${DOCKER_FILE_PATH}/redis/redis-cluster.conf`。

```bash
cd database/redis
source "$HOME/.docker-template/.env"

# 首次启动前必须创建数据目录和 redis-cluster.conf
mkdir -p "$DOCKER_FILE_PATH/redis/cluster-data"/node-{1,2,3,4,5,6}
# redis-cluster.conf 的完整内容见 database/redis/README.md

# 密码从全局配置 的 REDIS_PASSWORD 读取
docker compose --env-file "$HOME/.docker-template/.env" up -d

# 查看初始化结果，出现 "All 16384 slots covered" 即成功
docker compose --env-file "$HOME/.docker-template/.env" logs -f cluster-init
```

详细配置、验证、重建和备份命令见 [database/redis/README.md](./database/redis/README.md)。

## 消息队列

当前没有独立部署的消息队列服务。Plane 使用的 RabbitMQ 是 `project-management/plane/docker-compose.yml` 的内部依赖，随 Plane 一起启动，不需要单独维护。

后续新增 RabbitMQ、Kafka、NATS 等独立服务时放在 `message-queue/`，并遵循统一的数据目录和文档约定。说明见 [message-queue/README.md](./message-queue/README.md)。

## 监控

### Grafana

宿主机端口 11000，数据目录 `${DOCKER_FILE_PATH}/grafana/data`，配置文件 `${DOCKER_FILE_PATH}/grafana/config/custom.ini`，默认账号 `admin` / `admin`。

```bash
cd monitoring/grafana
source "$HOME/.docker-template/.env"
mkdir -p "$DOCKER_FILE_PATH/grafana/data" "$DOCKER_FILE_PATH/grafana/config"
cp config/custom.ini "$DOCKER_FILE_PATH/grafana/config/custom.ini"
docker compose --env-file "$HOME/.docker-template/.env" up -d
docker compose --env-file "$HOME/.docker-template/.env" logs -f grafana
```

访问 <http://localhost:11000>。Linux 上如果数据目录权限不足，执行 `sudo chown -R 472:472 "$DOCKER_FILE_PATH/grafana/data"` 后重启。详细说明见 [monitoring/grafana/README.md](./monitoring/grafana/README.md)。

## 代码质量

### SonarQube

SonarQube 社区版 + PostgreSQL 14，宿主机端口 9000，默认账号 `admin` / `admin`。数据保存在 `${DOCKER_FILE_PATH}/sonnar` 下的 `postgres_data`、`sonarqube_data`、`sonarqube_extensions`、`sonarqube_logs`。

```bash
cd code-quality/sonnar
docker compose --env-file "$HOME/.docker-template/.env" up -d
docker compose --env-file "$HOME/.docker-template/.env" logs -f sonarqube
```

首次启动需要 1～3 分钟。Linux 上如果报 `vm.max_map_count` 过低：

```bash
echo 'vm.max_map_count=524288' | sudo tee /etc/sysctl.d/99-sonarqube.conf
sudo sysctl --system
cd code-quality/sonnar
docker compose --env-file "$HOME/.docker-template/.env" restart sonarqube
```

访问 <http://localhost:9000>。`docker compose down` 保留数据。详细说明见 [code-quality/sonnar/README.md](./code-quality/sonnar/README.md)。

## 文档工具

### Stirling-PDF

端口由 `~/.docker-template/.env` 中的 `STIRLING_PDF_PORT` 定义，默认 9998；数据目录为 `${DOCKER_FILE_PATH}/stirlingpdf/StirlingPDF`。

```bash
cd document-tools/stirlingpdf
docker compose --env-file "$HOME/.docker-template/.env" up -d
docker compose --env-file "$HOME/.docker-template/.env" logs -f stirling-pdf
```

首次启动前可先建目录：

```bash
source "$HOME/.docker-template/.env"
mkdir -p "$DOCKER_FILE_PATH/stirlingpdf/StirlingPDF"
```

访问 `http://localhost:${STIRLING_PDF_PORT}`。详细说明见 [document-tools/stirlingpdf/README.md](./document-tools/stirlingpdf/README.md)。

## 虚拟化

### Docker macOS

基于 `sickcodes/docker-osx` 构建，在容器中运行 macOS。需要 Linux 宿主机支持 KVM（`/dev/kvm`），macOS 上的 Docker Desktop 不能运行。SSH 映射到宿主机 50922 端口。

```bash
cd virtualization/osx
docker compose --env-file "$HOME/.docker-template/.env" up -d --build
docker compose --env-file "$HOME/.docker-template/.env" logs -f
```

首次启动要从 Recovery 安装 macOS，耗时较长。详细说明和限制见 [virtualization/osx/README.md](./virtualization/osx/README.md)。

## 注意事项

- 公网部署时请配置防火墙和 TLS 反向代理，不要直接暴露明文 HTTP 端口。
- 各服务镜像中的默认密码仅适用于本地/测试环境，生产环境请替换为强密码。
- 修改 `DOCKER_FILE_PATH` 或升级到本版路径前，先迁移已有数据目录，否则相当于全新安装。旧位置包括：`one-api/data`、`~/docker/grafana_data`、`redis/cluster-data` 与 `redis/redis-cluster.conf`、`mysql/.env.*` 指向的目录、`sonnar` 旧相对目录、`stirlingpdf` 的旧 `STIRLING_PDF_HOME`、`fastgpt/config.json`。
- 部分服务首次启动需要初始化（数据库、集群等），耗时从几十秒到几分钟不等，可用 `logs -f` 观察进度。
- `docker compose down` 默认保留 bind mount 和命名卷；`down -v` 会删除命名卷，执行前确认数据已备份。
- `~/.docker-template/.env` 含密码和密钥，不要提交到 Git；模块下遗留的 `.env`、`.env.window` 不再作为配置入口，迁移到全局文件后建议删除，并且不要提交。
