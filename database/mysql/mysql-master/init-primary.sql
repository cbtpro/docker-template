-- 初始化数据库和复制账号
CREATE DATABASE IF NOT EXISTS user_db;

CREATE USER IF NOT EXISTS 'replica'@'%' IDENTIFIED WITH mysql_native_password BY 'replica_pass';
GRANT REPLICATION SLAVE ON *.* TO 'replica'@'%';
CREATE USER IF NOT EXISTS 'grafana_reader'@'%' IDENTIFIED WITH mysql_native_password BY 'grafana_reader';
GRANT REPLICATION SLAVE ON *.* TO 'grafana_reader'@'%';
FLUSH PRIVILEGES;
FLUSH TABLES WITH READ LOCK;
SHOW MASTER STATUS;
