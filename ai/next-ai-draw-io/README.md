# Next AI Draw.io

通过自然语言生成、修改 draw.io 图表，也支持上传图片、PDF 和文本辅助绘图。本模板采用项目中文说明中的预构建镜像。[官方中文说明](https://github.com/huangsizhou/next-ai-draw-io/blob/main/docs/README_CN.md)

## 配置

本模块默认从用户目录的 `~/.docker-template/.env` 读取配置。首次使用时创建目录和文件，将仓库 [`.env.template`](../../.env.template) 中的 Next AI Draw.io 配置段追加到该文件，然后编辑所需变量，并设置 `DOCKER_FILE_PATH`。

```bash
mkdir -p "$HOME/.docker-template"
touch "$HOME/.docker-template/.env"
chmod 700 "$HOME/.docker-template"
chmod 600 "$HOME/.docker-template/.env"
```

| 变量 | 默认值 | 用途 |
| --- | --- | --- |
| `DOCKER_FILE_PATH` | 必填 | 宿主机持久化根目录，使用绝对路径 |
| `NEXT_AI_DRAW_IO_VERSION` | `latest` | 镜像标签，可指定版本 |
| `NEXT_AI_DRAW_IO_PORT` | `13000` | 宿主机端口，仅绑定本机 |
| `NEXT_AI_DRAW_IO_PROVIDER` | `openai` | 模型提供商 |
| `NEXT_AI_DRAW_IO_MODEL` | `gpt-4o` | 模型名称，需与提供商匹配 |
| `NEXT_AI_DRAW_IO_OPENAI_API_KEY` | 空 | OpenAI 或兼容服务的密钥 |
| `NEXT_AI_DRAW_IO_OPENAI_BASE_URL` | `https://api.openai.com/v1` | OpenAI 兼容服务地址 |
| `NEXT_AI_DRAW_IO_ACCESS_CODE_LIST` | 空 | 访问密码，多个密码用逗号分隔 |

模板通过 `AI_MODELS_CONFIG` 显式发布一个名为 `Global` 的服务端模型，使用全局配置中的 PROVIDER、MODEL 和对应密钥。打开页面后选择该服务端模型即可使用服务器密钥。当前上游版本只配置单个 `AI_MODEL` 时，`/api/server-models` 可能返回空列表，界面会引导用户配置个人密钥。若浏览器保留了个人模型选择，请切换回 `Global` 下的模型。

默认使用 OpenAI 兼容接口。填写密钥、模型和接口地址即可连接已有的 One API、OmniRoute 或其他兼容服务。容器中的 `localhost` 指向容器自身，在 Docker Desktop 上连接宿主机服务可使用 `http://host.docker.internal:3000/v1`，端口按实际服务调整。

模板也传入以下提供商的配置。切换时同时修改 `NEXT_AI_DRAW_IO_PROVIDER`、`NEXT_AI_DRAW_IO_MODEL` 和对应变量。

| 提供商 | 配置变量 |
| --- | --- |
| `anthropic` | `NEXT_AI_DRAW_IO_ANTHROPIC_API_KEY` |
| `google` | `NEXT_AI_DRAW_IO_GOOGLE_API_KEY` |
| `deepseek` | `NEXT_AI_DRAW_IO_DEEPSEEK_API_KEY` |
| `ollama` | `NEXT_AI_DRAW_IO_OLLAMA_BASE_URL`，默认 `http://host.docker.internal:11434/api` |

Podman 或 Linux 环境请把接口地址改为容器实际可访问的地址。需要其他提供商或额外参数时，按官方配置指南补充 Compose 的 `environment` 映射。全局配置使用模块前缀，Compose 会将其映射为应用所需的变量名。[官方环境变量示例](https://github.com/huangsizhou/next-ai-draw-io/blob/main/env.example)

## 启动与管理

以下命令从仓库根目录开始执行。

```bash
cd ai/next-ai-draw-io

# 首次启动前创建缓存目录
source "$HOME/.docker-template/.env"
mkdir -p "$DOCKER_FILE_PATH/next-ai-draw-io/cache"
# 镜像以 UID/GID 1001:1001 运行，Linux 上需确保目录可写
# sudo chown -R 1001:1001 "$DOCKER_FILE_PATH/next-ai-draw-io/cache"

# Podman
podman compose --env-file "$HOME/.docker-template/.env" up -d

# Docker
docker compose --env-file "$HOME/.docker-template/.env" up -d

# 状态和日志
docker compose --env-file "$HOME/.docker-template/.env" ps
docker compose --env-file "$HOME/.docker-template/.env" logs -f

# 升级
docker compose --env-file "$HOME/.docker-template/.env" pull
docker compose --env-file "$HOME/.docker-template/.env" up -d

# 停止
docker compose --env-file "$HOME/.docker-template/.env" down
```

打开 <http://localhost:13000>，输入配置的访问密码后，用自然语言描述需要的图表。修改端口后使用对应地址。Windows PowerShell 同样可以使用上述 Docker 命令。

容器缓存目录 `/app/.next/cache` 挂载到 `${DOCKER_FILE_PATH}/next-ai-draw-io/cache`，宿主机路径来自全局配置，缺少 `DOCKER_FILE_PATH` 时 Compose 会报错。该目录保存 Next.js 运行缓存，图表请通过界面导出保存。默认编辑器依赖访问 `embed.diagrams.net`，受限网络环境请参考官方离线部署指南。对外提供服务前设置访问密码和 HTTPS 入口。[官方中文说明](https://github.com/huangsizhou/next-ai-draw-io/blob/main/docs/README_CN.md)
