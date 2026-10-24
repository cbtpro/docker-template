# 消息队列

当前仓库没有独立部署的消息队列服务。Plane 使用的 RabbitMQ 是 `project-management/plane/docker-compose.yml` 的内部依赖，随 Plane 一起启动，不需要单独维护。

后续新增 RabbitMQ、Kafka、NATS 等独立服务时放在本目录，并遵循根 README 的约定：

- 数据目录使用 `${DOCKER_FILE_PATH:?DOCKER_FILE_PATH is not set}/message-queue/<服务名>`；
- 在模块 README 中写清端口、默认账号、启动/停止/备份命令；
- 在根 README 的分类索引中登记。
