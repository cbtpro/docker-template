# Redis 7.2 集群（6 节点，3 主 3 从）

本目录的 [`docker-compose.yml`](./docker-compose.yml) 启动 6 个 Redis 节点（宿主机端口 `7001`～`7006`）和一个 `cluster-init` 初始化容器。每个主节点带一个从节点，数据持久化到 `${DOCKER_FILE_PATH}/redis/cluster-data/node-*`。

## 前置准备

仓库中没有提交 `redis-cluster.conf`，首次启动前必须在 `DOCKER_FILE_PATH` 下创建，否则 Docker 会把该路径创建成目录，Redis 启动失败。

```bash
cd database/redis
source "$HOME/.docker-template/.env"   # 仅供下面的 mkdir/cat 使用

# 1. 创建 6 个节点的数据目录
mkdir -p "$DOCKER_FILE_PATH/redis/cluster-data"/node-{1,2,3,4,5,6}

# 2. 生成最小集群配置
cat > "$DOCKER_FILE_PATH/redis/redis-cluster.conf" <<'EOF'
bind 0.0.0.0
protected-mode yes
port 6379
cluster-enabled yes
cluster-config-file nodes.conf
cluster-node-timeout 5000
appendonly yes
EOF
```

然后设置密码：把`~/.docker-template/.env` 中的 `REDIS_PASSWORD` 改成强密码（6 个节点 + `cluster-init` 共用同一个值）。未设置时 Compose 会退回 `your_strong_password_here`，只适合本地测试。例如用 `openssl rand -base64 24` 生成。

## 启动

```bash
cd database/redis

# Docker
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman（本仓库约定优先使用 Podman）
podman compose --env-file "$HOME/.docker-template/.env" up -d

# 查看容器状态
docker compose --env-file "$HOME/.docker-template/.env" ps

# 查看集群初始化结果
docker compose --env-file "$HOME/.docker-template/.env" logs -f cluster-init
```

Compose 里的路径使用了 `${DOCKER_FILE_PATH:?…}`，未在 `~/.docker-template/.env` 中设置该变量时会直接报错；新开终端执行后续命令时同样带 `--env-file`。

`cluster-init` 会等待 10 秒，然后执行 `redis-cli --cluster create`。日志出现类似下面的内容表示成功：

```text
>>> Performing hash slots allocation on 6 nodes...
[OK] All 16384 slots covered.
```

`cluster-init` 执行完会退出；`docker compose ps` 中显示 `Exited (0)` 属于正常。

> 集群已经初始化后，再次执行 `docker compose up -d` 时 `cluster-init` 会尝试重复创建集群，通常以 `Exited (1)` 结束，但不影响已经在运行的 6 个节点。看到这个退出码不需要重新初始化。

## 验证

在容器内连接，避免宿主机到容器内网 IP 的跳转问题：

```bash
# 集群状态
docker exec -it redis-node-1 redis-cli -a '你的密码' cluster info

# 节点列表（应看到 3 个 master、3 个 slave）
docker exec -it redis-node-1 redis-cli -a '你的密码' cluster nodes

# 读写测试
docker exec -it redis-node-1 redis-cli -a '你的密码' -c set foo bar
docker exec -it redis-node-1 redis-cli -a '你的密码' -c get foo
```

宿主机也可以直连：

```bash
redis-cli -c -p 7001 -a '你的密码'
```

如果宿主机客户端收到 `MOVED` 后连不上容器内网地址，说明集群通告的是容器 IP。生产环境建议使用 `host` 网络，或为每个节点设置 `cluster-announce-ip` / `cluster-announce-port`。

## 常用运维

```bash
cd database/redis

# 查看某个节点日志
docker compose --env-file "$HOME/.docker-template/.env" logs -f redis-node-1

# 重启单个节点
docker compose --env-file "$HOME/.docker-template/.env" restart redis-node-1

# 停止全部节点（保留数据）
docker compose --env-file "$HOME/.docker-template/.env" down
```

## 数据与备份

数据在 `${DOCKER_FILE_PATH}/redis/cluster-data/node-*`。停机备份：

```bash
cd database/redis
source "$HOME/.docker-template/.env"
docker compose --env-file "$HOME/.docker-template/.env" down
tar czf "redis-cluster-$(date +%F).tar.gz" -C "$DOCKER_FILE_PATH" redis
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

恢复时先 `down`，把 `redis` 目录解压回 `$DOCKER_FILE_PATH/`，再 `up -d`。

只在测试环境需要彻底重建时，才清空数据并重新初始化：

```bash
cd database/redis
source "$HOME/.docker-template/.env"
docker compose --env-file "$HOME/.docker-template/.env" down
rm -rf "$DOCKER_FILE_PATH/redis/cluster-data"/node-*
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

这会删除所有 Redis 数据，执行前确认不需要保留。

## 注意事项

- `redis-cluster.conf` 必须存在于 `$DOCKER_FILE_PATH/redis/` 且是文件；缺少时启动会失败。
- 7 处密码必须完全一致，否则节点之间无法完成握手。
- 端口 `7001`～`7006` 默认绑定 `0.0.0.0`，公网部署请加防火墙，不要直接暴露 Redis。
- 集群模式下多 key 操作需要使用相同 hash tag（如 `{user:1}:name`、`{user:1}:age`）。
- 生产环境建议至少 3 主 3 从，并配置监控、告警和定期备份。
