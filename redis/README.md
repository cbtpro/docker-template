以下是一个支持 Redis 集群（Redis Cluster）模式的 `docker-compose.yml` 配置，包含数据持久化、自定义配置文件、密码保护以及集群节点自动发现功能：

```yaml
version: '3.8'

services:
  redis-node-1:
    image: redis:7.2-alpine
    container_name: redis-node-1
    restart: always
    ports:
      - "7001:6379"
    volumes:
      - ./cluster-data/node-1:/data
      - ./redis-cluster.conf:/usr/local/etc/redis/redis.conf
    command: 
      - redis-server 
      - /usr/local/etc/redis/redis.conf
      - --cluster-enabled yes
      - --cluster-config-file nodes.conf
      - --cluster-node-timeout 5000
      - --requirepass $${REDIS_PASSWORD}
      - --masterauth $${REDIS_PASSWORD}
    environment:
      - REDIS_PASSWORD=your_strong_password_here
    networks:
      - redis-cluster-net

  redis-node-2:
    image: redis:7.2-alpine
    container_name: redis-node-2
    restart: always
    ports:
      - "7002:6379"
    volumes:
      - ./cluster-data/node-2:/data
      - ./redis-cluster.conf:/usr/local/etc/redis/redis.conf
    command: 
      - redis-server 
      - /usr/local/etc/redis/redis.conf
      - --cluster-enabled yes
      - --cluster-config-file nodes.conf
      - --cluster-node-timeout 5000
      - --requirepass $${REDIS_PASSWORD}
      - --masterauth $${REDIS_PASSWORD}
    environment:
      - REDIS_PASSWORD=your_strong_password_here
    networks:
      - redis-cluster-net

  redis-node-3:
    image: redis:7.2-alpine
    container_name: redis-node-3
    restart: always
    ports:
      - "7003:6379"
    volumes:
      - ./cluster-data/node-3:/data
      - ./redis-cluster.conf:/usr/local/etc/redis/redis.conf
    command: 
      - redis-server 
      - /usr/local/etc/redis/redis.conf
      - --cluster-enabled yes
      - --cluster-config-file nodes.conf
      - --cluster-node-timeout 5000
      - --requirepass $${REDIS_PASSWORD}
      - --masterauth $${REDIS_PASSWORD}
    environment:
      - REDIS_PASSWORD=your_strong_password_here
    networks:
      - redis-cluster-net

  redis-node-4:
    image: redis:7.2-alpine
    container_name: redis-node-4
    restart: always
    ports:
      - "7004:6379"
    volumes:
      - ./cluster-data/node-4:/data
      - ./redis-cluster.conf:/usr/local/etc/redis/redis.conf
    command: 
      - redis-server 
      - /usr/local/etc/redis/redis.conf
      - --cluster-enabled yes
      - --cluster-config-file nodes.conf
      - --cluster-node-timeout 5000
      - --requirepass $${REDIS_PASSWORD}
      - --masterauth $${REDIS_PASSWORD}
    environment:
      - REDIS_PASSWORD=your_strong_password_here
    networks:
      - redis-cluster-net

  redis-node-5:
    image: redis:7.2-alpine
    container_name: redis-node-5
    restart: always
    ports:
      - "7005:6379"
    volumes:
      - ./cluster-data/node-5:/data
      - ./redis-cluster.conf:/usr/local/etc/redis/redis.conf
    command: 
      - redis-server 
      - /usr/local/etc/redis/redis.conf
      - --cluster-enabled yes
      - --cluster-config-file nodes.conf
      - --cluster-node-timeout 5000
      - --requirepass $${REDIS_PASSWORD}
      - --masterauth $${REDIS_PASSWORD}
    environment:
      - REDIS_PASSWORD=your_strong_password_here
    networks:
      - redis-cluster-net

  redis-node-6:
    image: redis:7.2-alpine
    container_name: redis-node-6
    restart: always
    ports:
      - "7006:6379"
    volumes:
      - ./cluster-data/node-6:/data
      - ./redis-cluster.conf:/usr/local/etc/redis/redis.conf
    command: 
      - redis-server 
      - /usr/local/etc/redis/redis.conf
      - --cluster-enabled yes
      - --cluster-config-file nodes.conf
      - --cluster-node-timeout 5000
      - --requirepass $${REDIS_PASSWORD}
      - --masterauth $${REDIS_PASSWORD}
    environment:
      - REDIS_PASSWORD=your_strong_password_here
    networks:
      - redis-cluster-net

  # 集群初始化容器（执行后自动退出）
  cluster-init:
    image: redis:7.2-alpine
    depends_on:
      - redis-node-1
      - redis-node-2
      - redis-node-3
      - redis-node-4
      - redis-node-5
      - redis-node-6
    command:
      - sh
      - -c
      - |
        sleep 10
        echo "yes" | redis-cli --cluster create 
          redis-node-1:6379 
          redis-node-2:6379 
          redis-node-3:6379 
          redis-node-4:6379 
          redis-node-5:6379 
          redis-node-6:6379 
          --cluster-replicas 1 
          -a $${REDIS_PASSWORD}
    environment:
      - REDIS_PASSWORD=your_strong_password_here
    networks:
      - redis-cluster-net

networks:
  redis-cluster-net:
    driver: bridge
```

### 使用说明：

1. **集群架构**：
   - 6个节点组成集群（3主3从）
   - 每个主节点有1个从节点（`--cluster-replicas 1`）

2. **准备工作**：
   ```bash
   # 创建数据目录
   mkdir -p cluster-data/{node-1,node-2,node-3,node-4,node-5,node-6}
   
   # 下载集群配置文件
   wget https://raw.githubusercontent.com/redis/redis/7.2/redis.conf -O redis-cluster.conf
   ```

3. **重要配置**（redis-cluster.conf）：
   ```conf
   bind 0.0.0.0
   protected-mode yes
   port 6379
   cluster-enabled yes
   cluster-config-file nodes.conf
   cluster-node-timeout 5000
   appendonly yes
   ```

4. **启动集群**：
   ```bash
   docker-compose up -d
   # 查看集群初始化日志
   docker logs redis-cluster_cluster-init_1
   ```

5. **验证集群**：
   ```bash
   # 连接到任意节点
   redis-cli -c -p 7001 -a your_strong_password_here
   
   # 查看集群信息
   CLUSTER INFO
   CLUSTER NODES
   ```

### 生产建议：

1. **网络优化**：
   - 使用自定义网络提高性能
   - 考虑使用`host`网络模式减少NAT开销

2. **安全加固**：
   ```conf
   # 在redis-cluster.conf中添加
   rename-command FLUSHDB ""
   rename-command FLUSHALL ""
   rename-command CONFIG ""
   ```

3. **监控**：
   - 为每个节点添加健康检查
   - 配置Redis Exporter + Prometheus监控

4. **扩展性**：
   - 水平扩展时确保主节点数为奇数（3/5/7）
   - 每个主节点建议配置1-2个从节点

5. **备份**：
   ```yaml
   # 可以添加定期备份服务
   redis-backup:
     image: redis
     volumes:
       - ./backups:/backups
     command: redis-cli --rdb /backups/dump.rdb -a $${REDIS_PASSWORD}
     depends_on:
       - redis-node-1
   ```