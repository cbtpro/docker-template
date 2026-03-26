## 打镜像tag
```shell
docker build -t mysql:8.4.5 .
```

## 根据镜像打私库镜像
```shell
docker tag mysql:8.4.5 registry.cn-hangzhou.aliyuncs.com/useful-person/mysql:8.4.5
```

## 登录到私库
```shell
docker login registry.cn-hangzhou.aliyuncs.com
```

## 推送到私库
```shell
docker push registry.cn-hangzhou.aliyuncs.com/useful-person/mysql:8.4.5
```

## 运行 docker compose

```shell
docker compose --env-file .env.unix up -d
```

chmod 644 /etc/mysql/my.cnf
