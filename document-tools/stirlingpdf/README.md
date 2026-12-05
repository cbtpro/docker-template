# Stirling-PDF

Stirling-PDF 在线 PDF 工具箱，支持合并、拆分、转换、OCR、签名等操作。

## 目录与端口

| 项 | 值 |
| --- | --- |
| Compose 文件 | [`docker-compose.yml`](./docker-compose.yml) |
| 镜像 | `docker.stirlingpdf.com/stirlingtools/stirling-pdf:latest` |
| 环境变量 | `~/.docker-template/.env`；不再使用本目录 `.env.window` |
| 宿主机端口 | `${STIRLING_PDF_PORT}` → 容器 `8080` |
| 数据目录 | `${DOCKER_FILE_PATH}/stirlingpdf/StirlingPDF/` 下的 `trainingData`、`extraConfigs`、`customFiles`、`logs`、`pipeline` |

端口在 `~/.docker-template/.env` 中定义；宿主机数据根目录同样来自`~/.docker-template/.env` 的 `DOCKER_FILE_PATH`。

## 启动

```bash
cd document-tools/stirlingpdf

# 首次启动前建好数据目录（$DOCKER_FILE_PATH 来自全局配置）
source "$HOME/.docker-template/.env"
mkdir -p "$DOCKER_FILE_PATH/stirlingpdf/StirlingPDF"

# Docker（Compose v2）
docker compose --env-file "$HOME/.docker-template/.env" up -d

# Podman（本仓库约定优先使用 Podman）
podman compose --env-file "$HOME/.docker-template/.env" up -d

# 查看状态和日志
docker compose --env-file "$HOME/.docker-template/.env" ps
docker compose --env-file "$HOME/.docker-template/.env" logs -f stirling-pdf

# 停止（保留宿主机数据目录）
docker compose --env-file "$HOME/.docker-template/.env" down
```

Compose 里的数据路径使用了 `${DOCKER_FILE_PATH:?…}`，未在 `~/.docker-template/.env` 中设置该变量时会直接报错。启动后访问 `http://localhost:${STIRLING_PDF_PORT}`（端口来自`~/.docker-template/.env`，不填时默认 `9998`）。

## 配置

- `STIRLING_PDF_PORT`：宿主机端口，冲突时修改。
- `DOCKER_FILE_PATH`：宿主机数据根目录；其下的 `stirlingpdf/StirlingPDF/*` 子目录由容器使用，首次启动会自动创建。
- 需要额外 OCR 语言包时，把训练数据放到 `trainingData` 目录；需要自定义配置时放到 `extraConfigs`。
- 修改`~/.docker-template/.env` 后重新执行 `up -d`。

## 数据与备份

日志、自定义文件和 OCR 数据都在 `${DOCKER_FILE_PATH}/stirlingpdf/StirlingPDF`。备份时停止容器后打包：

```bash
cd document-tools/stirlingpdf
source "$HOME/.docker-template/.env"
docker compose --env-file "$HOME/.docker-template/.env" down
tar czf "stirlingpdf-$(date +%F).tar.gz" -C "$DOCKER_FILE_PATH/stirlingpdf" StirlingPDF
docker compose --env-file "$HOME/.docker-template/.env" up -d
```

Windows PowerShell 使用同样的全局配置路径。

## 注意事项

- 镜像较大，首次拉取需要几分钟。
- `version: '3.3'` 在 Compose v2 中会提示 obsolete，不影响启动；可以忽略。
- 默认没有身份认证，公网部署必须加反向代理认证和 TLS，不要直接把端口暴露到公网。
- 处理敏感 PDF 时注意数据留存策略；`logs` 目录可能包含文件名等信息。
