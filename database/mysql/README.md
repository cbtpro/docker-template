# MySQL 8.0 一主两从

MySQL 8.0 主从集群：`mysql-master` 为主库，`mysql-slave1`、`mysql-slave2` 为从库，附带主从初始化和自动修复脚本。

## 目录与端口

| 项 | 值 |
| --- | --- |
| Compose 文件 | [`docker-compose.yml`](./docker-compose.yml) |
| 主库 | `mysql-master`，宿主机 `3307` → 容器 `3306` |
| 从库 1 | `mysql-slave1`，宿主机 `3308` → 容器 `3306` |
| 从库 2 | `mysql-slave2`，宿主机 `3309` → 容器 `3306` |
| 数据目录 | `${DOCKER_FILE_PATH}/mysql/mysql-master`、`mysql-slave1`、`mysql-slave2` |
| 配置文件 | `${DOCKER_FILE_PATH}/mysql/config/mysql-master/my.cnf`、`init-primary.sql`，以及两个从库的 `my.cnf` |
| 初始化脚本 | [`init-replication.sh`](./init-replication.sh) |
| 自动修复脚本 | [`auto-fix-replication.sh`](./auto-fix-replication.sh) |

所有数据路径统一以全局配置中的 `DOCKER_FILE_PATH` 为基准，不再使用 `MYSQL_*_DATA_PATH` 变量。模块内旧环境文件不再作为启动配置，统一使用 `~/.docker-template/.env`。

## 启动

```bash
cd database/mysql
source "$HOME/.docker-template/.env"   # 仅供下面的 mkdir/cp 使用

# 首次启动前：创建数据/配置目录，并把仓库里的配置复制到数据目录
mkdir -p "$DOCKER_FILE_PATH/mysql"/{mysql-master,mysql-slave1,mysql-slave2}
mkdir -p "$DOCKER_FILE_PATH/mysql/config"/{mysql-master,mysql-slave1,mysql-slave2}
cp config/my.cnf "$DOCKER_FILE_PATH/mysql/config/mysql-master/my.cnf"
cp mysql-master/init-primary.sql "$DOCKER_FILE_PATH/mysql/config/mysql-master/init-primary.sql"
cp mysql-slave1/config/my.cnf "$DOCKER_FILE_PATH/mysql/config/mysql-slave1/my.cnf"
cp mysql-slave2/config/my.cnf "$DOCKER_FILE_PATH/mysql/config/mysql-slave2/my.cnf"

# Docker
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman
podman compose --env-file "$HOME/.docker-template/.env" up -d

# 查看状态（等三个容器都 healthy）
docker compose --env-file "$HOME/.docker-template/.env" ps

# 看主库日志
docker compose --env-file "$HOME/.docker-template/.env" logs -f mysql-master

# 停止（保留宿主机数据目录）
docker compose --env-file "$HOME/.docker-template/.env" down
```

Compose 里的路径使用了 `${DOCKER_FILE_PATH:?…}`，未在 `~/.docker-template/.env` 中设置该变量时会直接报错。修改仓库里的 `my.cnf` 或 `init-primary.sql` 不会自动同步到数据目录；需要重新复制并重启对应容器。

**注意**：`init-primary.sql` 只在主库数据目录首次初始化时执行；已有数据目录不会重复执行。

## 初始化主从复制

三个容器都启动并且 `mysql-master` 健康后，在 `mysql` 目录执行：

```bash
cd database/mysql
bash init-replication.sh
```

脚本会：

1. 在主库创建复制用户 `replica`；
2. 读取主库 binlog 文件名和位置；
3. 在两个从库上执行 `CHANGE MASTER TO` 并启动复制。

脚本会短暂执行 `FLUSH TABLES WITH READ LOCK`，建议在低峰期运行。执行后检查：

```bash
docker exec mysql-slave1 mysql -uroot -prootpass -e "SHOW REPLICA STATUS\G" | grep -E "Replica_IO_Running|Replica_SQL_Running"
docker exec mysql-slave2 mysql -uroot -prootpass -e "SHOW REPLICA STATUS\G" | grep -E "Replica_IO_Running|Replica_SQL_Running"
```

两项都应为 `Yes`。

## 自动检测与修复

```bash
cd database/mysql
bash auto-fix-replication.sh
tail -f replica_repair.log
```

脚本会检查两个从库的复制状态，发现 `No` 或延迟时尝试重新对齐 binlog 位置。日志写入 `database/mysql/replica_repair.log`。

## 连接

宿主机已安装 MySQL 客户端时：

```bash
mysql -h 127.0.0.1 -P 3307 -uroot -prootpass
mysql -h 127.0.0.1 -P 3308 -uroot -prootpass
mysql -h 127.0.0.1 -P 3309 -uroot -prootpass
```

没有客户端时用容器内客户端：

```bash
docker exec -it mysql-master mysql -uroot -prootpass
docker exec -it mysql-slave1 mysql -uroot -prootpass
```

默认库为 `user_db`，业务用户为 `myuser` / `secret`，复制用户为 `replica` / `replica_pass`。

## 数据与备份

数据在 `${DOCKER_FILE_PATH}/mysql` 下，配置也在同一目录。备份前先停止写入：

```bash
cd database/mysql
source "$HOME/.docker-template/.env"
docker compose --env-file "$HOME/.docker-template/.env" stop

tar czf "mysql-$(date +%F).tar.gz" -C "$DOCKER_FILE_PATH" mysql

docker compose --env-file "$HOME/.docker-template/.env" start
```

恢复时先 `down`，把 `mysql` 目录解压回 `$DOCKER_FILE_PATH/`，再 `up -d`。生产环境更推荐用 `mysqldump` 或 `xtrabackup` 做一致性备份；直接拷贝数据目录只适合停机备份。

## 注意事项

- Compose 中的 `rootpass`、`secret`、`replica_pass` 和脚本里写死的密码只适合本地/测试，生产环境必须同时修改 Compose 和两个脚本。
- 两个脚本使用 `docker exec` 和固定的容器名；用 Podman 时需要有 `docker` 命令别名，或把脚本里的 `docker` 改成 `podman`。
- `x-image-default` 默认使用 `mysql:8.0`；需要走私有仓库时修改这一行，并确保三个节点使用同一镜像版本。
- 修改 `DOCKER_FILE_PATH` 或数据路径前先迁移已有数据，否则相当于重新初始化。
