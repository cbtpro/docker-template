# 项目管理

`project-management` 收集了三套可自托管的项目管理工具。每个子目录包含一份 `docker-compose.yml` 和对应的使用文档，宿主机端口按 `28080`～`28082` 顺序分配，可以同时运行。

## 项目一览

| 项目 | 定位 | 端口 | 持久化数据 | 状态 | 文档 |
| --- | --- | --- | --- | --- | --- |
| [禅道（ZenTao）](./zentao/README.md) | 国产研发全流程管理：产品、项目、Bug、用例、发布 | `28080` | `${DOCKER_FILE_PATH}/zentao_data` | 配置完整，首次使用走安装向导 | [zentao/README.md](./zentao/README.md) |
| [OpenProject](./open-project/README.md) | 国际化项目管理：敏捷/瀑布、甘特图、Wiki、工时 | `28081` | `${DOCKER_FILE_PATH}/openproject_data`、`openproject_pgdata` | 配置完整，启动前需替换密钥和访问地址 | [open-project/README.md](./open-project/README.md) |
| [Plane](./plane/README.md) | 现代化界面：Work Items、Cycles、Modules、Pages | `28082` | `${DOCKER_FILE_PATH}/plane_pgdata`、`plane_uploads` 等 | 配置完整，启动前需替换密钥 | [plane/README.md](./plane/README.md) |

## 通用启动方式

所有项目都依赖 `~/.docker-template/.env` 中的 `DOCKER_FILE_PATH`，用于把数据放到宿主机的大容量目录。先确认这个路径存在且当前用户可写；不需要手动 `export`，Compose 会用 `--env-file` 读取。

然后启动：

```bash
# Linux / macOS
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Windows
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman（本仓库约定优先使用 Podman）
podman compose --env-file "$HOME/.docker-template/.env" up -d
```

**必须带 `--env-file`**。Compose 已使用 `${DOCKER_FILE_PATH:?…}`，缺少变量时会直接报错，不会把数据写到根目录。

换机器时，运行根目录的 `scripts/generate-env.sh` 初始化全局配置。

## 前置条件

- Docker Engine + Compose v2，或 Podman + Compose。
- `DOCKER_FILE_PATH` 指向的目录已存在并且当前用户可写。
- 宿主机端口 `28080`、`28081`、`28082` 未被占用；同时启动多套服务时注意不要改成相同的端口。
- 每套工具首次启动都需要初始化，耗时从几十秒到几分钟不等。
- 公网部署时务必加防火墙和 TLS 反向代理，不要直接暴露明文 HTTP 端口。

## 如何选择

- **需要中文界面、贴合国内研发流程（需求、任务、Bug、测试用例）**：选禅道。
- **需要国际化、甘特图、Wiki、工时与预算**：选 OpenProject。
- **偏好现代 UI 和 Issue/Cycle/Module 工作流**：选 Plane。它是三套工具里服务数量最多的（13 个容器），需要额外的消息队列和对象存储。

## 数据与备份

三套工具的数据都落在 `DOCKER_FILE_PATH` 下。备份时建议先停止对应容器，再打包数据目录。各项目的具体备份、恢复和升级命令见子目录文档：

- [禅道备份与升级](./zentao/README.md#数据与备份)
- [OpenProject 备份与升级](./open-project/README.md#数据与备份)
- [Plane 备份与升级](./plane/README.md#数据与备份)
