# SonarQube

SonarQube Community Edition + PostgreSQL 14，用于代码质量与安全扫描。

## 目录与端口

| 项 | 值 |
| --- | --- |
| Compose 文件 | [`docker-compose.yml`](./docker-compose.yml) |
| 应用镜像 | `sonarqube:community` |
| 数据库镜像 | `postgres:14` |
| 宿主机端口 | `9000` → 容器 `9000` |
| 访问地址 | <http://localhost:9000> |
| 数据 | `${DOCKER_FILE_PATH}/sonnar/` 下的 `postgres_data`、`sonarqube_data`、`sonarqube_extensions`、`sonarqube_logs` |

## 启动

```bash
cd code-quality/sonnar
source "$HOME/.docker-template/.env"   # 仅供下面的 mkdir/chown 使用

# Docker
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman（本仓库约定优先使用 Podman）
podman compose --env-file "$HOME/.docker-template/.env" up -d

# 查看状态
docker compose --env-file "$HOME/.docker-template/.env" ps

# 跟踪 SonarQube 日志（首次启动建议看）
docker compose --env-file "$HOME/.docker-template/.env" logs -f sonarqube

# 停止（保留数据）
docker compose --env-file "$HOME/.docker-template/.env" down
```

Compose 里的路径使用了 `${DOCKER_FILE_PATH:?…}`，未在 `~/.docker-template/.env` 中设置该变量时会直接报错。首次启动前确保 `$DOCKER_FILE_PATH/sonnar` 可写；Linux 上如果权限报错，按容器用户调整目录属主（SonarQube 通常为 `1000`，PostgreSQL 为 `999`）：

```bash
mkdir -p "$DOCKER_FILE_PATH/sonnar"/{postgres_data,sonarqube_data,sonarqube_extensions,sonarqube_logs}
sudo chown -R 1000:1000 "$DOCKER_FILE_PATH/sonnar/sonarqube_data" \
  "$DOCKER_FILE_PATH/sonnar/sonarqube_extensions" \
  "$DOCKER_FILE_PATH/sonnar/sonarqube_logs"
sudo chown -R 999:999 "$DOCKER_FILE_PATH/sonnar/postgres_data"
```

首次启动需要初始化数据库和 Elasticsearch，通常 1～3 分钟。`depends_on` 只保证启动顺序，数据库尚未就绪时 SonarQube 可能自动重启，等几分钟即可。

## 首次使用

1. 打开 <http://localhost:9000>。
2. 默认账号 `admin`，密码 `admin`；登录后按提示立即修改密码。
3. 创建项目并生成 Token，然后在待扫描项目里执行 `sonar-scanner` 或对应 CI 插件。

## Linux 启动失败

如果 SonarQube 日志出现：

```text
max virtual memory areas vm.max_map_count [65530] is too low, increase to at least [262144]
```

在宿主机执行并持久化：

```bash
echo 'vm.max_map_count=524288' | sudo tee /etc/sysctl.d/99-sonarqube.conf
sudo sysctl --system
```

然后重启：

```bash
cd code-quality/sonnar
docker compose --env-file "$HOME/.docker-template/.env" restart sonarqube
```

## 数据与备份

数据在 `${DOCKER_FILE_PATH}/sonnar` 下的 bind mount 目录里，`docker compose down` 不会删除；`down -v` 也不会删除这些宿主机目录。

备份前先停止服务，保证数据库一致：

```bash
cd code-quality/sonnar
source "$HOME/.docker-template/.env"
docker compose --env-file "$HOME/.docker-template/.env" down

tar czf "sonarqube-$(date +%F).tar.gz" -C "$DOCKER_FILE_PATH" sonnar
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

恢复时先 `down`，把 `sonnar` 目录解压回 `$DOCKER_FILE_PATH/`，再 `up -d`。

## 注意事项

- `POSTGRES_PASSWORD`、`SONAR_JDBC_PASSWORD` 在 Compose 中是明文默认值，生产环境请替换。
- 公网部署请加 TLS 反向代理和防火墙，不要直接暴露 `9000`。
- 升级前先备份数据库；跨大版本升级需查看 SonarQube 官方升级说明。
- `sonnar` 是目录名，产品名是 SonarQube。
